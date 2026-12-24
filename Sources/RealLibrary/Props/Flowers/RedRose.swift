import simd
import Foundation

/// Long-stemmed red rose, 35 cm: curved green stem with thorns, two compound leaves of three leaflets, sepals and a
/// 7 cm bloom of 37 spiral cupped petals with reflexed edges. Stem vertical along +Y, y = 0 at the cut end.
public struct RedRose: RealAsset {
    public static let id = "red-rose"
    public static let summary = "Red rose, 35 cm stem: thorns, two three-leaflet leaves, sepals, 37 layered velvet petals."
    public static let tags = ["prop", "flower", "plant", "handheld", "decor"]
    public static let budget = 16_500
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 25, elevation: 22, distance: 1.5, studio: true)

    /// Petal color (hex), stem and leaf materials.
    public var petalColor: String = "A8101E"
    public var stem: MaterialKey = "plant.stem:355A22"
    public var leaf: MaterialKey = "leaf.plain:2C5A20"
    public var thorn: MaterialKey = "plant.stem:6A3A24"
    /// Stem length to the base of the bloom (m).
    public var stemLength: Float = 0.30
    public init() {}

    /// Grid surface over (u across -1...1, t along 0...1).
    private func sheet(cols: Int, rows: Int, material: MaterialKey, _ f: (Float, Float) -> V3) -> Surface {
        var s = Surface(material: material)
        for i in 0...rows { for j in 0...cols {
            let t = Float(i) / Float(rows), u = Float(j) / Float(cols) * 2 - 1
            s.add(f(u, t), V3(0, 0, 1), V2((u * 0.5 + 0.5) * 0.04, t * 0.05))
        }}
        let row = UInt32(cols + 1)
        for i in 0..<rows { for j in 0..<cols {
            let a = UInt32(i) * row + UInt32(j)
            s.quad(a, a + 1, a + row + 1, a + row)
        }}
        s.recomputeNormals(); s.computeTangents()
        return s
    }

    private func petal(len: Float, width: Float, cup: Float, reflex: Float, cols: Int, rows: Int) -> Surface {
        sheet(cols: cols, rows: rows, material: "flower.petal:" + petalColor) { u, t in
            let env = pow(max(0.0001, sin(.pi * (0.04 + 0.9 * t))), 0.55) * (0.5 + 0.5 * smoothstep(0, 0.45, t))
            let x = u * width * 0.5 * env
            let rim = abs(u) * env
            let z = -cup * x * x / max(width, 0.001) * 4 + reflex * pow(max(0, t - 0.55), 2) * len * 2.2 * (0.6 + 0.4 * rim)
                  + 0.0012 * sin(u * 9 + t * 5) * t
            return V3(x, t * len, z)
        }
    }

    private func leaflet(len: Float, width: Float, cols: Int, rows: Int) -> Surface {
        sheet(cols: cols, rows: rows, material: leaf) { u, t in
            let env = pow(sin(.pi * min(1, t * 0.92 + 0.04)), 0.7) * (1 - 0.35 * t)
            let x = u * width * 0.5 * env
            let z = 0.35 * abs(x) * 1.0 - 0.0 + 0.012 * t * t * len * 4      // V fold along the midrib, tip droops
            return V3(x, t * len, z)
        }
    }

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        let sides = [48, 20, 10], stemSteps = [28, 14, 8]
        let pc = [12, 7, 4], pr = [9, 5, 3], lc = [8, 4, 2], lr = [9, 5, 3]
        let phase = rng.float(0...6.28)
        func center(_ t: Float) -> V3 {
            V3(0.012 * sin(t * 2.4 + phase) * t, t * stemLength, 0.008 * sin(t * 3.1 + phase * 0.5) * t)
        }
        var levels: [Model] = []
        for l in 0..<3 {
            var m = Model(name: Self.id)
            var lrng = SeededRNG(seed: seed &+ 77)
            // Stem.
            let path = (0...stemSteps[l]).map { center(Float($0) / Float(stemSteps[l])) }
            let radii = path.indices.map { 0.0030 - 0.0007 * Float($0) / Float(stemSteps[l]) }
            m.add(Prim.tube(path, radii: radii, sides: sides[l], seamTile: 0.02, material: stem))
            // Thorns: tilted cones, alternating sides.
            if l < 2 {
                for i in 0..<9 {
                    let t = 0.08 + 0.1 * Float(i) + lrng.float(-0.01...0.01)
                    if t > 0.93 { continue }
                    let a = Float(i) * 2.4 + lrng.float(-0.4...0.4)
                    let pos = center(t) + V3(cos(a) * 0.0027, 0, sin(a) * 0.0027)
                    let prof: [V2] = [V2(0.0026, 0), V2(0.0019, 0.0018), V2(0.0009, 0.0042), V2(0, 0.0062)]
                    let rot = simd_quatf(angle: -a + .pi / 2, axis: V3(0, 1, 0)) * simd_quatf(degrees: -(70 - lrng.float(0...12)), axis: V3(0, 0, 1))
                    m.add(Prim.lathe(prof, segments: l == 0 ? 20 : 8, material: thorn), Xform(translation: pos, rotation: rot))
                }
            }
            // Two compound leaves: petiole tube with three leaflets.
            for (i, t) in [0.42, 0.66].enumerated() {
                let a = Float(i) * 3.1 + 0.8 + phase * 0.2
                let base = center(Float(t))
                let dir = V3(cos(a), 0, sin(a))
                let petiole = [0, 1, 2, 3, 4].map { k -> V3 in
                    let s = Float(k) / 4
                    return base + dir * (0.006 + 0.05 * s) + V3(0, 0.012 * sin(s * 2.6) + 0.004, 0)
                }
                m.add(Prim.tube(petiole, radii: [0.0017, 0.0015, 0.0013, 0.0011, 0.001], sides: l == 0 ? 24 : 8, seamTile: 0.02, material: stem))
                let tip = petiole.last!
                let yaw = simd_quatf(angle: -a + .pi / 2, axis: V3(0, 1, 0))
                // Leaflets are built along +Y; lay them out so length follows the horizontal petiole direction.
                let lay = simd_quatf(degrees: -78, axis: V3(1, 0, 0))
                let main = Xform(translation: tip, rotation: yaw * lay)
                m.add(leaflet(len: 0.07, width: 0.040, cols: lc[l], rows: lr[l]), main)
                for side in [-1, 1] as [Float] {
                    let p = petiole[2]
                    let rot = yaw * simd_quatf(angle: side * 0.95, axis: V3(0, 1, 0)) * lay
                    m.add(leaflet(len: 0.058, width: 0.033, cols: lc[l], rows: lr[l]), Xform(translation: p, rotation: rot))
                }
            }
            // Receptacle and sepals.
            let top = center(1)
            let hip: [V2] = [V2(0, 0), V2(0.0042, 0), V2(0.0085, 0.006), V2(0.0098, 0.011), V2(0.0078, 0.0165), V2(0.004, 0.019), V2(0, 0.0195)]
            m.add(Prim.lathe(Profile.smooth(hip, per: l == 0 ? 3 : 1), segments: sides[l], seamTile: 0.02, material: stem), Xform(translation: top - V3(0, 0.004, 0)))
            for i in 0..<5 {
                let a = Float(i) / 5 * 2 * .pi + 0.3
                let sep = sheet(cols: lc[l], rows: lr[l], material: leaf) { u, t in
                    let env = pow(sin(.pi * min(1, t * 0.95 + 0.03)), 0.6) * (1 - 0.5 * t)
                    return V3(u * 0.0042 * env, t * 0.034, 0.0006 + 0.012 * t * t)
                }
                let rot = simd_quatf(angle: -a + .pi / 2, axis: V3(0, 1, 0)) * simd_quatf(degrees: 18 + Float(i) * 5, axis: V3(1, 0, 0))
                m.add(sep, Xform(translation: top + V3(cos(a) * 0.006, 0.010, sin(a) * 0.006), rotation: rot))
            }
            // Bloom: spiral rows of petals, tight cup in the middle to flared outer rows.
            let rowsDef: [(n: Int, r0: Float, len: Float, wid: Float, lean: Float, cup: Float, ref: Float, lift: Float)] = [
                (3, 0.0012, 0.028, 0.020, 0.03, 2.2, 0.0, 0.020),
                (4, 0.0035, 0.033, 0.026, 0.07, 2.0, 0.0, 0.016),
                (5, 0.0058, 0.038, 0.031, 0.14, 1.7, 0.05, 0.013),
                (6, 0.0082, 0.043, 0.036, 0.25, 1.4, 0.15, 0.010),
                (8, 0.0105, 0.046, 0.040, 0.38, 1.1, 0.3, 0.007),
                (11, 0.0125, 0.048, 0.043, 0.56, 0.8, 0.5, 0.004),
            ]
            let bloomBase = top + V3(0, 0.0105, 0)
            for (ri, d) in rowsDef.enumerated() {
                for k in 0..<d.n {
                    let a = Float(k) / Float(d.n) * 2 * .pi + Float(ri) * 0.9 + lrng.float(-0.12...0.12)
                    let lean = d.lean + lrng.float(-0.05...0.05)
                    let rot = simd_quatf(angle: -a + .pi / 2, axis: V3(0, 1, 0)) * simd_quatf(angle: lean, axis: V3(1, 0, 0))
                    let pos = bloomBase + V3(cos(a) * d.r0, d.lift - 0.0042, sin(a) * d.r0)
                    let p = petal(len: d.len * lrng.float(0.94...1.06), width: d.wid * lrng.float(0.94...1.06), cup: d.cup, reflex: d.ref, cols: pc[l], rows: pr[l])
                    m.add(p, Xform(translation: pos, rotation: rot))
                }
            }
            groundAO(&m, height: 0.02, floor: 0.9)
            let b = m.bounds
            m = m.transformed(Xform(translation: V3(0, -b.min.y, 0)))
            levels.append(m)
        }
        return LODModel(levels: levels, switchDistances: [0.9, 2.8])
    }
}
