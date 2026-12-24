import simd
import Foundation

/// Judge's gavel on its sound block: turned walnut mallet head 0.10 m long and 0.052 m across with brass end bands,
/// mahogany handle 0.19 m with a bulb grip and ring, round turned sound block 0.12 m across. The handle tip rests on the block.
public struct JudgeGavel: RealAsset {
    public static let id = "judge-gavel"
    public static let summary = "Judge's gavel and sound block: turned walnut head 0.10 m, mahogany handle 0.19 m, brass bands, round block."
    public static let tags = ["prop", "office", "wood", "handheld"]
    public static let budget = 10000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 35, elevation: 22, distance: 1.0, studio: true)

    /// Head wood.
    public var headWood: MaterialKey = "wood.walnut"
    /// Handle and block wood.
    public var handleWood: MaterialKey = "wood.mahogany"
    /// End bands.
    public var band: MaterialKey = "metal.brass"
    /// Head length along its axis (m).
    public var headLength: Float = 0.10
    /// Head radius at the belly (m).
    public var headRadius: Float = 0.026
    /// Handle length (m).
    public var handleLength: Float = 0.19
    /// Sound block radius (m).
    public var blockRadius: Float = 0.058
    public init() {}

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        var m = Model(name: Self.id)
        let L = headLength / 2, R = headRadius * rng.vary(1, 0.02)
        let hy = R + 0.0005                       // head axis height, head rests on the desk
        let rollZ = simd_quatf(degrees: 90, axis: V3(1, 0, 0))   // +Y axis becomes +Z
        // Head: barrel with chamfered flat faces, grooves beside the bands.
        var prof: [(Float, Float)] = [(0, -L), (R * 0.72, -L), (R * 0.84, -L + 0.0015), (R * 0.88, -L + 0.004),
                                      (R * 0.88, -L + 0.012), (R * 0.93, -L + 0.0135), (R * 0.97, -L + 0.018)]
        for i in 0...10 {
            let t = Float(i) / 10, y = -L + 0.022 + t * (headLength - 0.044)
            prof.append((R * (0.985 + 0.015 * cos((t - 0.5) * 2 * Float.pi * 0.5)), y))
        }
        prof += [(R * 0.97, L - 0.018), (R * 0.93, L - 0.0135), (R * 0.88, L - 0.012), (R * 0.88, L - 0.004),
                 (R * 0.84, L - 0.0015), (R * 0.72, L), (0, L)]
        m.add(turned(prof, segments: 64, material: headWood, seamTile: 0.2, grainVertical: true),
              Xform(translation: V3(0, hy, 0), rotation: rollZ))
        // Brass bands: a thin ring proud of the belly at each end.
        for sgn: Float in [-1, 1] {
            let yb = sgn * (L - 0.0085)
            m.add(turned([(R * 0.875, yb - 0.0045), (R * 0.905, yb - 0.0035), (R * 0.915, yb - 0.002), (R * 0.915, yb + 0.002),
                          (R * 0.905, yb + 0.0035), (R * 0.875, yb + 0.0045)], segments: 64, material: band, seamTile: 0.05),
                  Xform(translation: V3(0, hy, 0), rotation: rollZ))
        }
        // Handle: through-hole boss, tapered shaft, ring, bulb grip, domed end. Tilted up so the tip lands on the block.
        let HL = handleLength, hr: Float = 0.0105
        let tip = V3(-HL, 0.0, 0)
        _ = tip
        let tilt = atan2(Float(0.020), HL)
        let rotH = simd_quatf(angle: Float.pi / 2 - tilt, axis: V3(0, 0, 1))
        m.add(turned([(0, 0), (hr * 1.2, 0), (hr * 1.2, 0.006), (hr, 0.012), (hr * 0.92, 0.04), (hr * 0.85, 0.07),
                      (hr * 0.9, 0.1), (hr * 1.2, 0.13), (hr * 1.55, 0.15), (hr * 1.7, 0.165), (hr * 1.6, 0.18),
                      (hr * 1.2, 0.188), (0, HL)], segments: 40, material: handleWood, seamTile: 0.12, grainVertical: true),
              Xform(translation: V3(0, hy, 0), rotation: rotH))
        m.add(turned([(hr * 0.92, 0.064), (hr * 1.2, 0.0665), (hr * 1.3, 0.07), (hr * 1.2, 0.0735), (hr * 0.92, 0.076)],
                     segments: 36, material: band, seamTile: 0.04),
              Xform(translation: V3(0, hy, 0), rotation: rotH))
        // Sound block: round turned disc with a rolled top edge, foot ring and a shallow strike dish.
        let br = blockRadius, bh: Float = 0.032
        let bx = -(HL * cos(tilt) + 0.01) * 0.8 - 0.045
        m.add(turned([(0, 0), (br - 0.002, 0), (br, 0.002), (br, 0.007), (br - 0.003, 0.0085), (br - 0.004, 0.011), (br - 0.004, bh - 0.008),
                      (br - 0.002, bh - 0.004), (br - 0.0005, bh - 0.002), (br - 0.004, bh), (br - 0.012, bh), (br * 0.66, bh - 0.0012),
                      (br * 0.4, bh - 0.001), (0, bh - 0.001)], segments: 72, material: handleWood, seamTile: 0.2, grainVertical: false),
              Xform(translation: V3(bx, 0, 0)))
        groundAO(&m, height: 0.03)
        return LODModel(m)
    }
}
