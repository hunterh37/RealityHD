import simd
import Foundation

/// Princess tiara in worn pose: sterling silver filigree arc over the front of the head, nine bays of mirrored
/// C-scrolls, pearl-tipped spires, a pavé row of brilliants along the base rail and a pear-cut sapphire in a
/// diamond halo at the peak. Origin at the base rail centre of the head ellipse, front +Z, +Y up.
/// Recolor layers: metal, diamonds, centre stone, pearls.
public struct PrincessTiaraWorn: RealAsset {
    public static let id = "princess-tiara-worn"
    public static let summary = "Princess tiara: silver filigree scrolls, pearl spires, pavé diamonds, pear sapphire in a diamond halo."
    public static let tags = ["prop", "headwear", "worn", "jewelry", "tiara", "crown", "metal", "party"]
    public static let budget = 90_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 18, elevation: 12, distance: 0.38, ground: false, studio: true)

    public var metal: MaterialKey = "metal.silver"
    public var stone: MaterialKey = "gem.diamond"
    public var centre: MaterialKey = "gem.sapphire"
    public var pearl: MaterialKey = "pearl.nacre"
    public init() {}

    static let ax: Float = 0.084, az: Float = 0.098
    /// Half-span of the arc from the front, radians.
    static let span: Float = 1.95

    /// Height of the top rail at arc angle t: tall at the centre, falling to the comb ends.
    static func envelope(_ t: Float) -> Float {
        let u = t / span
        return 0.011 + 0.043 * pow(cos(u * .pi / 2), 2.2)
    }

    public func build(seed: UInt64) -> LODModel {
        var m = Model(name: Self.id)
        let ax = Self.ax, az = Self.az, span = Self.span
        let map: (Float, Float) -> V3 = { t, y in Jewel.arc(t, y: y, ax: ax, az: az) }
        let steps = 120
        let ts = (0...steps).map { -span + 2 * span * Float($0) / Float(steps) }

        // Base rail: flat polished band with rounded edges, swept along the arc.
        let band = Shape2D.roundedRect(0.0026, 0.0042, radius: 0.0009, segments: 3)
        m.add(Prim.sweep(band, along: ts.map { map($0, 0.0016) }, up: V3(0, 1, 0), material: metal))
        // Top rail follows the envelope, scalloped between spires.
        let bays = 9
        let top = ts.map { t -> V3 in
            let k = (t + span) / (2 * span) * Float(bays)
            let scallop = 0.0035 * pow(sin(k * .pi), 2)
            return map(t, Self.envelope(t) - scallop)
        }
        m.add(Jewel.wire(top, radius: 0.00085, material: metal))
        // Comb ends: tapered tines that slip into the hair.
        for s: Float in [-1, 1] {
            let t = s * span
            let p = map(t, 0.0016), n = Jewel.outward(t, ax: ax, az: az)
            m.add(Jewel.wire([p, p - n * 0.004 + V3(0, -0.006, 0), p - n * 0.006 + V3(0, -0.016, 0)], radius: 0.0011, material: metal, taper: true))
        }

        // Bays: mirrored C-scrolls rising from the base to the top rail, pearl spire at each boundary.
        let du = 2 * span / Float(bays)
        for b in 0..<bays {
            let t0 = -span + du * Float(b), tc = t0 + du / 2
            let h = Self.envelope(tc)
            let w = du * az
            let r0 = min(0.26 * w, 0.3 * h)
            for side: Float in [-1, 1] {
                // Lower scroll: curls in toward the bay centre.
                let uc = tc + side * 0.22 * du
                let path = Jewel.scroll(u: 0, v: 0, r0: r0, turns: 1.15, side: side, start: -.pi / 2, samples: 36) { du2, v in
                    map(uc + du2 / az, 0.0026 + h * 0.42 + v)
                }
                m.add(Jewel.wire(path, radius: 0.00065, material: metal, taper: true))
                // Stem from the base rail into the scroll.
                let stem = Jewel.spline([map(tc, 0.002), map(tc + side * 0.08 * du, h * 0.22), path[0]], per: 6)
                m.add(Jewel.wire(stem, radius: 0.0007, material: metal))
                // Upper leaf: an S-curve from the scroll to the top rail.
                let leaf = Jewel.spline([path[0], map(tc + side * 0.42 * du, h * 0.7), map(tc + side * 0.18 * du, h * 0.92),
                                         map(tc, Self.envelope(tc) - 0.0035)], per: 6)
                m.add(Jewel.wire(leaf, radius: 0.0006, material: metal))
            }
            // Bay jewel: brilliant where the leaves meet.
            let jr: Float = 0.0019 + 0.0012 * pow(cos(tc / span * .pi / 2), 2)
            Jewel.set(&m, gem: Jewel.brilliant(jr, material: stone), r: jr, at: map(tc, h * 0.62), facing: Jewel.outward(tc, ax: ax, az: az), metal: metal)
        }
        for b in 0...bays {
            let t = -span + du * Float(b)
            let h = Self.envelope(t)
            let tipH = h + 0.004 + 0.008 * pow(cos(t / span * .pi / 2), 2)
            let spire = Jewel.spline([map(t, 0.002), map(t, h * 0.5), map(t, tipH)], per: 6)
            m.add(Jewel.wire(spire, radius: 0.0008, material: metal, taper: true))
            m.add(Jewel.pearl(0.0021 + 0.0012 * pow(cos(t / span * .pi / 2), 2), material: pearl), Xform(translation: map(t, tipH + 0.0022)))
        }

        // Pavé row along the base rail.
        let pave = 31
        for i in 0..<pave {
            let t = -span * 0.94 + 2 * span * 0.94 * Float(i) / Float(pave - 1)
            let n = Jewel.outward(t, ax: ax, az: az)
            m.add(Jewel.brilliant(0.0014, material: stone), Xform(translation: map(t, 0.0016) + n * 0.0013, rotation: Jewel.facing(n)))
        }

        // Peak: pear sapphire hung point-down in a halo of brilliants, above the centre bay.
        let n0 = V3(0, 0.12, 1).normalized
        let peak = map(0, Self.envelope(0) + 0.019)
        let pearR: Float = 0.0062
        let tilt = simd_quatf(angle: .pi / 2, axis: V3(1, 0, 0)) * simd_quatf(angle: .pi, axis: V3(0, 1, 0))
        let pearGem = Jewel.brilliant(pearR, pear: 0.55, material: centre)
        m.add(pearGem, Xform(translation: peak, rotation: simd_quatf(from: V3(0, 0, 1), to: n0) * tilt))
        var halo: [V3] = []
        for k in 0..<18 {
            let a = Float(k) / 18 * 2 * .pi
            let ry = pearR * (1.32 + 0.55 * max(0, -sin(a)))
            halo.append(peak + V3(cos(a) * pearR * 1.32, sin(a) * ry, -0.0006))
        }
        for p in halo { m.add(Jewel.brilliant(0.0013, material: stone), Xform(translation: p, rotation: Jewel.facing(n0))) }
        m.add(Jewel.wire(halo + [halo[0]], radius: 0.0006, material: metal))
        // Bezel ring behind the pear and two struts down to the top rail.
        m.add(Prim.torus(major: pearR * 0.95, minor: 0.0006, segments: 48, sides: 12, material: metal),
              Xform(translation: peak - n0 * 0.0012, rotation: simd_quatf(from: V3(0, 1, 0), to: n0)))
        for s: Float in [-1, 1] {
            let strut = Jewel.spline([map(s * 0.05, Self.envelope(0) - 0.001), peak + V3(s * pearR * 1.1, -pearR * 1.6, -0.0008)], per: 4)
            m.add(Jewel.wire(strut, radius: 0.0007, material: metal))
        }
        // Drop pearl swinging under the halo.
        m.add(Jewel.pearl(0.0028, material: pearl), Xform(translation: peak + V3(0, -pearR * 2.3, 0.0008)))
        return LODModel(m)
    }
}
