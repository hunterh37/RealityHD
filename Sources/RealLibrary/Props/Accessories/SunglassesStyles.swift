import Foundation
import RealityKit
import RealKit
import simd

/// The sunglasses catalog: twelve styles, each a `SunglassesKit` design with its own frame hardware,
/// lens tint and proportions. All of them wear the same way (origin at the lens-frame bottom, +Z forward),
/// so `HeadFitSpec.eyewear` seats any of them on a tracked face.
///
/// Styles are split across the men's and women's runs the way the shapes actually sell: navigator,
/// wayfarer, clubmaster, aviator and shield read masculine; cat-eye, oversized, butterfly and oval read
/// feminine; round, hexagon and rimless are unisex.

/// A catalog entry. `RealAsset` conformers below are one-liners over this.
struct SunglassesStyle: Sendable {
    var id: String
    var summary: String
    var tags: [String]
    var shape: SunglassesShape
    var frame: MaterialKey
    var tint: SunglassesTint
    var sleeve: MaterialKey
    var lensScale: Float = 1
    var wrap: Float = 0
    var budget: Int = 14_000

    var design: SunglassesDesign {
        SunglassesDesign(shape: shape, frame: frame, tint: tint, sleeve: sleeve,
                         pad: "rubber.silicone-clear", hardware: hardware)
    }

    /// Hinge/hardware metal follows the frame when the frame is bare metal, else stainless.
    var hardware: MaterialKey {
        switch frame {
        case "metal.gold", "metal.gold-jewelry": "metal.gold-jewelry"
        case "metal.silver", "metal.titanium-satin", "metal.titanium": "metal.silver"
        case "metal.rose-gold": "metal.rose-gold"
        default: "metal.stainless"
        }
    }
}

/// Which wearer a style is cut for. Mirrors the tags on the catalog entries.
public enum SunglassesGroup: String, CaseIterable, Sendable, Codable {
    case men, women, unisex
    public var title: String {
        switch self { case .men: "Men" case .women: "Women" case .unisex: "Unisex" }
    }
}

/// A ready-to-wear frame the app can list, preview and rebuild. `design` is the same value the
/// customizer edits, so a preset and a user-configured frame share one geometry path.
public struct SunglassesPreset: Sendable, Identifiable, Hashable {
    public var id: String
    public var name: String
    public var group: SunglassesGroup
    public var design: SunglassesDesign

    public init(id: String, name: String, group: SunglassesGroup, design: SunglassesDesign) {
        self.id = id; self.name = name; self.group = group; self.design = design
    }
}

public enum SunglassesCatalog {
    static let all: [SunglassesStyle] = [
        SunglassesStyle(
            id: "sunglasses-aviator",
            summary: "Aviator sunglasses: gold double-bridge wire frame, teardrop gradient lenses with acetate temple tips, 14 cm wide.",
            tags: ["prop", "headwear", "worn", "eyewear", "sunglasses", "men", "unisex", "metal", "glass"],
            shape: .aviator, frame: "metal.gold", tint: .g15,
            sleeve: "plastic.acetate-tortoise"),
        SunglassesStyle(
            id: "sunglasses-navigator",
            summary: "Navigator sunglasses: satin steel squarish pilot frame with a double bridge, smoke gradient lenses, 14.2 cm wide, men's.",
            tags: ["prop", "headwear", "worn", "eyewear", "sunglasses", "men", "metal", "glass"],
            shape: .navigator, frame: "metal.titanium-satin", tint: .g15,
            sleeve: "plastic.acetate-black", lensScale: 1.04),
        SunglassesStyle(
            id: "sunglasses-wayfarer",
            summary: "Wayfarer sunglasses: thick polished black acetate trapezoid frame, keyhole bridge, warm brown gradient lenses, 14.5 cm wide.",
            tags: ["prop", "headwear", "worn", "eyewear", "sunglasses", "men", "unisex", "plastic", "glass"],
            shape: .wayfarer, frame: "plastic.acetate-black", tint: .brown,
            sleeve: "plastic.acetate-black", lensScale: 1.05),
        SunglassesStyle(
            id: "sunglasses-clubmaster",
            summary: "Clubmaster sunglasses: black acetate browline over a gold wire lower rim, keyhole bridge, charcoal lenses, 14.3 cm wide, men's.",
            tags: ["prop", "headwear", "worn", "eyewear", "sunglasses", "men", "plastic", "metal", "glass"],
            shape: .clubmaster, frame: "plastic.acetate-black", tint: .g15,
            sleeve: "plastic.acetate-black"),
        SunglassesStyle(
            id: "sunglasses-shield",
            summary: "Shield sunglasses: one wrapped polycarbonate pane in a matte black sports frame, gold flash mirror band, 15 cm wide, men's.",
            tags: ["prop", "headwear", "worn", "eyewear", "sunglasses", "men", "sports", "glass"],
            shape: .shield, frame: "plastic.acetate-black", tint: .g15,
            sleeve: "plastic.acetate-black", lensScale: 1.0),
        SunglassesStyle(
            id: "sunglasses-round",
            summary: "Round sunglasses: thin gold wire circular frames, flat green lenses, keyhole bridge, 13.6 cm wide, unisex retro.",
            tags: ["prop", "headwear", "worn", "eyewear", "sunglasses", "unisex", "metal", "glass"],
            shape: .round, frame: "metal.gold", tint: .g15,
            sleeve: "plastic.acetate-honey"),
        SunglassesStyle(
            id: "sunglasses-hexagon",
            summary: "Hexagon sunglasses: faceted titanium hexagon wire frames, blue-grey lenses, 13.8 cm wide, unisex.",
            tags: ["prop", "headwear", "worn", "eyewear", "sunglasses", "unisex", "metal", "glass"],
            shape: .hexagon, frame: "metal.titanium", tint: .blue,
            sleeve: "plastic.acetate-black"),
        SunglassesStyle(
            id: "sunglasses-rimless",
            summary: "Rimless sunglasses: floating smoke lenses on polished silver mounts and temples, 13.9 cm wide, unisex.",
            tags: ["prop", "headwear", "worn", "eyewear", "sunglasses", "unisex", "metal", "glass"],
            shape: .rimless, frame: "metal.silver", tint: .g15,
            sleeve: "plastic.acetate-black"),
        SunglassesStyle(
            id: "sunglasses-cateye",
            summary: "Cat-eye sunglasses: upswept oxblood acetate frame, rose gradient lenses, gold hinge rivets, 13.8 cm wide, women's.",
            tags: ["prop", "headwear", "worn", "eyewear", "sunglasses", "women", "plastic", "glass"],
            shape: .catEye, frame: "plastic.acetate-oxblood", tint: .rose,
            sleeve: "plastic.acetate-oxblood", lensScale: 1.02),
        SunglassesStyle(
            id: "sunglasses-oversized",
            summary: "Oversized sunglasses: large crystal acetate squircle frame, blush gradient lenses, 14.8 cm wide, women's.",
            tags: ["prop", "headwear", "worn", "eyewear", "sunglasses", "women", "plastic", "glass"],
            shape: .oversized, frame: "plastic.acetate-crystal", tint: .rose,
            sleeve: "plastic.acetate-crystal", lensScale: 1.10),
        SunglassesStyle(
            id: "sunglasses-butterfly",
            summary: "Butterfly sunglasses: swept honey acetate wings with gilt temples, brown gradient lenses, 15.2 cm wide, women's.",
            tags: ["prop", "headwear", "worn", "eyewear", "sunglasses", "women", "plastic", "glass"],
            shape: .butterfly, frame: "plastic.acetate-honey", tint: .brown,
            sleeve: "plastic.acetate-honey", lensScale: 1.12),
        SunglassesStyle(
            id: "sunglasses-oval",
            summary: "Oval sunglasses: slim rose-gold wire ovals with a silver flash mirror, 14.4 cm wide, women's.",
            tags: ["prop", "headwear", "worn", "eyewear", "sunglasses", "women", "metal", "glass"],
            shape: .oval, frame: "metal.rose-gold", tint: .mirrorSilver,
            sleeve: "plastic.acetate-honey", lensScale: 1.04),
    ]

    static func style(_ id: String) -> SunglassesStyle? { all.first { $0.id == id } }

    /// Public catalog for apps: id, display name, group and the editable design.
    public static let presets: [SunglassesPreset] = all.map { s in
        let group: SunglassesGroup = s.tags.contains("men") ? .men : (s.tags.contains("women") ? .women : .unisex)
        return SunglassesPreset(id: s.id, name: displayName(s.id), group: group, design: s.design)
    }

    public static func preset(_ id: String) -> SunglassesPreset? { presets.first { $0.id == id } }

    /// Build any design as a live entity at LOD0. Used by the customizer for instant part swaps.
    @MainActor
    public static func entity(_ design: SunglassesDesign, seed: UInt64 = 1) async throws -> ModelEntity {
        try await SunglassesKit.build(design, seed: seed, lod: 0).modelEntityAsync()
    }

    /// "sunglasses-cateye" -> "Cat-Eye".
    static func displayName(_ id: String) -> String {
        let key = id.replacingOccurrences(of: "sunglasses-", with: "")
        let names: [String: String] = [
            "aviator": "Aviator", "navigator": "Navigator", "wayfarer": "Wayfarer",
            "clubmaster": "Clubmaster", "shield": "Shield", "round": "Round",
            "hexagon": "Hexagon", "rimless": "Rimless", "cateye": "Cat-Eye",
            "oversized": "Oversized", "butterfly": "Butterfly", "oval": "Oval",
        ]
        return names[key] ?? key.capitalized
    }
}

/// Shared build: every style is the same kit with a different design, at three LOD levels.
extension SunglassesCatalog {
    static func model(_ style: SunglassesStyle, seed: UInt64) -> LODModel {
        var levels: [Model] = []
        for l in 0..<3 {
            var m = SunglassesKit.build(style.design, seed: seed, lod: l)
            let b = m.bounds
            m = m.transformed(Xform(translation: V3(-(b.min.x + b.max.x) / 2, -b.min.y, 0)))
            levels.append(m)
        }
        return LODModel(levels: levels, switchDistances: [0.7, 1.9])
    }
}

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

public struct SunglassesNavigator: RealAsset {
    static let style = SunglassesCatalog.style("sunglasses-navigator")!
    public static var id: String { style.id }
    public static var summary: String { style.summary }
    public static var tags: [String] { style.tags }
    public static var budget: Int { style.budget }
    public static var author: String { "realityhd" }
    public static var preview: PreviewHint { PreviewHint(azimuth: 18, elevation: 10, distance: 1.35, studio: true) }
    public init() {}
    public func build(seed: UInt64) -> LODModel { SunglassesCatalog.model(Self.style, seed: seed) }
}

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

public struct SunglassesClubmaster: RealAsset {
    static let style = SunglassesCatalog.style("sunglasses-clubmaster")!
    public static var id: String { style.id }
    public static var summary: String { style.summary }
    public static var tags: [String] { style.tags }
    public static var budget: Int { style.budget }
    public static var author: String { "realityhd" }
    public static var preview: PreviewHint { PreviewHint(azimuth: 24, elevation: 12, distance: 1.32, studio: true) }
    public init() {}
    public func build(seed: UInt64) -> LODModel { SunglassesCatalog.model(Self.style, seed: seed) }
}

public struct SunglassesShield: RealAsset {
    static let style = SunglassesCatalog.style("sunglasses-shield")!
    public static var id: String { style.id }
    public static var summary: String { style.summary }
    public static var tags: [String] { style.tags }
    public static var budget: Int { style.budget }
    public static var author: String { "realityhd" }
    public static var preview: PreviewHint { PreviewHint(azimuth: 30, elevation: 8, distance: 1.28, studio: true) }
    public init() {}
    public func build(seed: UInt64) -> LODModel { SunglassesCatalog.model(Self.style, seed: seed) }
}

public struct SunglassesRound: RealAsset {
    static let style = SunglassesCatalog.style("sunglasses-round")!
    public static var id: String { style.id }
    public static var summary: String { style.summary }
    public static var tags: [String] { style.tags }
    public static var budget: Int { style.budget }
    public static var author: String { "realityhd" }
    public static var preview: PreviewHint { PreviewHint(azimuth: 20, elevation: 12, distance: 1.32, studio: true) }
    public init() {}
    public func build(seed: UInt64) -> LODModel { SunglassesCatalog.model(Self.style, seed: seed) }
}

public struct SunglassesHexagon: RealAsset {
    static let style = SunglassesCatalog.style("sunglasses-hexagon")!
    public static var id: String { style.id }
    public static var summary: String { style.summary }
    public static var tags: [String] { style.tags }
    public static var budget: Int { style.budget }
    public static var author: String { "realityhd" }
    public static var preview: PreviewHint { PreviewHint(azimuth: 22, elevation: 14, distance: 1.32, studio: true) }
    public init() {}
    public func build(seed: UInt64) -> LODModel { SunglassesCatalog.model(Self.style, seed: seed) }
}

public struct SunglassesRimless: RealAsset {
    static let style = SunglassesCatalog.style("sunglasses-rimless")!
    public static var id: String { style.id }
    public static var summary: String { style.summary }
    public static var tags: [String] { style.tags }
    public static var budget: Int { style.budget }
    public static var author: String { "realityhd" }
    public static var preview: PreviewHint { PreviewHint(azimuth: 20, elevation: 10, distance: 1.32, studio: true) }
    public init() {}
    public func build(seed: UInt64) -> LODModel { SunglassesCatalog.model(Self.style, seed: seed) }
}

public struct SunglassesCatEye: RealAsset {
    static let style = SunglassesCatalog.style("sunglasses-cateye")!
    public static var id: String { style.id }
    public static var summary: String { style.summary }
    public static var tags: [String] { style.tags }
    public static var budget: Int { style.budget }
    public static var author: String { "realityhd" }
    public static var preview: PreviewHint { PreviewHint(azimuth: 28, elevation: 14, distance: 1.32, studio: true) }
    public init() {}
    public func build(seed: UInt64) -> LODModel { SunglassesCatalog.model(Self.style, seed: seed) }
}

public struct SunglassesOversized: RealAsset {
    static let style = SunglassesCatalog.style("sunglasses-oversized")!
    public static var id: String { style.id }
    public static var summary: String { style.summary }
    public static var tags: [String] { style.tags }
    public static var budget: Int { style.budget }
    public static var author: String { "realityhd" }
    public static var preview: PreviewHint { PreviewHint(azimuth: 24, elevation: 12, distance: 1.35, studio: true) }
    public init() {}
    public func build(seed: UInt64) -> LODModel { SunglassesCatalog.model(Self.style, seed: seed) }
}

public struct SunglassesButterfly: RealAsset {
    static let style = SunglassesCatalog.style("sunglasses-butterfly")!
    public static var id: String { style.id }
    public static var summary: String { style.summary }
    public static var tags: [String] { style.tags }
    public static var budget: Int { style.budget }
    public static var author: String { "realityhd" }
    public static var preview: PreviewHint { PreviewHint(azimuth: 30, elevation: 16, distance: 1.35, studio: true) }
    public init() {}
    public func build(seed: UInt64) -> LODModel { SunglassesCatalog.model(Self.style, seed: seed) }
}

public struct SunglassesOval: RealAsset {
    static let style = SunglassesCatalog.style("sunglasses-oval")!
    public static var id: String { style.id }
    public static var summary: String { style.summary }
    public static var tags: [String] { style.tags }
    public static var budget: Int { style.budget }
    public static var author: String { "realityhd" }
    public static var preview: PreviewHint { PreviewHint(azimuth: 24, elevation: 10, distance: 1.35, studio: true) }
    public init() {}
    public func build(seed: UInt64) -> LODModel { SunglassesCatalog.model(Self.style, seed: seed) }
}
