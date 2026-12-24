import simd
import Foundation

/// Worn bunny ear headband: a soft band around the head with two tall floppy ears and a tiny dangling
/// carrot charm at the side. Origin at band centre, +Y up, +Z forward.
public struct BunnyEarsWorn: RealAsset {
    public static let id = "bunny-ears-worn"
    public static let summary = "Cute worn bunny ear headband with floppy ears and a dangling carrot charm."
    public static let tags = ["prop", "headwear", "worn", "fabric", "party", "fun"]
    public static let budget = 7_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 26, elevation: 14, distance: 1.0, ground: false, studio: true)

    public init() {}

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        var m = Model(name: Self.id)
        let R: Float = 0.083
        let bandPath = (0..<44).map { i -> V3 in let a = Float(i) / 44 * 2 * .pi; return V3(cos(a) * R, 0, -sin(a) * R) }
        m.add(Prim.tube(bandPath + [bandPath[0]], radii: (0...44).map { _ in 0.0065 }, sides: 12, seamTile: 0.08, material: "fabric.velvet:F5F5F5"))
        for s: Float in [-1, 1] {
            let base = V3(s * 0.032, 0.004, -0.01)
            let tip = base + V3(s * 0.012, 0.145, -0.025)
            let mid = base + V3(s * 0.006, 0.08, -0.008)
            let path = (0...10).map { k -> V3 in let t = Float(k) / 10, u = 1 - t; return base * (u*u) + mid * (2*u*t) + tip * (t*t) }
            let rads = path.indices.map { k in 0.024 * (1 - 0.45 * Float(k) / Float(path.count - 1)) }
            m.add(Prim.tube(path, radii: rads, sides: 14, seamTile: 0.08, material: "fabric.velvet:F5F5F5"))
            // Inner ear.
            let inner = path.map { $0 + V3(0, 0, 0.004) }
            m.add(Prim.tube(inner, radii: inner.indices.map { k in 0.013 * (1 - 0.5 * Float(k) / Float(inner.count - 1)) }, sides: 12, seamTile: 0.08, material: "fabric.velvet:F8BBD0"))
        }
        // Dangling carrot charm.
        let a0: Float = -1.2
        let anchor = V3(cos(a0) * R, -0.002, -sin(a0) * R)
        let hang = (0...8).map { k -> V3 in let t = Float(k) / 8; return anchor + V3(0.006 * sin(t * 4), -0.055 * t, 0) }
        m.add(Prim.tube(hang, radii: hang.map { _ in 0.0014 }, sides: 6, seamTile: 0.04, material: "metal.chrome"))
        m.add(Prim.superellipsoid(V3(0.006, 0.018, 0.006), exponent: 2.2, subdivisions: 8, material: "plastic.matte:FB8C00"), Xform(translation: anchor + V3(0, -0.065, 0)))
        m.add(Prim.sphere(radius: 0.0045, segments: 8, material: "plastic.matte:66BB6A"), Xform(translation: anchor + V3(0, -0.048, 0)))
        _ = rng.float()
        return LODModel(m)
    }
}
