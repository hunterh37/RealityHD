import Foundation
import simd

/// The twelve catalog styles. Men's: navigator, wayfarer, clubmaster, aviator, shield.
/// Women's: cat-eye, oversized, butterfly, oval. Unisex: round, hexagon, rimless.
public struct SunglassesAviator: RealAsset {
    static let style = SunglassesCatalog.style("sunglasses-aviator")!
    public static var id: String { style.id }
    public static var summary: String { style.summary }
    public static var tags: [String] { style.tags }
    public static var budget: Int { style.budget }
    public static var author: String { "realityhd" }
    public static var preview: PreviewHint { PreviewHint(azimuth: 22, elevation: 12, distance: 1.35, studio: true) }
    public init() {}
    public func build(seed: UInt64) -> LODModel { SunglassesCatalog.model(Self.style, seed: seed) }
}
