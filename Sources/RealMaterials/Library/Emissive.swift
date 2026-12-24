import RealCore

public extension MaterialLibrary {
    /// Untextured emissive materials (lamps, glowing glass).
    static let emissive: [MaterialSpec] = [
        MaterialSpec(key: "glass.lamp", program: nil).with {
            $0.baseColor = V3(1, 0.85, 0.6); $0.roughness = 0.25; $0.mode = .emissive
            $0.emissive = V3(1, 0.78, 0.5); $0.emissiveIntensity = 2.5
        },
        MaterialSpec(key: "emissive.warm", program: nil).with {
            $0.baseColor = V3(1, 0.7, 0.4); $0.mode = .emissive; $0.emissive = V3(1, 0.62, 0.32); $0.emissiveIntensity = 4
        },
        // Deep orange ember glow: softer shell in front of the bright core, gives carved holes a falloff.
        MaterialSpec(key: "emissive.pumpkin-ember", program: nil).with {
            $0.baseColor = V3(0.9, 0.35, 0.08); $0.mode = .emissive; $0.emissive = V3(0.95, 0.38, 0.06); $0.emissiveIntensity = 1.3
        },
        // Smart-glasses waveguide lens: near-clear pane with a faint cool-violet cast and a hard coat.
        MaterialSpec(key: "glass.waveguide", program: nil).with {
            $0.baseColor = V3(0.42, 0.5, 0.62); $0.roughness = 0.012; $0.specular = 1; $0.clearcoat = 1; $0.mode = .transparent; $0.opacity = 0.2; $0.twoSided = true
        },
        // Waveguide display grating lit cyan-white.
        MaterialSpec(key: "emissive.hud-cyan", program: nil).with {
            $0.baseColor = V3(0.1, 0.6, 0.7); $0.mode = .emissive; $0.emissive = V3(0.3, 0.86, 1); $0.emissiveIntensity = 2.2
        },
        // realityhd:material.emissive
    ]
}
