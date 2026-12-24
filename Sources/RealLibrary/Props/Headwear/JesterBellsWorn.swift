import simd
import Foundation

/// Silly jester cap worn on the head: soft three-point crown hugging the scalp with a dangling bell on each
/// floppy tip. Origin at the centre of the head opening, +Y up, +Z forward.
public struct JesterBellsWorn: RealAsset {
    public static let id = "jester-bells-worn"
    public static let summary = "Silly worn jester cap with three floppy points and dangling jingle bells."
    public static let tags = ["prop", "headwear", "worn", "fabric", "party", "fun"]
    public static let budget = 14_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 32, elevation: 18, distance: 1.0, ground: false, studio: true)

    public var colors: [UInt32] = [0xE53935, 0xFFD54F, 0x43A047]
    public var bell: MaterialKey = "metal.brass"
    public init() {}

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        var m = Model(name: Self.id)
        let R: Float = 0.084, bandY: Float = 0.0, H: Float = 0.055
        // Base band ring.
        let seg = 48
        var band: [V2] = [V2(R - 0.008, bandY - 0.012), V2(R + 0.002, bandY - 0.010), V2(R + 0.003, bandY + 0.010), V2(R - 0.009, bandY + 0.008)]
        m.add(Prim.lathe(band, segments: seg, seamTile: 0.12, material: "fabric.velvet:\(String(colors[0], radix: 16, uppercase: true))"))
        // Three floppy points with bells.
        for i in 0..<3 {
            let a = Float(i) / 3 * 2 * .pi + 0.2
            let dir = V3(cos(a), 0, -sin(a))
            let base = dir * (R - 0.002) + V3(0, bandY + 0.006, 0)
            let tip = base + dir * 0.11 + V3(0, 0.10 + Float(i) * 0.01, 0)
            let mid = base + dir * 0.06 + V3(0, 0.055, 0)
            let path = (0...10).map { k -> V3 in
                let t = Float(k) / 10
                let u = 1 - t
                return base * (u * u) + mid * (2 * u * t) + tip * (t * t)
            }
            let radii = path.indices.map { k in 0.022 * (1 - 0.72 * Float(k) / Float(path.count - 1)) }
            m.add(Prim.tube(path, radii: radii, sides: 16, seamTile: 0.08, material: "fabric.velvet:\(String(colors[i % colors.count], radix: 16, uppercase: true))"))
            // Dangling bell and clapper.
            let hang = tip + V3(0, -0.022, 0)
            m.add(Prim.superellipsoid(V3(0.011, 0.012, 0.011), exponent: 2.2, subdivisions: 8, material: bell), Xform(translation: hang))
            m.add(Prim.sphere(radius: 0.0032, segments: 10, material: "metal.chrome"), Xform(translation: hang + V3(0, -0.008, 0)))
            // Jingle slit hint.
            m.add(Prim.roundedBox(V3(0.012, 0.0012, 0.004), radius: 0.0004, bevelSegments: 1, material: "plastic.matte:3A2B00"), Xform(translation: hang + V3(0, -0.002, 0.0105)))
        }
        _ = rng.float()
        groundAO(&m, height: 0.02, floor: 0.8)
        return LODModel(m)
    }
}
