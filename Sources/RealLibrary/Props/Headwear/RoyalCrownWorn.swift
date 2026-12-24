import simd
import Foundation

/// Queen's crown in worn pose: 18k gold circlet with beaded pearl rims, eight bezel-set cabochons alternating ruby
/// and emerald, four crosses pattée and four fleurs-de-lis, two pearled arches dipping to a gold monde and cross,
/// and a crimson velvet cap. Origin at the circlet base centre, front +Z, +Y up.
/// Recolor layers: gold, ruby, emerald, pearls, velvet, diamonds.
public struct RoyalCrownWorn: RealAsset {
    public static let id = "royal-crown-worn"
    public static let summary = "Queen's crown: gold circlet, ruby and emerald cabochons, crosses and fleurs-de-lis, pearled arches, velvet cap."
    public static let tags = ["prop", "headwear", "worn", "jewelry", "crown", "royal", "metal", "fabric", "party"]
    public static let budget = 170_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 24, elevation: 16, distance: 1.0, ground: false, studio: true)

    public var gold: MaterialKey = "metal.gold-jewelry"
    public var ruby: MaterialKey = "gem.ruby"
    public var emerald: MaterialKey = "gem.emerald"
    public var pearl: MaterialKey = "pearl.nacre"
    public var velvet: MaterialKey = "fabric.velvet:8E1020"
    public var diamond: MaterialKey = "gem.diamond"
    public init() {}

    static let ax: Float = 0.086, az: Float = 0.1
    static let bandH: Float = 0.026

    public func build(seed: UInt64) -> LODModel {
        var m = Model(name: Self.id)
        let ax = Self.ax, az = Self.az, h = Self.bandH
        let map: (Float, Float) -> V3 = { t, y in Jewel.arc(t, y: y, ax: ax, az: az) }
        let ring = (0..<160).map { Float($0) / 160 * 2 * .pi }

        // Circlet: a flared band with a rolled top and bottom lip.
        let section: [V2] = [V2(-0.0012, 0), V2(0.0016, 0), V2(0.0026, 0.002), V2(0.0018, h * 0.5), V2(0.0026, h - 0.002),
                             V2(0.0016, h), V2(-0.0012, h)]
        var rings: [[V3]] = []
        for p in section {
            rings.append(ring.map { t in map(t, p.y) + Jewel.outward(t, ax: ax, az: az) * p.x })
        }
        var bandSurf = Surface(material: gold)
        let cols = ring.count
        for (ri, r) in rings.enumerated() {
            for (ci, p) in r.enumerated() { _ = bandSurf.add(p, V3(0, 1, 0), V2(Float(ci) / Float(cols) * 0.58, Float(ri) * 0.005)) }
        }
        for ri in 0..<(rings.count - 1) {
            for ci in 0..<cols {
                let a = UInt32(ri * cols + ci), b = UInt32(ri * cols + (ci + 1) % cols)
                let c = UInt32((ri + 1) * cols + (ci + 1) % cols), d = UInt32((ri + 1) * cols + ci)
                bandSurf.quad(a, b, c, d)
            }
        }
        bandSurf.recomputeNormals()
        bandSurf.computeTangents()
        m.add(bandSurf)
        // Rolled rims and beaded pearl rows.
        for y in [Float(0.0012), h - 0.0012] {
            m.add(Jewel.wire(ring.map { map($0, y) + Jewel.outward($0, ax: ax, az: az) * 0.0026 } + [map(0, y) + Jewel.outward(0, ax: ax, az: az) * 0.0026],
                             radius: 0.0012, material: gold))
        }
        let beads = 64
        for i in 0..<beads {
            let t = Float(i) / Float(beads) * 2 * .pi
            let n = Jewel.outward(t, ax: ax, az: az)
            m.add(Jewel.pearl(0.0017, material: pearl), Xform(translation: map(t, h + 0.0012) + n * 0.0024))
        }

        // Cabochons alternate ruby and emerald, each in a beaded gold bezel; diamond clusters between them.
        for i in 0..<8 {
            let t = (Float(i) + 0.5) / 8 * 2 * .pi
            let n = Jewel.outward(t, ax: ax, az: az)
            let p = map(t, h * 0.5) + n * 0.0026
            let q = Jewel.facing(n)
            let gem = i % 2 == 0 ? ruby : emerald
            m.add(Prim.superellipsoid(V3(0.0105, 0.0058, 0.0135), exponent: 2, subdivisions: 12, material: gem),
                  Xform(translation: p + n * 0.0006, rotation: q * simd_quatf(angle: .pi / 2, axis: V3(0, 1, 0))))
            m.add(Prim.torus(major: 0.0062, minor: 0.00075, segments: 48, sides: 12, material: gold),
                  Xform(translation: p, rotation: q))
            for k in 0..<14 {
                let a = Float(k) / 14 * 2 * .pi
                let lp = V3(cos(a) * 0.0074, 0, sin(a) * 0.0074)
                m.add(Jewel.pearl(0.0007, material: gold), Xform(translation: p + q.act(lp)))
            }
            // Diamond trio between cabochons.
            let tm = t + .pi / 8
            let nm = Jewel.outward(tm, ax: ax, az: az)
            for (dy, r) in [(Float(-0.006), Float(0.0018)), (0, 0.0024), (0.006, 0.0018)] {
                Jewel.set(&m, gem: Jewel.brilliant(r, material: diamond), r: r, at: map(tm, h * 0.5 + dy) + nm * 0.0028, facing: nm, metal: gold)
            }
        }

        // Points above the band: crosses pattée at the front, back and sides, fleurs-de-lis between.
        let cross = Self.crossPattee(0.024)
        let fleur = Self.fleur(0.026)
        for i in 0..<8 {
            let t = Float(i) / 8 * 2 * .pi
            let n = Jewel.outward(t, ax: ax, az: az)
            let base = map(t, h - 0.001)
            let face = simd_quatf(from: V3(0, 0, 1), to: n)
            let shape = i % 2 == 0 ? cross : fleur
            m.add(Prim.extrude(shape, depth: 0.0024, bevel: 0.0007, bevelSegments: 3, material: gold), Xform(translation: base, rotation: face))
            if i % 2 == 0 {
                let r: Float = 0.0034
                Jewel.set(&m, gem: Jewel.brilliant(r, material: i == 0 ? ruby : emerald), r: r, at: base + V3(0, 0.0135, 0) + n * 0.0015, facing: n, metal: gold)
            } else {
                m.add(Jewel.pearl(0.0024, material: pearl), Xform(translation: base + V3(0, 0.0275, 0) + n * 0.0006))
                Jewel.set(&m, gem: Jewel.brilliant(0.0022, material: diamond), r: 0.0022, at: base + V3(0, 0.009, 0) + n * 0.0015, facing: n, metal: gold)
            }
        }

        // Arches: from the top of each cross, rise, then dip to the centre under the monde.
        let topY: Float = 0.098
        for i in 0..<4 {
            let t = Float(i) / 4 * 2 * .pi
            let start = map(t, h + 0.022) - Jewel.outward(t, ax: ax, az: az) * 0.001
            let dir = V3(start.x, 0, start.z)
            let ctrl = [start, dir * 0.92 + V3(0, h + 0.05, 0), dir * 0.6 + V3(0, topY + 0.006, 0), dir * 0.25 + V3(0, topY - 0.004, 0),
                        V3(0, topY - 0.006, 0)]
            let path = Jewel.spline(ctrl, per: 14)
            m.add(Jewel.wire(path, radius: 0.0032, material: gold))
            // Pearl row along each arch.
            for k in stride(from: 3, to: path.count - 4, by: 3) {
                let tan = (path[k + 1] - path[k - 1]).normalized
                let side = simd_cross(tan, V3(0, 1, 0)).normalized
                let up = simd_cross(side, tan).normalized
                m.add(Jewel.pearl(0.0021, material: pearl), Xform(translation: path[k] + up * 0.0042))
            }
        }

        // Velvet cap inside the arches.
        var capProfile: [V2] = []
        let capY0 = h * 0.4, capH = topY - 0.016 - h * 0.4
        for k in 0...28 {
            let s = Float(k) / 28
            let r = 0.95 * cos(s * .pi / 2)
            capProfile.append(V2(max(0.0002, r), capY0 + capH * sin(s * .pi / 2)))
        }
        var cap = Prim.lathe(capProfile.map { V2($0.x * az, $0.y) }, segments: 96, seamTile: 0.04, material: velvet)
        for i in cap.positions.indices {
            let p = cap.positions[i]
            let k = 1 + 0.04 * sin(atan2(p.z, p.x) * 8) * pow(min(1, (p.y - h * 0.4) / 0.04), 2)
            cap.positions[i] = V3(p.x * ax / az * k, p.y, p.z * k)
        }
        cap.recomputeNormals()
        cap.computeTangents()
        m.add(cap)
        // Cap trim where it meets the circlet: an ermine-white velvet roll.
        m.add(Prim.torus(major: az * 0.97, minor: 0.0045, segments: 96, sides: 24, material: "fabric.velvet:F2EEE6"),
              Xform(translation: V3(0, h * 0.42, 0), scale: V3(ax / az, 1, 1)))

        // Monde and cross on top.
        let monde = V3(0, topY + 0.004, 0)
        m.add(Prim.lathe([V2(0.0001, -0.003), V2(0.007, -0.0025), V2(0.0095, -0.001), V2(0.007, 0.0005), V2(0.0001, 0.0008)],
                         segments: 48, seamTile: 0.02, material: gold), Xform(translation: monde - V3(0, 0.004, 0)))
        m.add(Prim.superellipsoid(V3(0.016, 0.016, 0.016), exponent: 2, subdivisions: 16, material: gold), Xform(translation: monde + V3(0, 0.006, 0)))
        m.add(Prim.torus(major: 0.0081, minor: 0.0009, segments: 64, sides: 12, material: gold), Xform(translation: monde + V3(0, 0.006, 0)))
        m.add(Prim.torus(major: 0.0081, minor: 0.0009, segments: 64, sides: 12, material: gold),
              Xform(translation: monde + V3(0, 0.006, 0), rotation: simd_quatf(angle: .pi / 2, axis: V3(1, 0, 0))))
        m.add(Prim.extrude(Self.crossPattee(0.02), depth: 0.0028, bevel: 0.0008, bevelSegments: 3, material: gold),
              Xform(translation: monde + V3(0, 0.013, -0.0014)))
        Jewel.set(&m, gem: Jewel.brilliant(0.0026, material: diamond), r: 0.0026, at: monde + V3(0, 0.0228, 0.0016), facing: V3(0, 0, 1), metal: gold)
        return LODModel(m)
    }

    /// Cross pattée outline, base at y 0, height `s`: four flared arms, rounded corners.
    static func crossPattee(_ s: Float) -> [V2] {
        let c = V2(0, s * 0.55), a = s * 0.45, w = s * 0.11, f = s * 0.24
        let raw: [V2] = [
            V2(-w * 0.8, 0), V2(w * 0.8, 0), V2(w, c.y - a + f * 0.9),
            V2(c.x + a, c.y - f * 0.5), V2(c.x + a, c.y + f * 0.5), V2(w, c.y + w),
            V2(f * 0.5, c.y + a), V2(-f * 0.5, c.y + a), V2(-w, c.y + w),
            V2(c.x - a, c.y + f * 0.5), V2(c.x - a, c.y - f * 0.5), V2(-w, c.y - a + f * 0.9),
        ]
        return Shape2D.rounded(raw, radius: s * 0.025, segments: 3)
    }

    /// Fleur-de-lis outline as a polar curve around (0, 0.45 s): spear petal up, two side petals, a foot to y 0.
    /// Polar sampling keeps the outline simple (no self-intersection) for extrusion.
    static func fleur(_ s: Float) -> [V2] {
        let c = V2(0, s * 0.45)
        func lobe(_ phi: Float, _ at: Float, _ amp: Float, _ sharp: Float) -> Float {
            var d = phi - at
            d = atan2(sin(d), cos(d))
            return amp * pow(max(0, cos(min(abs(d) * 1.6, .pi / 2))), sharp)
        }
        return (0..<96).map { k in
            let phi = Float(k) / 96 * 2 * .pi
            let r = s * (0.12 + lobe(phi, .pi / 2, 0.43, 10) + lobe(phi, .pi / 2 - 1.15, 0.27, 7) + lobe(phi, .pi / 2 + 1.15, 0.27, 7)
                         + lobe(phi, -.pi / 2, 0.33, 3) + lobe(phi, -.pi / 2 - 0.9, 0.06, 6) + lobe(phi, -.pi / 2 + 0.9, 0.06, 6))
            return c + V2(cos(phi), sin(phi)) * r
        }
    }
}
