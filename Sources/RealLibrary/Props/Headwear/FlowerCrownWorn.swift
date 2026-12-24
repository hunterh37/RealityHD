import simd
import Foundation

/// Worn flower crown: a leafy vine ring resting on the head with blossoms and a few dangling ribbon tails
/// at the back. Origin at ring centre, +Y up, +Z forward.
public struct FlowerCrownWorn: RealAsset {
    public static let id = "flower-crown-worn"
    public static let summary = "Worn flower crown with blossoms around the band and dangling ribbon tails at the back."
    public static let tags = ["prop", "headwear", "worn", "nature", "party", "fun"]
    public static let budget = 9_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 28, elevation: 18, distance: 1.0, ground: false, studio: true)

    public init() {}

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        var m = Model(name: Self.id)
        let R: Float = 0.082
        let ringPath = (0..<48).map { i -> V3 in let a = Float(i) / 48 * 2 * .pi; return V3(cos(a) * R, 0.006 * sin(a * 3), -sin(a) * R) }
        m.add(Prim.tube(ringPath + [ringPath[0]], radii: (0...48).map { _ in 0.0032 }, sides: 8, seamTile: 0.06, material: "plastic.matte:5D7A3A"))
        let petals: [UInt32] = [0xFF8A80, 0xFFF59D, 0xB39DDB, 0x80DEEA, 0xF48FB1]
        for i in 0..<10 {
            let a = Float(i) / 10 * 2 * .pi
            let p = V3(cos(a) * R, 0.01, -sin(a) * R)
            let c = petals[i % petals.count]
            m.add(Prim.superellipsoid(V3(repeating: 0.024), exponent: 2, subdivisions: 5, material: "fabric.velvet:\(String(c, radix: 16, uppercase: true))"), Xform(translation: p))
            m.add(Prim.superellipsoid(V3(repeating: 0.009), exponent: 2, subdivisions: 3, material: "plastic.matte:FFD54F"), Xform(translation: p + V3(0, 0.002, 0)))
            // Small leaf.
            let lp = p + V3(cos(a) * 0.012, -0.003, -sin(a) * 0.012)
            m.add(Prim.superellipsoid(V3(0.010, 0.002, 0.005), exponent: 2.4, subdivisions: 2, material: "plastic.matte:6FA35A"), Xform(translation: lp, rotation: simd_quatf(angle: a, axis: V3(0,1,0))))
        }
        // Dangling ribbons at back.
        for s: Float in [-1, 1] {
            let anchor = V3(s * 0.018, 0, -R)
            let path = (0...10).map { k -> V3 in let t = Float(k) / 10; return anchor + V3(s * 0.01 * sin(t * 3), -0.11 * t, -0.01 * t) }
            m.add(Prim.tube(path, radii: path.map { _ in 0.004 }, sides: 8, seamTile: 0.05, material: "fabric.felt:F8BBD0"))
        }
        _ = rng.float()
        return LODModel(m)
    }
}
