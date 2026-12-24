import simd
import Foundation

/// Silly "royal" crumpled tinfoil crown with dangling fork-and-spoon charms. Proudly useless. Origin at
/// crown base centre, +Y up, +Z forward.
public struct TinfoilCrownWorn: RealAsset {
    public static let id = "tinfoil-crown-worn"
    public static let summary = "Silly crumpled tinfoil crown with dangling utensil charms — proudly useless royalty."
    public static let tags = ["prop", "headwear", "worn", "metal", "party", "fun"]
    public static let budget = 6_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 30, elevation: 16, distance: 0.5, ground: false, studio: true)

    public init() {}

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        var m = Model(name: Self.id)
        let R: Float = 0.082
        let points = 7
        let seg = 56
        let ring: [V2] = [V2(R - 0.010, -0.006), V2(R + 0.004, -0.004), V2(R + 0.004, 0.010), V2(R - 0.010, 0.008)]
        var base = Prim.lathe(ring, segments: seg, seamTile: 0.1, material: "metal.aluminum:DBDEE3")
        base.deform { p in
            let a = atan2(-p.z, p.x)
            let t = (a / (2 * .pi) + 0.5) * Float(points)
            let peak = pow(max(0, sin(t * .pi)), 0.7)
            return V3(p.x, p.y + peak * 0.045, p.z)
        }
        m.add(base)
        // Dangling charms: fork left, spoon right (simple abstract blobs).
        for (s, mat) in [(Float(-1), "metal.chrome"), (Float(1), "metal.brass")] {
            let anchor = V3(s * 0.055, 0.0, -0.03)
            let chain = (0...7).map { k -> V3 in let t = Float(k) / 7; return anchor + V3(0.004 * sin(t * 5) * s, -0.06 * t, 0) }
            m.add(Prim.tube(chain, radii: chain.map { _ in 0.0012 }, sides: 5, seamTile: 0.04, material: mat))
            m.add(Prim.roundedBox(V3(0.004, 0.028, 0.002), radius: 0.0008, bevelSegments: 1, material: mat), Xform(translation: chain.last! + V3(0, -0.014, 0)))
            m.add(Prim.sphere(radius: 0.0065, segments: 10, material: mat), Xform(translation: chain.last! + V3(0, -0.032, 0)))
        }
        _ = rng.float()
        return LODModel(m)
    }
}
