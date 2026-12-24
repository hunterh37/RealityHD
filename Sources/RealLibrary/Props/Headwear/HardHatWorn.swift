import Foundation
import simd

/// Hard hat in its worn pose: front +Z, +Y up, origin at the centre of the suspension headband ring plane
/// (the plane where the forehead meets the hat). The ratchet knob is at the back (-Z). No ground AO.
public struct HardHatWorn: RealAsset {
    public static let id = "hard-hat-worn"
    public static let summary = "White Class E hard hat in worn pose: origin at the headband ring centre, front +Z, ratchet knob at the back."
    public static let tags = ["prop", "headwear", "worn", "ppe", "plastic"]
    public static let budget = 9000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 35, elevation: 20, distance: 0.9, ground: false, studio: true)
    /// Shell colour (sRGB hex).
    public var shellColor: UInt32 = 0xE4E2DC
    public init() {}
    public func build(seed: UInt64) -> LODModel {
        var h = HardHat(); h.shellColor = shellColor; h.worn = true
        return h.build(seed: seed)
    }
}
