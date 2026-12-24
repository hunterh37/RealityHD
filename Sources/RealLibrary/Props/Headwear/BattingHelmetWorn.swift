import Foundation
import simd

/// Batting helmet in its worn pose: front +Z, +Y up, origin at the opening centre on the ear line, left flap at +X.
public struct BattingHelmetWorn: RealAsset {
    public static let id = "batting-helmet-worn"
    public static let summary = "Batting helmet in worn pose: glossy shell, left ear flap, foam liner, origin at the opening centre on the ear line."
    public static let tags = ["prop", "headwear", "worn", "sports", "plastic"]
    public static let budget = 10000
    public static let author = "hunter"
    public static let preview = PreviewHint(azimuth: 55, elevation: 20, distance: 0.9, ground: false, studio: true)
    /// Shell material key.
    public var shell: MaterialKey = "plastic.helmet"
    /// true: flap on the left (right-handed batter).
    public var leftFlap: Bool = true
    public init() {}
    public func build(seed: UInt64) -> LODModel {
        var h = BattingHelmet(); h.worn = true; h.shell = shell; h.leftFlap = leftFlap
        return h.build(seed: seed)
    }
}
