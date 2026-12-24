import RealCore

public extension MaterialLibrary {
    /// Fine jewelry: polished precious metals, faceted gemstones and pearls for tiaras and crowns.
    /// Gems are opaque high-specular dielectrics with clearcoat so facets flash under a key light. Tint for color
    /// (`gem.diamond:F6B8D0`, `metal.silver:E8D0C0`).
    static let jewelry: [MaterialSpec] = [
        // Sterling silver, rhodium-bright with faint polishing swirls.
        MaterialSpec(key: "metal.silver", program: .polishedMetal).with {
            $0.colorA = linear(0xECEDEF); $0.colorB = linear(0xB9BCC2); $0.colorC = linear(0xA4A7AD)
            $0.knobs = V4(0.06, 0.0, 0, 0.12); $0.seed = 7301; $0.tileSize = 0.02; $0.normalStrength = 0.2
            $0.hasMetallicMap = true; $0.metallic = 1; $0.roughness = 0.12
        },
        // 18k yellow gold, high polish.
        MaterialSpec(key: "metal.gold-jewelry", program: .polishedMetal).with {
            $0.colorA = linear(0xF2C65A); $0.colorB = linear(0xB88A2E); $0.colorC = linear(0x9C7426)
            $0.knobs = V4(0.06, 0.0, 0, 0.12); $0.seed = 7302; $0.tileSize = 0.02; $0.normalStrength = 0.2
            $0.hasMetallicMap = true; $0.metallic = 1; $0.roughness = 0.14
        },
        // 18k rose gold.
        MaterialSpec(key: "metal.rose-gold", program: .polishedMetal).with {
            $0.colorA = linear(0xEDB49A); $0.colorB = linear(0xB57A62); $0.colorC = linear(0x9A6450)
            $0.knobs = V4(0.06, 0.0, 0, 0.12); $0.seed = 7303; $0.tileSize = 0.02; $0.normalStrength = 0.2
            $0.hasMetallicMap = true; $0.metallic = 1; $0.roughness = 0.14
        },
        // Brilliant-cut diamond: near-white, mirror facets, partial metallic for fire under realtime IBL.
        MaterialSpec(key: "gem.diamond", program: nil).with {
            $0.baseColor = linear3(0xF4F8FF); $0.roughness = 0.0; $0.metallic = 0.85; $0.specular = 1; $0.clearcoat = 1
        },
        MaterialSpec(key: "gem.sapphire", program: nil).with {
            $0.baseColor = linear3(0x0E2A8C); $0.roughness = 0.03; $0.metallic = 0.25; $0.specular = 1; $0.clearcoat = 1
        },
        MaterialSpec(key: "gem.ruby", program: nil).with {
            $0.baseColor = linear3(0x9C0A24); $0.roughness = 0.03; $0.metallic = 0.25; $0.specular = 1; $0.clearcoat = 1
        },
        MaterialSpec(key: "gem.emerald", program: nil).with {
            $0.baseColor = linear3(0x0A6A3A); $0.roughness = 0.04; $0.metallic = 0.2; $0.specular = 1; $0.clearcoat = 1
        },
        MaterialSpec(key: "gem.amethyst", program: nil).with {
            $0.baseColor = linear3(0x6A2A9C); $0.roughness = 0.03; $0.metallic = 0.25; $0.specular = 1; $0.clearcoat = 1
        },
        // Ice crystal: pale cyan, glassy, slight translucency.
        MaterialSpec(key: "gem.ice", program: nil).with {
            $0.baseColor = linear3(0xA8DAF2); $0.roughness = 0.02; $0.metallic = 0.6; $0.specular = 1; $0.clearcoat = 1
            $0.translucency = 0.3
        },
        // Akoya pearl: warm white nacre, soft satin lustre under a clearcoat.
        MaterialSpec(key: "pearl.nacre", program: nil).with {
            $0.baseColor = linear3(0xF1EBE2); $0.roughness = 0.22; $0.specular = 0.8; $0.clearcoat = 1; $0.translucency = 0.15
        },
    ]
}

private func linear3(_ hex: UInt32) -> V3 { let v = linear(hex); return V3(v.x, v.y, v.z) }
