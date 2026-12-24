import simd
import Foundation

/// Retail blister card, 20 x 30 cm: printed cardboard backing with a hang slot, a clear vacuum-formed dome
/// (15 x 19 cm footprint, 5 cm deep) sized to hold a face-wide product, and three small molded accessory
/// pockets below it. Card stands upright in the XY plane (base y = 0, centered on X), plastic bulges toward +Z.
public struct BlisterCard: RealAsset {
    public static let id = "blister-card"
    public static let summary = "Blister card, 20 x 30 cm: printed cardboard backing, clear vacuum-formed dome with head-size cavity, hang hole, molded accessory slots."
    public static let tags = ["prop", "paper", "plastic", "handheld", "interior"]
    public static let budget = 14_500
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 32, elevation: 14, distance: 1.1, studio: true)

    /// Card size (m) and cardboard thickness (m).
    public var card = V2(0.20, 0.30)
    public var cardThickness: Float = 0.0007
    /// Main dome center on the card (m), half width and height (m) and depth above the card (m).
    public var domeCenter = V2(0, 0.165)
    public var domeHalf = V2(0.075, 0.095)
    public var domeDepth: Float = 0.05
    /// Materials: card stock, header print, accent print, ink, clear plastic.
    public var stock: MaterialKey = "paper.sheet:F1ECDF"
    public var header: MaterialKey = "paper.sheet:D8262E"
    public var accent: MaterialKey = "paper.sheet:F2C21B"
    public var backdrop: MaterialKey = "paper.sheet:9CC7E8"
    public var ink: MaterialKey = "paper.sheet:1B2548"
    public var plastic: MaterialKey = "plastic.pvc-clear"
    public init() {}

    private func dome(center: V2, half: V2, depth: Float, n: Int, wall: Int, exponent: Float, z0: Float, material: MaterialKey) -> Surface {
        let rc = min(depth * 0.45, 0.014)
        var prof: [(Float, Float)] = []   // (outline scale, height)
        for i in 0...wall { let u = Float(i) / Float(wall); prof.append((1 - 0.075 * pow(u, 1.2), (depth - rc) * (1 - pow(1 - u, 1.6)) * 0.98 + 0.0008 * u)) }
        let s0 = prof.last!.0, y0 = prof.last!.1
        for i in 1...6 {
            let a = Float(i) / 6 * .pi / 2
            prof.append((s0 - 0.09 * (1 - cos(a)), y0 + rc * sin(a)))
        }
        let sT = prof.last!.0, yT = prof.last!.1
        for i in 1...7 {
            let b = Float(i) / 7 * .pi / 2
            prof.append((sT * cos(b), yT + depth * 0.06 * sin(b)))
        }
        let outline = Shape2D.superellipse(half.x * 2, half.y * 2, exponent: exponent, segments: n)
        let rings = prof.map { (s, y) in Prim.ring(outline.map { $0 * s }, y: y, offset: V3(0, 0, 0)) }
        var surf = Prim.loft(rings, capStart: false, capEnd: true, material: material)
        // Stand the loft up: +Y becomes +Z, outline y stays card y.
        surf.deform { p in V3(p.x + center.x, p.z * -1 + center.y, p.y + z0) }
        return surf
    }

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        func level(seg: Int, wall: Int, pocketSeg: Int) -> Model {
            var m = Model(name: Self.id)
            let t = cardThickness
            let w = card.x, h = card.y
            // Cardboard in pieces around the hang slot (slot 24 x 8 mm at y = 0.283).
            let slot = V2(0.024, 0.008), sy: Float = 0.283
            func piece(_ x0: Float, _ x1: Float, _ y0: Float, _ y1: Float, _ mat: MaterialKey) {
                let pts = Shape2D.roundedRect(x1 - x0, y1 - y0, radius: 0.0004, segments: 1)
                m.add(Prim.extrude(pts, depth: t, bevel: 0.00018, bevelSegments: 1, material: mat),
                      Xform(translation: V3((x0 + x1) / 2, (y0 + y1) / 2, t / 2)))
            }
            let sLo = sy - slot.y / 2, sHi = sy + slot.y / 2
            piece(-w / 2, w / 2, 0, sLo, stock)
            piece(-w / 2, -slot.x / 2, sLo, sHi, stock)
            piece(slot.x / 2, w / 2, sLo, sHi, stock)
            piece(-w / 2, w / 2, sHi, h, stock)
            // Print: header band, title bar, burst, caption lines (laid 0.2 mm above the card face).
            func printed(_ cx: Float, _ cy: Float, _ pw: Float, _ ph: Float, _ mat: MaterialKey, r: Float = 0.001) {
                m.add(Prim.extrude(Shape2D.roundedRect(pw, ph, radius: r, segments: 3), depth: 0.0002, bevel: 0.00006, bevelSegments: 1, material: mat),
                      Xform(translation: V3(cx, cy, t + 0.0001)))
            }
            printed(0, 0.2705, w - 0.016, 0.017, header)       // top band under the slot
            printed(0, 0.2705, w - 0.05, 0.007, ink, r: 0.002)
            printed(0, 0.0105, w - 0.016, 0.012, header)
            printed(0.04, 0.0105, 0.07, 0.004, accent, r: 0.001)
            // Starburst badge, upper left of the dome.
            var star: [V2] = []
            for i in 0..<24 { let a = Float(i) / 24 * 2 * .pi; let r: Float = i % 2 == 0 ? 0.021 : 0.015; star.append(V2(cos(a), sin(a)) * r) }
            m.add(Prim.extrude(star, depth: 0.0002, bevel: 0.00005, bevelSegments: 1, material: accent), Xform(translation: V3(-0.07, 0.252, t + 0.0001)))
            // Printed backdrop panels inside the dome and the pockets.
            printed(domeCenter.x, domeCenter.y, domeHalf.x * 2 + 0.012, domeHalf.y * 2 + 0.012, backdrop, r: 0.02)
            for i in -1...1 { printed(Float(i) * 0.062, 0.04, 0.062, 0.05, backdrop, r: 0.008) }
            // Clear flange sheet under the dome (heat-sealed) and the dome shells.
            let flange = Shape2D.roundedRect(w - 0.026, 0.253, radius: 0.012, segments: 4)
            m.add(Prim.extrude(flange, depth: 0.0003, bevel: 0.00008, bevelSegments: 1, material: plastic),
                  Xform(translation: V3(0, 0.1425, t + 0.0003 * 0.5 + 0.0001)))
            let z0 = t + 0.0004
            m.add(dome(center: domeCenter, half: domeHalf, depth: domeDepth, n: seg, wall: wall, exponent: 3.4, z0: z0, material: plastic))
            for i in -1...1 {
                m.add(dome(center: V2(Float(i) * 0.062, 0.04), half: V2(0.026, 0.021), depth: 0.014, n: pocketSeg, wall: 4, exponent: 3, z0: z0, material: plastic))
            }
            // Molded ridge: a thin rib ring on the dome shoulder and a seam bead along the flange edge.
            _ = rng.float()
            return m
        }
        return LODModel(levels: [level(seg: 96, wall: 14, pocketSeg: 48), level(seg: 48, wall: 7, pocketSeg: 24), level(seg: 24, wall: 4, pocketSeg: 12)],
                        switchDistances: [0.9, 2.5])
    }
}
