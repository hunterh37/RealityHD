import simd
import Foundation

/// Tumbleweed, 0.5 m across: a dry, tangled ball of brittle grey-tan twigs with a denser knot at the center and
/// loose fine stems on the outside. Centered on X/Z, y = 0 at the lowest twig (it rolls about its center at y = 0.25).
public struct Tumbleweed: RealAsset {
    public static let id = "tumbleweed"
    public static let summary = "Tumbleweed, 0.5 m across: tangled ball of dry curved twigs, dense knotted core, fine loose outer stems."
    public static let tags = ["prop", "nature", "plant", "desert"]
    public static let budget = 14_500
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 35, elevation: 18, distance: 1.3, studio: true)

    /// Twig materials, thick to fine.
    public var thick: MaterialKey = "wood.deadwood:9C7E58"
    public var fine: MaterialKey = "straw.hay"
    public var dark: MaterialKey = "bark.dead"
    /// Overall diameter (m).
    public var diameter: Float = 0.5
    public init() {}

    func orthoPair(_ rng: inout SeededRNG) -> (V3, V3) {
        var u = V3(rng.float(-1...1), rng.float(-1...1), rng.float(-1...1))
        if simd_length(u) < 0.2 { u = V3(1, 0, 0) }
        u = simd_normalize(u)
        var t = simd_cross(u, V3(rng.float(-1...1), rng.float(-1...1), rng.float(-1...1)))
        if simd_length(t) < 0.2 { t = simd_cross(u, V3(0, 1, 0)) }
        return (u, simd_normalize(simd_cross(t, u)) )
    }

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        let R = diameter / 2
        let counts = [164, 80, 34], pts = [11, 7, 5], sides = [4, 3, 3]
        var levels: [Model] = []
        for l in 0..<3 {
            var m = Model(name: Self.id)
            var r = rng.fork(0)                     // same twig layout at every level
            for i in 0..<counts[l] {
                let (u, v) = orthoPair(&r)
                let span = r.float(0.9...3.2)
                let start = r.float(0...(2 * .pi))
                let shell = i % 5 == 0 ? r.float(0.15...0.55) : r.float(0.62...1.0)   // some twigs cross the interior
                let n = pts[l]
                let phase1 = r.float(0...6), phase2 = r.float(0...6), wob = r.float(0.03...0.11)
                var path: [V3] = []
                var radii: [Float] = []
                let tw = i % 4 == 0 ? r.float(0.0016...0.0026) : r.float(0.0008...0.0015)
                for k in 0..<n {
                    let t = Float(k) / Float(n - 1)
                    let ang = start + span * t
                    let rad = R * shell * (1 + wob * sin(phase1 + t * 7) ) * (0.9 + 0.1 * sin(phase2 + t * 3))
                    let tilt = wob * R * sin(phase2 + t * 5)
                    let w = simd_normalize(simd_cross(u, v))
                    path.append((u * cos(ang) + v * sin(ang)) * rad + w * tilt)
                    radii.append(tw * (1 - 0.65 * t * t) + 0.0003)
                }
                let mat = tw > 0.0016 ? thick : (i % 3 == 0 ? dark : fine)
                m.add(Prim.tube(path, radii: radii, sides: sides[l], seamTile: 0.06, material: mat))
            }
            // Dense knot at the center.
            var kn = Prim.superellipsoid(V3(R * 0.3, R * 0.28, R * 0.3), exponent: 2, subdivisions: l == 0 ? 7 : 3, material: dark)
            kn.displace { p, n in 0.006 * sin(p.x * 140) * sin(p.y * 120 + p.z * 90) }
            m.add(kn)
            let b = m.bounds
            m = m.transformed(Xform(translation: V3(-(b.min.x + b.max.x) / 2, -b.min.y, -(b.min.z + b.max.z) / 2)))
            levels.append(m)
        }
        return LODModel(levels: levels, switchDistances: [3, 9])
    }
}
