import Foundation
import RealCore

public extension MaterialLibrary {
    /// Sunglasses: tinted lens panes and acetate frame plastics. Lens panes are alpha-blended with a high
    /// specular and a clearcoat so the cornea-bright specular of a real tinted lens lands, while the tint
    /// stays a thin dark film rather than a solid grey plate. Acetate is a glossy semi-translucent polymer:
    /// low roughness, clearcoat, and a faint coloured rim glow at grazing angles (the saw-cut edge look).
    static let eyewear: [MaterialSpec] = [
        // G-15 charcoal-green: the classic neutral sunglass tint. Dark, slightly desaturated green.
        MaterialSpec(key: "glass.sunglasses-charcoal", program: nil).with {
            $0.baseColor = V3(0.028, 0.040, 0.033); $0.roughness = 0.015; $0.specular = 1; $0.clearcoat = 1
            $0.mode = .transparent; $0.opacity = 0.80; $0.twoSided = true
            $0.hasAOMap = false
        },
        // Upper gradient band, layered over the pane: deeper and denser toward the brow.
        MaterialSpec(key: "glass.sunglasses-band", program: nil).with {
            $0.baseColor = V3(0.014, 0.021, 0.017); $0.roughness = 0.012; $0.specular = 1; $0.clearcoat = 1
            $0.mode = .transparent; $0.opacity = 0.92; $0.twoSided = true
            $0.hasAOMap = false
        },
        // Warm brown (amber) tint: coffee and cognac lenses.
        MaterialSpec(key: "glass.sunglasses-brown", program: nil).with {
            $0.baseColor = V3(0.058, 0.032, 0.014); $0.roughness = 0.015; $0.specular = 1; $0.clearcoat = 1
            $0.mode = .transparent; $0.opacity = 0.78; $0.twoSided = true
            $0.hasAOMap = false
        },
        // Deep blue-grey tint.
        MaterialSpec(key: "glass.sunglasses-blue", program: nil).with {
            $0.baseColor = V3(0.020, 0.033, 0.062); $0.roughness = 0.015; $0.specular = 1; $0.clearcoat = 1
            $0.mode = .transparent; $0.opacity = 0.80; $0.twoSided = true
            $0.hasAOMap = false
        },
        // Rose / blush tint.
        MaterialSpec(key: "glass.sunglasses-rose", program: nil).with {
            $0.baseColor = V3(0.070, 0.032, 0.040); $0.roughness = 0.015; $0.specular = 1; $0.clearcoat = 1
            $0.mode = .transparent; $0.opacity = 0.78; $0.twoSided = true
            $0.hasAOMap = false
        },
        // Flash mirror, gold: partially metallic so the coating mirror-blocks reflections instead of
        // reading as clear glass. Still transparent enough that eyes read through the pane.
        MaterialSpec(key: "glass.sunglasses-mirror-gold", program: nil).with {
            $0.baseColor = V3(0.42, 0.29, 0.10); $0.roughness = 0.02; $0.metallic = 0.92; $0.specular = 1
            $0.clearcoat = 1; $0.mode = .transparent; $0.opacity = 0.88; $0.twoSided = true
            $0.hasAOMap = false
        },
        // Flash mirror, silver: cold chrome coating.
        MaterialSpec(key: "glass.sunglasses-mirror-silver", program: nil).with {
            $0.baseColor = V3(0.36, 0.38, 0.40); $0.roughness = 0.02; $0.metallic = 0.92; $0.specular = 1
            $0.clearcoat = 1; $0.mode = .transparent; $0.opacity = 0.90; $0.twoSided = true
            $0.hasAOMap = false
        },
        // Plain clear optical pane for rimless and reading frames.
        MaterialSpec(key: "glass.sunglasses-clear", program: nil).with {
            $0.baseColor = V3(0.86, 0.90, 0.90); $0.roughness = 0.01; $0.specular = 0.7
            $0.mode = .transparent; $0.opacity = 0.10; $0.twoSided = true
            $0.hasAOMap = false
        },
        // Gradient band, brown.
        MaterialSpec(key: "glass.sunglasses-band-brown", program: nil).with {
            $0.baseColor = V3(0.030, 0.015, 0.006); $0.roughness = 0.012; $0.specular = 1; $0.clearcoat = 1
            $0.mode = .transparent; $0.opacity = 0.92; $0.twoSided = true
            $0.hasAOMap = false
        },
        // Acetate, polished black: deep gloss with a clearcoat.
        MaterialSpec(key: "plastic.acetate-black", program: .plastic).with {
            $0.colorA = linear(0x14161A); $0.colorB = linear(0x0A0B0D); $0.colorC = linear(0x2C3038)
            $0.knobs = V4(0.10, 0.55, 0.85, 0.06); $0.seed = 9101; $0.tileSize = 0.03; $0.normalStrength = 0.35
            $0.roughness = 0.08; $0.clearcoat = 1; $0.specular = 0.6
        },
        // Acetate, tortoise: amber base with dark mottle.
        MaterialSpec(key: "plastic.acetate-tortoise", program: .plastic).with {
            $0.colorA = linear(0x8A5423); $0.colorB = linear(0x2A1608); $0.colorC = linear(0xC08A46)
            $0.knobs = V4(0.42, 0.72, 0.55, 0.30); $0.seed = 9102; $0.tileSize = 0.026; $0.normalStrength = 0.4
            $0.roughness = 0.10; $0.clearcoat = 1; $0.specular = 0.6
        },
        // Acetate, honey / blond.
        MaterialSpec(key: "plastic.acetate-honey", program: .plastic).with {
            $0.colorA = linear(0xC79A5A); $0.colorB = linear(0x8C6431); $0.colorC = linear(0xE6C795)
            $0.knobs = V4(0.30, 0.60, 0.70, 0.18); $0.seed = 9103; $0.tileSize = 0.028; $0.normalStrength = 0.32
            $0.roughness = 0.09; $0.clearcoat = 1; $0.specular = 0.6
        },
        // Acetate, crystal clear with a faint blue edge.
        MaterialSpec(key: "plastic.acetate-crystal", program: .plastic).with {
            $0.colorA = linear(0xDCE6EC); $0.colorB = linear(0xB8C6D2); $0.colorC = linear(0xEEF4F8)
            $0.knobs = V4(0.16, 0.40, 0.80, 0.05); $0.seed = 9104; $0.tileSize = 0.03; $0.normalStrength = 0.25
            $0.roughness = 0.06; $0.clearcoat = 1; $0.specular = 0.6; $0.mode = .transparent; $0.opacity = 0.72
        },
        // Acetate, oxblood / burgundy.
        MaterialSpec(key: "plastic.acetate-oxblood", program: .plastic).with {
            $0.colorA = linear(0x54121B); $0.colorB = linear(0x2A070C); $0.colorC = linear(0x8A2434)
            $0.knobs = V4(0.14, 0.60, 0.55, 0.10); $0.seed = 9105; $0.tileSize = 0.03; $0.normalStrength = 0.34
            $0.roughness = 0.09; $0.clearcoat = 1; $0.specular = 0.6
        },
        // Gradient band, three density steps. Stacked from the brow down they read as one smooth fade
        // without needing a gradient shader on the pane.
        MaterialSpec(key: "glass.sunglasses-band-soft", program: nil).with {
            $0.baseColor = V3(0.020, 0.029, 0.024); $0.roughness = 0.012; $0.specular = 1; $0.clearcoat = 1
            $0.mode = .transparent; $0.opacity = 0.34; $0.twoSided = true
            $0.hasAOMap = false
        },
        MaterialSpec(key: "glass.sunglasses-band-mid", program: nil).with {
            $0.baseColor = V3(0.017, 0.025, 0.020); $0.roughness = 0.012; $0.specular = 1; $0.clearcoat = 1
            $0.mode = .transparent; $0.opacity = 0.62; $0.twoSided = true
            $0.hasAOMap = false
        },
        MaterialSpec(key: "glass.sunglasses-band-brown-soft", program: nil).with {
            $0.baseColor = V3(0.044, 0.023, 0.010); $0.roughness = 0.012; $0.specular = 1; $0.clearcoat = 1
            $0.mode = .transparent; $0.opacity = 0.34; $0.twoSided = true
            $0.hasAOMap = false
        },
        MaterialSpec(key: "glass.sunglasses-band-brown-mid", program: nil).with {
            $0.baseColor = V3(0.036, 0.019, 0.008); $0.roughness = 0.012; $0.specular = 1; $0.clearcoat = 1
            $0.mode = .transparent; $0.opacity = 0.62; $0.twoSided = true
            $0.hasAOMap = false
        },
        // Nose pad silicone: soft clear rubber, matte against the glossy frame.
        MaterialSpec(key: "rubber.silicone-clear", program: nil).with {
            $0.baseColor = V3(0.42, 0.45, 0.45); $0.roughness = 0.68; $0.specular = 0.3
        },
        // Etched engraving fill: dark pigment sitting in the cut, matte.
        MaterialSpec(key: "ink.engraving", program: nil).with {
            $0.baseColor = V3(0.02, 0.02, 0.025); $0.roughness = 0.75; $0.specular = 0.2
        },
    ] + gradientLadders

    /// Gradient lens ladders. A real gradient lens fades smoothly from dense at the brow to clear at the
    /// chin; the pane is built from thin horizontal strips, so the fade needs a material per step. Twelve
    /// steps are enough that no boundary reads as a line at 1 m.
    static let gradientSteps = 12

    /// Ladder keys for one tint family: `prefix` + step index, step 0 clearest.
    static func ladder(_ prefix: String) -> [MaterialKey] {
        (0..<gradientSteps).map { "\(prefix)-\($0)" }
    }

    private static let gradientLadders: [MaterialSpec] = {
        /// Build `steps` transparent strips whose alpha rises toward the brow. `base` is the tint.
        func family(_ prefix: String, base: V3, topAlpha: Float) -> [MaterialSpec] {
            (0..<gradientSteps).map { i in
                let t = Float(i) / Float(max(1, gradientSteps - 1))     // 0 clear .. 1 dense
                let a = 0.06 + (topAlpha - 0.06) * pow(t, 1.25)
                return MaterialSpec(key: "\(prefix)-\(i)", program: nil).with {
                    $0.baseColor = base; $0.roughness = 0.013; $0.specular = 1; $0.clearcoat = 1
                    $0.mode = .transparent; $0.opacity = a; $0.twoSided = true; $0.hasAOMap = false
                }
            }
        }
        return family("glass.sg-g15", base: V3(0.012, 0.018, 0.014), topAlpha: 0.74)
            + family("glass.sg-brown", base: V3(0.030, 0.015, 0.006), topAlpha: 0.72)
            + family("glass.sg-blue", base: V3(0.010, 0.017, 0.034), topAlpha: 0.72)
            + family("glass.sg-rose", base: V3(0.044, 0.016, 0.022), topAlpha: 0.70)
    }()
}
