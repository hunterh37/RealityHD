/// Controlled tag vocabulary. Tests reject tags outside it, so `realityhd list <tag>` and
/// `Catalog.ids(tag:)` stay useful as the library grows. Add a tag here in the same PR that first uses it.
public enum AssetTag {
    /// `tags[0]` of every asset. Also picks the source folder: Nature/, Props/, Structures/.
    public static let kinds: [String] = ["nature", "prop", "structure"]

    public static let vocabulary: Set<String> = Set(kinds).union([
        // nature
        "tree", "deciduous", "conifer", "palm", "foliage", "flower", "grass", "rock", "ground", "terrain", "water",
        "plant", "fungus",
        // material families
        "wood", "metal", "concrete", "stone", "brick", "plastic", "glass", "ceramic", "fabric", "paper", "rubber",
        // settings
        "urban", "street", "road", "park", "outdoor", "interior", "kitchen", "tableware", "pantry", "office", "garden", "farm", "camp",
        "beach", "desert", "snow", "harbor", "rail", "construction", "industrial", "playground", "sports",
        // function
        "container", "furniture", "light", "sign", "barrier", "fence", "wall", "vehicle", "tool", "food", "decor",
        // RealityHD 3
        "leather", "workshop", "travel", "antique",
        // daily-de1
        "school", "fruit", "vegetable", "baked", "aluminium", "carbon-steel", "cardboard", "cast-iron", "enamel", "hardcover", "maple", "nonstick", "stainless", "steel", "vinyl", "wax",
        // camera bodies and lenses
        "camera",
        // RealityHD 4
        "door", "window", "electronics", "book", "building", "articulated",
        // RealityHD 5: hospital interiors; `handheld` assets are grabbable by default
        "medical", "surgical", "hospital", "handheld",
        // video FX props held in the hand
        "fx",
        // meme set 7: seasonal decor and podium gear
        "halloween", "speaker",
        // ceiling-mounted: authored in place below a ceiling at y = mount height; y = 0 is the floor under it
        "ceiling",
        // RealityHD 6: kitchen and cooking
        "appliance", "cookware", "tableware",
        // landscaping: yard props, hardscape, planting
        "landscaping", "archery",
        // architecture: facade openings and building elements sized per bay by building generators
        "architecture", "facade", "roof",
        // classical trim and ornament tiled along facade edges
        "trim", "ornament",
        // city streetscape: snap-grid road and sidewalk tiles, street furniture
        "city", "tile",
        // lineman: overhead distribution hardware, line tools and PPE
        "utility", "electrical", "ppe",
        // insects: life-size articulated bugs; locomotion tags for spawners and behaviors
        "insect", "flying", "crawling", "jumping", "glowing",
        // aerospace: launch range, hangar and flight-course obstacles
        "aerospace", "tableware",
        // floor planning: room-scale furnishing, fixtures and building interior elements; `floorplan` marks every asset in the pack
        "pantry", "floorplan", "living", "dining", "bedroom", "bathroom", "laundry", "home", "hvac", "plumbing", "stair", "commercial", "retail",
        // river pack: Ozark river settings and small boats
        "river", "boat", "headwear",
        // fishing: life-size articulated freshwater fish
        "fish",
        // fishing tackle: rods, rod components, reels and lures (MulberryRiver)
        "fishing",
        // hunting: handheld firearms, bows and ammunition
        "hunting",
        // lunar: regolith ground, boulders and craters
        "lunar",
        // terawatt: data center, semiconductor fab and chip lab equipment; `space` for orbital/solar hardware
        "datacenter", "cooling", "semiconductor", "chiplab", "micro-scale", "solar", "space", "tableware",
        "datacenter", "cooling", "semiconductor", "chiplab", "micro-scale", "solar", "space",
        "pantry",
        // rail: steam locomotives and rolling stock
        "locomotive", "steam",
        // fantasy: articulated mythical creatures
        "fantasy", "creature", "finance",
        "fantasy", "creature",
        // creatures: dinosaurs
        "dinosaur",
        // robots: articulated mechs and humanoid machines
        "robot", "mech",
        // neon: glowing sci-fi vehicles and props
        "neon", "scifi",
        // amusement: park rides and ride vehicles
        "amusement", "coaster",
        // grocery: supermarket fixtures, packaged goods and produce
        "grocery",
        // one-off project assets merged December 2026
        "aircraft", "alien", "animal", "apparel", "audio", "booster", "castle", "crown", "drink", "drone", "entertainment", "eyewear", "fairground", "fashion", "floating", "fun", "gadget", "garment", "graduation", "helicopter", "ice", "lighting", "lights", "marine", "men", "military", "monster", "night", "party", "police", "rescue", "rocket", "royal", "satellite", "scene", "ship", "submarine", "sunglasses", "tiara", "toy", "ufo", "unisex", "vintage", "weapon", "winter", "wolf", "women",
        // origin at the body centre or waterline instead of the base (aircraft, ships, floating creatures)
        "centered-origin",
        // wearables: accessories authored in the worn pose on a body anchor (see briefs/wearables.md)
        "wearable", "worn", "jewelry", "headwear",
    ])

    /// Scene tags: any vocabulary tag plus these.
    public static let sceneExtras: Set<String> = ["forest", "test", "showcase", "volcano", "glacier", "cave", "cliff", "gorge", "ocean"]
}
