import simd
import Foundation

/// Silly bee antennae headband: yellow band, two springy antennae with fuzzy pom tips, and tiny dangling
/// honey drop charms. Origin at band centre, +Y up, +Z forward.
public struct BeeAntennaeWorn: RealAsset {
    public static let id = "bee-antennae-worn"
    public static let summary = "Silly bee antennae headband with bouncy pom tips and dangling honey drop charms."
    public static let tags = ["prop", "headwear", "worn", "party", "fun"]
    public static let budget = 6_500
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 24, elevation: 14, distance: 1.0, ground: false, studio: true)

    public init() {}

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        var m = Model(name: Self.id)
        let R: Float = 0.083
        let bandPath = (0..<40).map { i -> V3 in let a = Float(i) / 40 * 2 * .pi; return V3(cos(a) * R, 0, -sin(a) * R) }
        m.add(Prim.tube(bandPath + [bandPath[0]], radii: (0...40).map { _ in 0.006 }, sides: 12, seamTile: 0.08, material: "plastic.matte:111111"))
        for s: Float in [-1, 1] {
            let base = V3(s * 0.028, 0.004, -0.006)
            let path = (0...12).map { k -> V3 in
                let t = Float(k) / 12
                return base + V3(s * 0.008 * sin(t * 5), 0.14 * t, -0.01 * t)
            }
            m.add(Prim.tube(path, radii: path.map { _ in 0.0018 }, sides: 6, seamTile: 0.04, material: "plastic.matte:222222"))
            m.add(Prim.superellipsoid(V3(repeating: 0.036), exponent: 2, subdivisions: 7, material: "fabric.velvet:FFD54F"), Xform(translation: path.last!))
            m.add(Prim.superellipsoid(V3(repeating: 0.014), exponent: 2, subdivisions: 5, material: "fabric.velvet:111111"), Xform(translation: path.last! + V3(0, 0, 0.014)))
            // Dangling honey charm.
            let hpath = (0...6).map { k -> V3 in let t = Float(k) / 6; return path.last! + V3(0, -0.032 * t, 0.012) }
            m.add(Prim.tube(hpath, radii: hpath.map { _ in 0.0012 }, sides: 5, seamTile: 0.04, material: "metal.chrome"))
            m.add(Prim.superellipsoid(V3(0.006, 0.0085, 0.006), exponent: 2.0, subdivisions: 4, material: "plastic.gloss:FFB300"), Xform(translation: hpath.last!))
        }
        _ = rng.float()
        return LODModel(m)
    }
}
