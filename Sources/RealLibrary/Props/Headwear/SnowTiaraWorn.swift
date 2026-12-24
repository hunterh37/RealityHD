import simd
import Foundation

/// Snow princess tiara in worn pose: a platinum-white silver arc set with faceted ice crystal spires that rise to a
/// six-armed snowflake at the front, aquamarine brilliants in the flake and along the rail, and diamond frost.
/// Origin at the base rail centre of the head ellipse, front +Z, +Y up.
/// Recolor layers: metal, ice crystals, aquamarines, diamonds.
public struct SnowTiaraWorn: RealAsset {
    public static let id = "snow-tiara-worn"
    public static let summary = "Snow princess tiara: silver arc, faceted ice crystal spires, six-armed snowflake, aquamarines and diamonds."
    public static let tags = ["prop", "headwear", "worn", "jewelry", "tiara", "crown", "ice", "winter", "party"]
    public static let budget = 90_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 18, elevation: 12, distance: 0.38, ground: false, studio: true)

    public var metal: MaterialKey = "metal.silver"
    public var ice: MaterialKey = "gem.ice"
    public var aqua: MaterialKey = "gem.sapphire:7FC8EC"
    public var diamond: MaterialKey = "gem.diamond"
    public init() {}

    static let ax: Float = 0.084, az: Float = 0.098
    static let span: Float = 1.85

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        var m = Model(name: Self.id)
        let ax = Self.ax, az = Self.az, span = Self.span
        let map: (Float, Float) -> V3 = { t, y in Jewel.arc(t, y: y, ax: ax, az: az) }
        let ts = (0...120).map { -span + 2 * span * Float($0) / 120 }

        // Twin rails joined by a lattice of small diamonds.
        let band = Shape2D.roundedRect(0.0022, 0.0034, radius: 0.0008, segments: 3)
        m.add(Prim.sweep(band, along: ts.map { map($0, 0.0014) }, up: V3(0, 1, 0), material: metal))
        m.add(Jewel.wire(ts.map { map($0, 0.0078) }, radius: 0.0008, material: metal))
        let lattice = 27
        for i in 0..<lattice {
            let t = -span * 0.96 + 2 * span * 0.96 * Float(i) / Float(lattice - 1)
            let n = Jewel.outward(t, ax: ax, az: az)
            let gem = i % 3 == 1 ? aqua : diamond
            m.add(Jewel.brilliant(0.0016, material: gem), Xform(translation: map(t, 0.0047) + n * 0.0011, rotation: Jewel.facing(n)))
            if i < lattice - 1 {
                let t2 = -span * 0.96 + 2 * span * 0.96 * Float(i + 1) / Float(lattice - 1)
                m.add(Jewel.wire([map(t, 0.0018), map((t + t2) / 2, 0.0074)], radius: 0.00045, material: metal))
                m.add(Jewel.wire([map((t + t2) / 2, 0.0018), map(t, 0.0074)], radius: 0.00045, material: metal))
            }
        }
        // Comb tines.
        for s: Float in [-1, 1] {
            let t = s * span
            let p = map(t, 0.0014), n = Jewel.outward(t, ax: ax, az: az)
            m.add(Jewel.wire([p, p - n * 0.004 + V3(0, -0.006, 0), p - n * 0.006 + V3(0, -0.015, 0)], radius: 0.001, material: metal, taper: true))
        }

        // Ice spires: tallest near the centre, fanned slightly outward, in silver collets.
        let spires = 17
        for i in 0..<spires {
            let u = Float(i) / Float(spires - 1) * 2 - 1
            let t = u * span * 0.9
            if abs(u) < 0.08 { continue }
            let falloff = pow(cos(u * .pi / 2), 1.6)
            let long = i % 2 == 0
            let len = (long ? 0.015 : 0.009) + (long ? 0.036 : 0.02) * falloff
            let n = Jewel.outward(t, ax: ax, az: az)
            let lean = (V3(0, 1, 0) + n * 0.12 + V3(sin(t), 0, 0) * 0.12 * u).normalized
            let base = map(t, 0.0074)
            m.add(Jewel.crystal(length: len, radius: long ? 0.0019 : 0.0014, twist: rng.float() * 1.0, material: ice),
                  Xform(translation: base, rotation: Jewel.facing(lean)))
            m.add(Prim.lathe([V2(0.0001, -0.0012), V2(0.0021, -0.0012), V2(0.0024, 0.0006), V2(0.0019, 0.0016), V2(0.0001, 0.0016)],
                             segments: 32, seamTile: 0.01, material: metal), Xform(translation: base, rotation: Jewel.facing(lean)))
            if long {
                // Frost: a tiny diamond high on each long spire.
                let p = base + lean * len * 0.55 + n * 0.0019
                m.add(Jewel.brilliant(0.0011, material: diamond), Xform(translation: p, rotation: Jewel.facing(n)))
            }
        }

        // Snowflake at the front: six arms of crystal with branching side crystals, aquamarine centre in a diamond ring.
        let n0 = V3(0, 0.1, 1).normalized
        let face = simd_quatf(from: V3(0, 0, 1), to: n0)
        let c = map(0, 0.04) + n0 * 0.002
        let armLen: Float = 0.019
        for k in 0..<6 {
            let a = Float(k) / 6 * 2 * .pi + .pi / 2
            let dir = face.act(V3(cos(a), sin(a), 0))
            let q = Jewel.facing(dir)
            m.add(Jewel.crystal(length: armLen, radius: 0.0016, twist: .pi / 6, material: ice), Xform(translation: c + dir * 0.004, rotation: q))
            for (f, l) in [(Float(0.45), Float(0.0065)), (0.7, 0.0045)] {
                for s: Float in [-1, 1] {
                    let b = face.act(V3(cos(a + s * 1.0), sin(a + s * 1.0), 0))
                    m.add(Jewel.crystal(length: l, radius: 0.0009, material: ice), Xform(translation: c + dir * (0.004 + armLen * f), rotation: Jewel.facing(b)))
                }
            }
            m.add(Jewel.wire([c + dir * 0.004, c + dir * (0.004 + armLen * 0.8)].map { $0 - n0 * 0.0012 }, radius: 0.0006, material: metal))
            m.add(Jewel.brilliant(0.0012, material: diamond), Xform(translation: c + dir * (0.004 + armLen * 0.92) + n0 * 0.0008, rotation: Jewel.facing(n0)))
        }
        Jewel.set(&m, gem: Jewel.brilliant(0.0042, material: aqua), r: 0.0042, at: c + n0 * 0.0012, facing: n0, metal: metal)
        for k in 0..<12 {
            let a = Float(k) / 12 * 2 * .pi
            let p = c + face.act(V3(cos(a), sin(a), 0) * 0.0062) + n0 * 0.0006
            m.add(Jewel.brilliant(0.0011, material: diamond), Xform(translation: p, rotation: Jewel.facing(n0)))
        }
        // Struts from the rail up into the flake.
        for s: Float in [-1, 1] {
            let path = Jewel.spline([map(s * 0.12, 0.0078), map(s * 0.07, 0.016), c + face.act(V3(s * 0.006, -0.012, 0)) - n0 * 0.0014], per: 6)
            m.add(Jewel.wire(path, radius: 0.0008, material: metal))
        }
        return LODModel(m)
    }
}
