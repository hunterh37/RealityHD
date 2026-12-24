import simd
import Foundation

/// Paper pinwheel, 15 cm across the vanes on a 30 cm dowel stick: four curled striped paper vanes, a glossy plastic
/// bead hub, a steel pin and a rounded wooden stick. Stick vertical along +Y, vanes face +Z, y = 0 at the stick base.
public struct Pinwheel: RealAsset {
    public static let id = "pinwheel"
    public static let summary = "Paper pinwheel, 15 cm: four curled striped vanes, plastic bead hub, steel pin, wooden dowel stick."
    public static let tags = ["prop", "paper", "handheld", "playground", "decor"]
    public static let budget = 10_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 24, elevation: 10, distance: 1.6, studio: true)

    /// Vane stripe colors (hex) and paper material.
    public var colorA: String = "D9262E"
    public var colorB: String = "F4EFE2"
    public var colorC: String = "2A5DB0"
    public var stick: MaterialKey = "wood.maple-natural"
    public var bead: MaterialKey = "plastic.gloss:F2C21B"
    public var pin: MaterialKey = "metal.chrome"
    /// Vane reach from the pin (m) and stick length (m).
    public var radius: Float = 0.075
    public var stickLength: Float = 0.30
    public init() {}

    /// Vane triangle: apex at the pin, outer edge from the cut corner P to the folded corner Q lifted toward the viewer.
    private func vane(_ k: Int, t0: Float, t1: Float, cols: Int, rows: Int, mat: MaterialKey) -> Surface {
        var s = Surface(material: mat)
        let th = Float(k) * .pi / 2
        let P = V2(cos(th), sin(th)) * radius
        let Q = V2(cos(th + 1.30), sin(th + 1.30)) * radius * 0.62
        for i in 0...rows {
            let r = Float(i) / Float(rows)
            for j in 0...cols {
                let t = lerp(t0, t1, Float(j) / Float(cols))
                let e = P + (Q - P) * t                               // outer edge point
                let xy = e * r
                let bill = sin(t * .pi) * 0.010 * r * (1 - 0.5 * r)  // billow along the span
                let fold = 0.030 * pow(t, 1.8) * pow(r, 1.3)          // folded corner rises toward the pin
                let z = 0.004 + fold + bill
                s.add(V3(xy.x, xy.y, z), V3(0, 0, 1), V2(r * radius, t * radius))
            }
        }
        let row = UInt32(cols + 1)
        for i in 0..<rows { for j in 0..<cols {
            let a = UInt32(i) * row + UInt32(j)
            s.quad(a, a + row, a + row + 1, a + 1)
        }}
        s.recomputeNormals()
        s.computeTangents()
        return s
    }

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        let cols = [10, 6, 3], rows = [14, 8, 4], seg = [48, 20, 10]
        let cy = stickLength - 0.05
        var levels: [Model] = []
        for l in 0..<3 {
            var m = Model(name: Self.id)
            var head = Model(name: "head")
            let paperB: MaterialKey = "paper.sheet:" + colorB
            let cA: MaterialKey = "paper.sheet:" + colorA, cC: MaterialKey = "paper.sheet:" + colorC
            for k in 0..<4 {
                let m1 = k % 2 == 0 ? cA : cC
                head.add(vane(k, t0: 0, t1: 0.5, cols: cols[l], rows: rows[l], mat: m1))
                head.add(vane(k, t0: 0.5, t1: 1, cols: cols[l], rows: rows[l], mat: paperB))
            }
            // Pin, bead hub, rear washer.
            let pinProf: [V2] = [V2(0, -0.012), V2(0.0008, -0.012), V2(0.0008, 0.030), V2(0.0026, 0.0315), V2(0.0034, 0.034), V2(0.0026, 0.0365), V2(0, 0.038)]
            head.add(Prim.lathe(Profile.smooth(pinProf, per: l == 0 ? 3 : 1), segments: seg[l], material: pin),
                     Xform(rotation: simd_quatf(degrees: 90, axis: V3(1, 0, 0))))
            let hub: [V2] = [V2(0, 0.0), V2(0.0072, 0.0), V2(0.0082, 0.0012), V2(0.0082, 0.0042), V2(0.0058, 0.0066), V2(0, 0.0074)]
            head.add(Prim.lathe(Profile.smooth(hub, per: l == 0 ? 3 : 1), segments: seg[l], material: bead),
                     Xform(translation: V3(0, 0, 0.0304), rotation: simd_quatf(degrees: 90, axis: V3(1, 0, 0))))
            let rear: [V2] = [V2(0, 0), V2(0.0055, 0), V2(0.0062, 0.0008), V2(0.0062, 0.0022), V2(0.005, 0.003), V2(0, 0.0032)]
            head.add(Prim.lathe(Profile.smooth(rear, per: 2), segments: seg[l], material: bead),
                     Xform(translation: V3(0, 0, 0.0005), rotation: simd_quatf(degrees: -90, axis: V3(1, 0, 0))))
            let tilt = rng.float(-0.04...0.04)
            m.add(head, Xform(translation: V3(0, cy, 0.0085 + 0.003), rotation: simd_quatf(angle: tilt, axis: V3(0, 0, 1))))
            // Dowel stick with rounded tips; passes behind the pin.
            let r0: Float = 0.0032
            let st: [V2] = [V2(0, 0), V2(r0 * 0.6, 0), V2(r0 * 0.95, 0.0012), V2(r0, 0.003), V2(r0, stickLength - 0.004),
                            V2(r0 * 0.9, stickLength - 0.0012), V2(r0 * 0.5, stickLength), V2(0, stickLength)]
            m.add(Prim.lathe(Profile.smooth(st, per: l == 0 ? 3 : 1), segments: seg[l], seamTile: 0.05, material: stick, swapUV: true))
            // Wire eyelet where the pin goes into the stick.
            m.add(Prim.torus(major: 0.0042, minor: 0.0007, segments: seg[l], sides: l == 0 ? 10 : 5, material: pin),
                  Xform(translation: V3(0, cy, 0.0042), rotation: simd_quatf(degrees: 90, axis: V3(1, 0, 0))))
            groundAO(&m, height: 0.02, floor: 0.8)
            let b = m.bounds
            m = m.transformed(Xform(translation: V3(-(b.min.x + b.max.x) / 2, -b.min.y, -(b.min.z + b.max.z) / 2)))
            levels.append(m)
        }
        return LODModel(levels: levels, switchDistances: [0.9, 2.8])
    }
}
