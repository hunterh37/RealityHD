import simd
import Foundation

/// Italianate cornice bracket pair: scrolled ogee body, raised panel with a carved volute, acorn pendant,
/// shared soffit bearing board and back plate screwed to the frieze. Painted wood, wall plane z = 0.
public struct CarvedCorniceBracketPair: RealAsset {
    public static let id = "carved-cornice-bracket-pair"
    public static let summary = "Pair of carved Italianate cornice brackets, 0.5 m: scrolled profile, raised panel, volute, acorn pendant."
    public static let tags = ["prop", "architecture", "facade", "trim", "decor", "wood"]
    public static let budget = 9000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 30, elevation: -8, distance: 1.0)

    public var spacing: Float = 0.38
    public var thickness: Float = 0.1
    public var paint: MaterialKey = "wood.painted-exterior"
    public var paintWorn: MaterialKey = "wood.painted-shaker-worn"
    public init() {}

    /// Bracket outline (x out from the wall, y up): vertical at the wall, ogee up to the front drop.
    static func body(_ d: Float, _ h: Float, inset: Float = 0, steps: Int = 12) -> [V2] {
        let ft = h - 0.125
        var pts: [V2] = [V2(0.012 + inset, inset), V2(0.04 + inset * 1.5, inset)]
        pts += FL.ogee(from: V2(0.04 + inset * 1.5, inset), to: V2(d - 0.012 - inset * 1.5, ft), steps: steps)
        pts += [V2(d - 0.012 - inset, h - inset), V2(0.012 + inset, h - inset)]
        return Shape2D.deduped(pts)
    }

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        var m = Model(name: Self.id)
        let D: Float = 0.3, H: Float = 0.575, T = thickness
        // Back plate on the frieze board with four screws.
        FA.box(&m, V3(0.5, H - 0.1, 0.012), V3(0, H / 2, 0.006), "wood.weathered", r: 0.002)
        // Soffit bearing board across the tops.
        FA.box(&m, V3(0.5, 0.025, D), V3(0, H + 0.0125, D / 2), paint, r: 0.003)
        for s: Float in [-1, 1] {
            let xc = s * spacing / 2
            let o = Self.body(D, H)
            FA.side(&m, o, thick: T, at: V3(xc, 0, 0.012 - 0.012), paint, bevel: 0.003)
            // Raised panel set into the face, slightly thicker than the body.
            FA.side(&m, Self.body(D, H, inset: 0.034, steps: 10), thick: T + 0.012, at: V3(xc, 0, 0), paintWorn, bevel: 0.002)
            // Carved volute on the front drop: spiral bead on each face.
            for f: Float in [-1, 1] {
                var pts: [V3] = []
                for k in 0...20 {
                    let t = Float(k) / 20, a = t * 2.3 * .pi, r = 0.052 * (1 - t * 0.78)
                    pts.append(V3(xc + f * (T / 2 + 0.008), 0.43 + r * sinf(a), 0.205 + r * cosf(a)))
                }
                FA.path(&m, pts, r: 0.0055, paint, sides: 6)
            }
            // Acorn pendant under the front tip, turned, with a cap.
            m.add(Prim.lathe([V2(0, 0), V2(0.006, 0.002), V2(0.015, 0.014), V2(0.019, 0.03), V2(0.016, 0.046), V2(0.019, 0.052), V2(0.011, 0.058), V2(0.004, 0.058), V2(0, 0.058)],
                             segments: 14, seamTile: 0.05, material: paint),
                  Xform(translation: V3(xc, 0.40, D - 0.02)))
            // Screws through the back plate into the bracket.
            for y in [0.12, 0.34] as [Float] {
                m.add(Prim.cylinder(radius: 0.006, height: 0.003, bevel: 0.001, segments: 8, bevelSegments: 1, material: "metal.screw-zinc"),
                      Xform(translation: V3(xc + rng.float(-0.003...0.003), y, 0.012), rotation: FA.q(90, FA.X)))
            }
        }
        // Paint loss: bare wood showing at the arrises of the soffit board and the scroll tips.
        FA.box(&m, V3(0.5, 0.004, 0.02), V3(0, H + 0.001, D - 0.012), "wood.weathered", r: 0.001)
        for s: Float in [-1, 1] {
            let xc = s * spacing / 2
            for (y, z) in [(Float(0.452), Float(0.285)), (Float(0.3), Float(0.2)), (Float(0.56), Float(0.285))] {
                FA.box(&m, V3(T * 0.7, 0.012, 0.01), V3(xc, y, z), "wood.weathered", r: 0.002)
            }
        }
        groundAO(&m, height: 0.05, floor: 0.9)
        return LODModel(FC.place(m))
    }
}
