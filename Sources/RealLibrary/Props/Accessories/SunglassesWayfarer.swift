import Foundation
import simd

public struct SunglassesWayfarer: RealAsset {
    static let style = SunglassesCatalog.style("sunglasses-wayfarer")!
    public static var id: String { style.id }
    public static var summary: String { style.summary }
    public static var tags: [String] { style.tags }
    public static var budget: Int { style.budget }
    public static var author: String { "realityhd" }
    public static var preview: PreviewHint { PreviewHint(azimuth: 26, elevation: 14, distance: 1.32, studio: true) }
    public init() {}
    public func build(seed: UInt64) -> LODModel { SunglassesCatalog.model(Self.style, seed: seed) }
}
