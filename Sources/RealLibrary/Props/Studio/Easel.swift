import simd
import Foundation

/// A-frame wood studio easel, 1.7 m tall. Two beveled beech front legs lean back, a round rear leg props them, a top rail with
/// a sliding brass-clamped mast head, an adjustable ledge on brass thumb screws, and a blank 60 x 80 cm stretched canvas
/// (white gesso, linen weave, pine stretcher bars) facing +Z. Pivot at base center (y = 0 floor, x/z centered on the feet).
/// The canvas is the only surface using `canvasMaterial`, so it is its own named part.
public struct Easel: RealAsset {
    public static let id = "easel"
    public static let summary = "A-frame beech studio easel 1.7 m tall with three legs, adjustable ledge and a blank 60x80 cm gesso canvas facing +Z."
    public static let tags = ["prop", "furniture", "decor", "wood"]
    public static let budget = 14_500
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 28, elevation: 8, distance: 1.5, studio: true)

    /// Overall height (m).
    public var height: Float = 1.7
    /// Canvas width and height (m).
    public var canvasSize = V2(0.60, 0.80)
    /// Ledge height above the floor (m), where the canvas bottom rests.
    public var ledgeHeight: Float = 0.62
    /// Frame wood.
    public var wood: MaterialKey = "wood.beech-stained"
    /// Canvas face material (gesso primed linen); this surface is the named canvas part.
    public var canvasMaterial: MaterialKey = "fabric.canvas:F3F0E8"
    public init() {}

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        let seg = [48, 32], lvl = 0
        _ = lvl
        var levels: [Model] = []
        let brass: MaterialKey = "metal.brass-aged"
        let foot: MaterialKey = "plastic.black"
        let topY = height - 0.005
        let baseZ: Float = 0.30, topZ: Float = 0.02
        let baseX: Float = 0.36, topX: Float = 0.16
        let tilt = atan2(baseZ - topZ, topY)          // lean of the front plane
        let lean = simd_quatf(angle: -tilt, axis: V3(1, 0, 0))
        // Point on the front-leg plane at height y, lateral x.
        func fp(_ x: Float, _ y: Float) -> V3 { let t = y / topY; return V3(x, y, baseZ + (topZ - baseZ) * t) }
        for l in 0..<2 {
            var m = Model(name: Self.id)
            let tubeSides = seg[l]
            // Front legs.
            for s: Float in [-1, 1] {
                let a = V3(s * baseX, 0.03, baseZ - 0.01), b = V3(s * topX, topY, topZ)
                let (leg, x) = board(from: a, to: b, width: 0.046, thick: 0.03, up: V3(0, 0, 1), bevel: 0.006, material: wood)
                m.add(leg, x.jittered(&rng))
                // Rubber foot.
                m.add(Prim.cylinder(radius: 0.02, height: 0.032, bevel: 0.006, segments: tubeSides, bevelSegments: 3, material: foot),
                      Xform(translation: V3(s * baseX, 0, baseZ - 0.012)))
            }
            // Rear leg: round dowel from the head block back to the floor.
            let head = V3(0, topY - 0.02, topZ - 0.045)
            let rearFoot = V3(0, 0.032, -0.56)
            let rear = [head, (head + rearFoot) / 2, rearFoot]
            m.add(Prim.tube(rear, radii: [0.0175, 0.0175, 0.0175], sides: tubeSides, seamTile: 0.2, material: wood, capEnd: true))
            m.add(Prim.cylinder(radius: 0.02, height: 0.032, bevel: 0.006, segments: tubeSides, bevelSegments: 3, material: foot),
                  Xform(translation: V3(0, 0, -0.56)))
            // Rear leg limiter chain-strut: thin steel rod from rear leg to center rail.
            m.add(Prim.tube([V3(0, 0.48, -0.30), V3(0, 0.44, 0.145)], radii: [0.004, 0.004], sides: 24, seamTile: 0.1, material: "metal.steel", capEnd: true))
            // Lower and mid cross rails between the front legs (beveled boards).
            for (y, w) in [(Float(0.30), Float(0.05)), (Float(0.98), Float(0.04))] {
                let t = y / topY
                let hx = baseX + (topX - baseX) * t
                let p = fp(0, y)
                m.add(plank(hx * 2 + 0.01, w, 0.026, bevel: 0.005, material: wood),
                      Xform(translation: p + V3(0, 0, -0.03), rotation: lean))
            }
            // Top head block and crown bar.
            m.add(plank(topX * 2 + 0.08, 0.05, 0.05, bevel: 0.008, material: wood), Xform(translation: V3(0, topY - 0.02, topZ - 0.012)))
            // Center mast (rail) behind the canvas, with tooth rack drilled holes (small brass studs).
            let mastA = fp(0, 0.18), mastB = fp(0, topY - 0.03)
            let (mast, mx) = board(from: mastA, to: mastB, width: 0.042, thick: 0.03, up: V3(0, 0, 1), bevel: 0.006, material: wood)
            m.add(mast, mx.translated(V3(0, 0, -0.028)))
            for i in 0..<(l == 0 ? 9 : 5) {
                let y = 0.30 + Float(i) * 0.09
                m.add(Prim.cylinder(radius: 0.005, height: 0.006, bevel: 0.0015, segments: 16, bevelSegments: 2, material: brass),
                      Xform(translation: fp(0, y) + V3(0, 0, -0.011), rotation: lean * simd_quatf(angle: .pi / 2, axis: V3(1, 0, 0))))
            }
            // Adjustable ledge: board on two sliding brackets, thumb screws on the front legs.
            let ly = ledgeHeight - 0.03
            let lp = fp(0, ly)
            m.add(plank(0.74, 0.085, 0.024, bevel: 0.005, material: wood),
                  Xform(translation: lp + V3(0, 0, 0.055), rotation: lean * simd_quatf(angle: 0.0, axis: V3(1, 0, 0))))
            for s: Float in [-1, 1] {
                let bx = s * 0.30
                m.add(Prim.roundedBox(V3(0.03, 0.06, 0.012), radius: 0.003, bevelSegments: 2, material: brass),
                      Xform(translation: fp(bx * 0.9, ly + 0.0) + V3(0, 0.02, 0.0), rotation: lean))
                m.add(Prim.cylinder(radius: 0.011, height: 0.016, bevel: 0.004, segments: 32, bevelSegments: 2, material: brass),
                      Xform(translation: fp(s * 0.28, ly + 0.05) + V3(0, 0, 0.03), rotation: lean * simd_quatf(angle: .pi / 2, axis: V3(1, 0, 0))))
            }
            // Top canvas clamp: slides on the mast, brass thumb screw on top.
            let cTop = ledgeHeight + canvasSize.y
            m.add(plank(0.12, 0.045, 0.026, bevel: 0.005, material: wood),
                  Xform(translation: fp(0, cTop + 0.03) + V3(0, 0, 0.034), rotation: lean))
            m.add(Prim.cylinder(radius: 0.012, height: 0.02, bevel: 0.004, segments: 32, bevelSegments: 2, material: brass),
                  Xform(translation: fp(0, cTop + 0.062) + V3(0, 0, 0.034), rotation: lean))
            // Canvas on the ledge: stretcher bars behind, primed linen in front.
            let cw = canvasSize.x, ch = canvasSize.y
            let cc = fp(0, ledgeHeight + ch / 2 + 0.012) + V3(0, 0, 0.056)
            let barT: Float = 0.018, bw: Float = 0.036
            let cxf = Xform(translation: cc, rotation: lean)
            m.add(Prim.roundedBox(V3(cw, ch, 0.006), radius: 0.0025, bevelSegments: 3, material: canvasMaterial),
                  Xform(translation: cc + lean.act(V3(0, 0, 0.0)), rotation: lean))
            // Canvas wrapped edge folding onto the bars.
            for (sx, sy, w, h) in [(Float(0), ch / 2 - 0.0, cw, Float(0.0)), (0, -ch / 2, cw, 0)] { _ = (sx, sy, w, h) }
            let bars: [(V3, V3)] = [
                (V3(0, ch / 2 - bw / 2, -barT / 2 - 0.003), V3(cw, bw, barT)),
                (V3(0, -ch / 2 + bw / 2, -barT / 2 - 0.003), V3(cw, bw, barT)),
                (V3(cw / 2 - bw / 2, 0, -barT / 2 - 0.003), V3(bw, ch - 2 * bw + 0.004, barT)),
                (V3(-cw / 2 + bw / 2, 0, -barT / 2 - 0.003), V3(bw, ch - 2 * bw + 0.004, barT)),
            ]
            for (p, sz) in bars {
                m.add(Prim.roundedBox(sz, radius: 0.003, bevelSegments: 2, material: "wood.pine"),
                      Xform(translation: cc + lean.act(p), rotation: lean))
            }
            _ = cxf
            // Staples along the back, corner keys.
            let b = m.bounds
            m = m.transformed(Xform(translation: V3(-(b.min.x + b.max.x) / 2, -b.min.y, -(b.min.z + b.max.z) / 2 * 0)))
            groundAO(&m)
            levels.append(m)
        }
        return LODModel(levels: levels, switchDistances: [6])
    }
}
extension Xform {
    func translated(_ d: V3) -> Xform { var x = self; x.translation += d; return x }
}
