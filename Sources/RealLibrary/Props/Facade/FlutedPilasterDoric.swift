import simd
import Foundation

/// Greek Revival Doric pilaster: stepped plinth, shaft built from four drums with seven arrised flutes,
/// necking with three annulets, echinus, abacus. Wall plane at z = 0.
public struct FlutedPilasterDoric: RealAsset {
    public static let id = "fluted-pilaster-doric"
    public static let summary = "Doric pilaster, 3.2 m: seven arrised flutes, drum joints, annulets, echinus, abacus, stepped plinth."
    public static let tags = ["prop", "architecture", "facade", "trim", "stone", "decor"]
    public static let budget = 12000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 28, elevation: 8, distance: 1.0)

    public var width: Float = 0.4
    public var height: Float = 3.2
    public var projection: Float = 0.15
    public var stone: MaterialKey = "stone.cast-stone"
    public var stoneAlt: MaterialKey = "stone.limestone"
    public var sooted: MaterialKey = "stone.limestone-sooted"
    public init() {}

    /// Shaft cross-section: back on z = 0, flat sides, `flutes` arrised flutes across the front.
    static func shaftOutline(width w: Float, depth d: Float, flutes n: Int, cut: Float) -> [V2] {
        let hw = w / 2
        var pts: [V2] = [V2(-hw, 0), V2(hw, 0), V2(hw, d)]
        let fw = w / Float(n)
        for i in 0..<n {
            let xr = hw - Float(i) * fw
            for k in 1...8 {
                let t = Float(k) / 8
                pts.append(V2(xr - t * fw, d - cut * sin(t * .pi)))
            }
        }
        return Shape2D.deduped(pts)
    }

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        var m = Model(name: Self.id)
        let W = width, H = height, D = projection
        let shaftW = W - 0.08, shaftD: Float = 0.118
        // Stylobate steps: lower slab then a narrower plinth.
        FA.box(&m, V3(W, 0.06, D), V3(0, 0.03, D / 2), sooted, r: 0.004)
        FA.box(&m, V3(W - 0.03, 0.05, D - 0.012), V3(0, 0.085, (D - 0.012) / 2), stone, r: 0.004)
        let baseTop: Float = 0.11
        let capH: Float = 0.05 + 0.034 + 0.045 + 0.05
        let shaftH = H - baseTop - capH
        // Shaft: four drums, joint lines open by 1.5 mm over a dark core.
        let outline = Self.shaftOutline(width: shaftW, depth: shaftD, flutes: 7, cut: 0.017)
        let drum = (shaftH - 3 * 0.0015) / 4
        FA.box(&m, V3(shaftW - 0.01, shaftH, shaftD - 0.02), V3(0, baseTop + shaftH / 2, (shaftD - 0.02) / 2), sooted, r: 0.002)
        for i in 0..<4 {
            let y0 = baseTop + Float(i) * (drum + 0.0015)
            m.add(Prim.extrude(outline, depth: drum, bevel: 0.0015, bevelSegments: 1, material: i == 0 ? sooted : (i % 2 == 0 ? stone : stoneAlt)),
                  Xform(translation: V3(0, y0 + drum / 2, 0), rotation: FA.q(90, FA.X)).jittered(&rng))
        }
        // Repair patch: a mismatched mortar fill on one flute near the foot.
        FA.box(&m, V3(0.05, 0.14, 0.003), V3(-shaftW / 2 + 0.075, baseTop + 0.35, shaftD - 0.011), "stone.sandstone", r: 0.0008)
        // Necking, annulets, echinus, abacus.
        var y = baseTop + shaftH
        FA.box(&m, V3(shaftW - 0.004, 0.05, shaftD - 0.002), V3(0, y + 0.025, (shaftD - 0.002) / 2), stone, r: 0.002)
        y += 0.05
        for _ in 0..<3 {
            FA.run(&m, [V2(0, 0), V2(shaftD + 0.004, 0), V2(shaftD + 0.004, 0.0075), V2(0, 0.0075)], length: shaftW + 0.008, at: V3(0, y, 0), stoneAlt, bevel: 0.0012)
            y += 0.0113
        }
        FA.run(&m, [V2(0, 0), V2(0.122, 0), V2(0.126, 0.007), V2(0.136, 0.017), V2(0.147, 0.03), V2(0.150, 0.045), V2(0, 0.045)],
               length: shaftW + 0.02, at: V3(0, y, 0), sooted, bevel: 0.0015)
        y += 0.045
        FA.box(&m, V3(W, 0.05, D), V3(0, y + 0.025, D / 2), sooted, r: 0.003)
        // Weathering: a soot streak under the abacus and a hairline crack.
        FA.box(&m, V3(0.05, 0.1, 0.002), V3(shaftW / 2 - 0.06, baseTop + shaftH * 0.62, shaftD - 0.012), "stone.sandstone", r: 0.0008)
        FA.box(&m, V3(0.002, 0.18, 0.001), V3(shaftW * 0.18, baseTop + shaftH - 0.2, shaftD - 0.011), sooted, r: 0.0003)
        groundAO(&m, height: 0.2, floor: 0.7)
        return LODModel(FA.centerZ(m))
    }
}
