import simd
import Foundation

/// Six-panel baseball cap, 12 cm crown and a 7 cm curved brim: navy cotton-twill panels that pucker at the seams, seam
/// piping, six eyelets, a covered top button, a sweatband and a snap-back strap. Front (brim) faces +Z, crown opening
/// down, base on y = 0, centered on X/Z.
public struct BaseballCap: RealAsset {
    public static let id = "baseball-cap"
    public static let summary = "Six-panel baseball cap: puckered twill panels, seam piping, eyelets, button, curved brim, snap strap."
    public static let tags = ["prop", "fabric", "sports", "decor"]
    public static let budget = 15_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 35, elevation: 20, distance: 0.8, studio: true)

    /// Twill panels and brim.
    public var twill: MaterialKey = "fabric.canvas:1B2A4E"
    /// Seam piping, button and eyelet fabric.
    public var piping: MaterialKey = "fabric.canvas:22335E"
    /// Sweatband and brim underside.
    public var band: MaterialKey = "fabric.linen:D8D2C2"
    /// Brim underside.
    public var underside: MaterialKey = "fabric.canvas:0C1328"
    /// Snap-back strap plastic.
    public var strap: MaterialKey = "plastic.matte:151B33"
    /// Eyelet brass.
    public var eyelet: MaterialKey = "metal.brass-aged"
    /// Crown height and horizontal semi-axes (m).
    public var height: Float = 0.118
    public var semiX: Float = 0.097
    public var semiZ: Float = 0.105
    public init() {}

    private func crownPoint(_ a: Float, _ t: Float, bulge: Float = 0, grow: Float = 0) -> V3 {
        let phi = t * (.pi / 2) * 0.97
        let k = cos(phi)
        let r = 1 + bulge * k
        return V3(cos(a) * (semiX * r + grow) * k, height * sin(phi), sin(a) * (semiZ * r + grow) * k)
    }

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        _ = rng.float()
        let rowsT = [18, 11, 7], arcN = [8, 5, 3]
        var levels: [Model] = []
        for l in 0..<3 {
            var m = Model(name: Self.id)
            let thick: Float = 0.0014
            // Six panels; seams meet at the front centre (+Z).
            for i in 0..<6 {
                let a0 = .pi / 2 + Float(i) * .pi / 3, a1 = a0 + .pi / 3
                var loops: [[V3]] = []
                for k in 0..<rowsT[l] {
                    let t = Float(k) / Float(rowsT[l] - 1)
                    var pts: [V2] = []
                    func at(_ j: Int, _ g: Float) -> V2 {
                        let u = Float(j) / Float(arcN[l])
                        let a = a0 + (a1 - a0) * u
                        let p = crownPoint(a, t, bulge: 0.018 * sin(.pi * u), grow: g)
                        return V2(p.x, -p.z)
                    }
                    for j in 0...arcN[l] { pts.append(at(j, thick)) }
                    for j in stride(from: arcN[l], through: 0, by: -1) { pts.append(at(j, -thick)) }
                    // Rise is added back after ring() (ring places y itself).
                    let y = height * sin(t * (.pi / 2) * 0.97)
                    loops.append(Prim.ring(pts, y: y))
                }
                m.add(Prim.loft(loops, capStart: true, capEnd: true, material: twill))
            }
            // Seam piping along each meridian.
            for i in 0..<6 {
                let a = .pi / 2 + Float(i) * .pi / 3
                let path = (0..<(rowsT[l] + 4)).map { k -> V3 in crownPoint(a, Float(k) / Float(rowsT[l] + 3) * 0.99, grow: thick * 0.9) }
                m.add(Prim.tube(path, radii: Array(repeating: 0.0011, count: path.count), sides: 8 - l * 2, seamTile: 0.05, material: piping))
            }
            // Eyelets, one per panel, at about 70% crown height.
            for i in 0..<6 {
                let a = .pi / 2 + Float(i) * .pi / 3 + .pi / 6
                let p = crownPoint(a, 0.62, bulge: 0.009, grow: thick)
                let n = simd_normalize(V3(cos(a) / semiX, 0.9, sin(a) / semiZ) * V3(1, 1, 1))
                m.add(Prim.torus(major: 0.0024, minor: 0.0008, segments: 20 - l * 6, sides: 6, material: eyelet),
                      Xform(translation: p, rotation: facing(n)))
            }
            // Covered button on the top.
            let top = crownPoint(0, 1.0)
            m.add(Prim.lathe([V2(0, 0), V2(0.0125, 0), V2(0.0132, 0.002), V2(0.0122, 0.0058), V2(0.0085, 0.0082), V2(0, 0.0088)],
                             segments: 32 - l * 8, material: piping), Xform(translation: V3(0, top.y - 0.002, 0)))
            // Sweatband: low stitched band just inside the opening.
            m.add(Prim.torus(major: 0.0975, minor: 0.0042, segments: 72 - l * 24, sides: 10 - l * 3, minorY: 0.0075, material: band)
                    .transformed(Xform(translation: V3(0, 0.010, 0), scale: V3(semiX / 0.0975 * 0.9, 1, semiZ / 0.0975 * 0.9))))
            // Brim: thick curved visor. Inner edge follows the crown ellipse (embedded 3 mm), length tapers to zero at the
            // sides, droops across X and bows slightly up at the centre line.
            let brimL: Float = 0.074, span: Float = 1.05
            let nu = [12, 8, 5][l], ns = [40, 24, 14][l]
            func bp(_ s: Float, _ u: Float, _ dy: Float) -> V3 {
                let ang = s * span
                let sa = sin(ang), ca = cos(ang)
                let ex = semiX * sa, ez = semiZ * ca
                var nrm = simd_normalize(V3(sa / semiX, 0, ca / semiZ))
                nrm.y = 0
                let len = brimL * pow(max(0, cos(s * .pi / 2)), 0.45) * u
                let base = V3(ex, 0, ez) - nrm * 0.003 + nrm * len
                let y = 0.006 + 0.010 * u * (1 - s * s) - 0.014 * u * s * s + dy
                return V3(base.x, y, base.z)
            }
            var brim: [[V3]] = [], under: [[V3]] = []
            var rows: [[V3]] = []
            for k in 0...nu {
                let u = Float(k) / Float(nu)
                var top: [V3] = [], bot: [V3] = [], lo: [V3] = []
                for j in 0...ns { let s = -1 + 2 * Float(j) / Float(ns); top.append(bp(s, u, 0.0022)); bot.append(bp(s, u, -0.0022)); lo.append(bp(s, u, -0.0030)) }
                brim.append(top + bot.reversed())
                under.append(lo)
                if k > 0 && k < nu && k % 3 == 0 { rows.append(top.map { $0 + V3(0, 0.0003, 0) }) }
            }
            m.add(Prim.loft(brim, capStart: true, capEnd: true, material: twill))
            // Underside lining, darker than the top.
            var lin: [[V3]] = []
            for r in under { lin.append(r + r.reversed().map { $0 - V3(0, 0.0004, 0) }) }
            m.add(Prim.loft(lin, capStart: true, capEnd: true, material: underside))
            // Stitched rows on the top and a piped edge.
            for r in rows where l < 2 {
                m.add(Prim.tube(r.filter { _ in true }, radii: Array(repeating: 0.0004, count: r.count), sides: 6, seamTile: 0.02, material: piping))
            }
            let edge = (0...ns).map { bp(-1 + 2 * Float($0) / Float(ns), 1, 0) }
            m.add(Prim.tube(edge, radii: Array(repeating: 0.0026, count: edge.count), sides: [10, 8, 5][l], seamTile: 0.02, material: twill))
            // Snap-back strap across the rear: tabs and a ladder of pins.
            let strapPts = (0...(12 - l * 4)).map { k -> V3 in
                let a = Float.pi * 1.5 + (Float(k) / Float(12 - l * 4) - 0.5) * 0.9
                return V3(cos(a) * (semiX + 0.0032), 0.026, sin(a) * (semiZ + 0.0032))
            }
            m.add(Prim.sweep(Shape2D.roundedRect(0.022, 0.0034, radius: 0.0012, segments: 2), along: strapPts, up: .up, caps: true, material: strap))
            for k in 0..<7 {
                let a = Float.pi * 1.5 + (Float(k) / 6 - 0.5) * 0.55
                let p = V3(cos(a) * (semiX + 0.0055), 0.026, sin(a) * (semiZ + 0.0055))
                m.add(Prim.cylinder(radius: 0.0023, height: 0.003, bevel: 0.0007, segments: 14 - l * 4, material: strap),
                      Xform(translation: p, rotation: facing(V3(cos(a), 0, sin(a)))))
            }
            groundAO(&m, height: 0.01, floor: 0.9)
            let b = m.bounds
            m = m.transformed(Xform(translation: V3(-(b.min.x + b.max.x) / 2, -b.min.y, -(b.min.z + b.max.z) / 2)))
            levels.append(m)
        }
        return LODModel(levels: levels, switchDistances: [0.9, 2.8])
    }
}
