import simd
import Foundation

/// Worn party cone hat with a pom-pom and two dangling curly ribbons. Origin at the centre of the head
/// opening, +Y up, +Z forward.
public struct PartyConeHatWorn: RealAsset {
    public static let id = "party-cone-hat-worn"
    public static let summary = "Worn striped party cone hat with a pom-pom top and dangling curly ribbons."
    public static let tags = ["prop", "headwear", "worn", "party", "paper", "fun"]
    public static let budget = 7_500
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 24, elevation: 16, distance: 1.0, ground: false, studio: true)

    public var base: UInt32 = 0x42A5F5
    public var stripe: UInt32 = 0xFFEE58
    public init() {}

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        var m = Model(name: Self.id)
        let R: Float = 0.086, H: Float = 0.19
        for band in 0..<5 {
            let y0 = Float(band) / 5 * H
            let y1 = Float(band + 1) / 5 * H
            let r0 = R * (1 - y0 / H) + 0.001
            let r1 = R * (1 - y1 / H) + 0.001
            let mat = "plastic.matte:\(String((band % 2 == 0 ? base : stripe), radix: 16, uppercase: true))"
            m.add(Prim.lathe([V2(r0, y0), V2(r1, y1), V2(max(0, r1 - 0.0015), y1), V2(max(0, r0 - 0.0015), y0)], segments: 48, seamTile: 0.1, material: mat))
        }
        m.add(Prim.sphere(radius: 0.016, segments: 16, material: "fabric.velvet:FF7043"), Xform(translation: V3(0, H + 0.008, 0)))
        // Elastic chin hint tucked under band.
        m.add(Prim.torus(major: R - 0.004, minor: 0.0012, segments: 40, sides: 6, arc: 1.2, material: "plastic.matte:222222"), Xform(translation: V3(0, -0.002, 0), rotation: simd_quatf(angle: .pi, axis: V3(0, 1, 0))))
        // Dangling curly ribbons from the back rim.
        for s: Float in [-1, 1] {
            let anchor = V3(s * 0.03, 0.0, -(R - 0.01))
            let path = (0...14).map { k -> V3 in
                let t = Float(k) / 14
                let curl = sin(t * 10) * 0.012
                return anchor + V3(s * curl, -0.14 * t, -curl * 0.5)
            }
            m.add(Prim.tube(path, radii: path.map { _ in 0.0032 }, sides: 8, seamTile: 0.05, material: "plastic.gloss:\(String((s < 0 ? 0xEF5350 : 0x66BB6A), radix: 16, uppercase: true))"))
        }
        _ = rng.float()
        return LODModel(m)
    }
}
