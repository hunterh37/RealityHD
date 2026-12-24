import simd
import Foundation

/// Energy drink can, 473 ml (16 oz) tall boy: 66 mm across, 157 mm tall. Aluminum body with domed base, chime, tapered neck,
/// curled rim, recessed lid with stay-tab and rivet. Printed wrap in black with neon green bands, white pinstripes and an
/// invented lightning-bolt logo. Centered on X/Z, y = 0 at the base chime. Logo faces +Z.
public struct EnergyDrinkCan: RealAsset {
    public static let id = "energy-drink-can"
    public static let summary = "Energy drink can, 473 ml: aluminum body, printed black and neon green wrap with bolt logo, curled rim, stay-tab lid."
    public static let tags = ["prop", "drink", "handheld", "metal"]
    public static let budget = 14_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 25, elevation: 16, distance: 0.7, studio: true)

    /// Bare aluminum (neck, lid, rim, base).
    public var aluminum: MaterialKey = "metal.aluminum"
    /// Label ink colors (sRGB hex), glossy lacquered print.
    public var baseInk: UInt32 = 0x0B0C0E
    public var accentInk: UInt32 = 0x6BFF1F
    public var stripeInk: UInt32 = 0xF2F4EE
    /// Body radius (m).
    public var radius: Float = 0.033
    public init() {}

    private func ink(_ hex: UInt32) -> MaterialKey { MaterialKey(String(format: "plastic.gloss:%06X", hex)) }

    /// Cylindrical patch (angles in rad around +Y from +Z, y range), optional shear so edges slant (bolt logo).
    private func patch(a0: Float, a1: Float, y0: Float, y1: Float, shear: Float = 0, r: Float, cols: Int, material: MaterialKey) -> Surface {
        var s = Surface(material: material)
        let rows = 2
        for j in 0...rows {
            let tj = Float(j) / Float(rows), y = y0 + (y1 - y0) * tj
            for i in 0...cols {
                let ti = Float(i) / Float(cols)
                let a = a0 + (a1 - a0) * ti + shear * (tj - 0.5)
                s.add(V3(sin(a) * r, y, cos(a) * r), V3(sin(a), 0, cos(a)), V2(a * r, y))
            }
        }
        let w = UInt32(cols + 1)
        for j in 0..<rows { for i in 0..<cols {
            let a = UInt32(j) * w + UInt32(i)
            s.quad(a, a + 1, a + 1 + w, a + w)
        } }
        return s
    }

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        _ = rng.float()
        let seg = [64, 36, 20], per = [2, 1, 1]
        var levels: [Model] = []
        for l in 0..<3 {
            var m = Model(name: Self.id)
            let r = radius
            let neckBase: Float = 0.131
            // Outer shell, top of lid center to base center (profile runs lid center outward, down the wall, under the chime, to the dome).
            // Lathe profile runs from the base center outward and up so normals point out.
            let pts: [V2] = [V2(0, 0.0098), V2(0.010, 0.0092), V2(0.017, 0.0072), V2(0.0212, 0.0032), V2(0.0232, 0.0006), V2(0.0258, 0.0004),
                             V2(0.0285, 0.0030), V2(r - 0.0022, 0.0090), V2(r - 0.0004, 0.0165), V2(r, 0.023),
                             V2(r, neckBase), V2(r - 0.0008, 0.1345), V2(r - 0.0035, 0.1420), V2(r - 0.0058, 0.1475), V2(r - 0.0066, 0.1505),
                             V2(r - 0.0068, 0.1525), V2(r - 0.0062, 0.1552), V2(r - 0.0052, 0.1570), V2(r - 0.0040, 0.1579), V2(r - 0.0028, 0.1574),
                             V2(r - 0.0024, 0.1560), V2(r - 0.0030, 0.1540), V2(r - 0.0036, 0.1522), V2(r - 0.0050, 0.1506), V2(r - 0.0068, 0.1500),
                             V2(r - 0.0088, 0.1506), V2(r - 0.0100, 0.1514), V2(r - 0.0112, 0.1510), V2(0, 0.1510)]
            m.add(Prim.lathe(Profile.smooth(pts, per: per[l]), segments: seg[l], seamTile: 0.1, material: aluminum))
            // Printed wrap: straight wall bands from y 0.026 to 0.129, slightly proud of the metal (0.15 mm).
            func band(_ y0: Float, _ y1: Float, _ mat: MaterialKey, _ layer: Float = 0) {
                let wr = r + 0.00015 + layer * 0.0002
                m.add(Prim.lathe([V2(wr, y0), V2(wr, y1)], segments: seg[l], seamTile: 0.1, material: mat))
            }
            band(0.026, 0.129, ink(baseInk), 0)
            band(0.026, 0.034, ink(accentInk), 1); band(0.0345, 0.0358, ink(stripeInk), 1)
            band(0.1225, 0.1285, ink(accentInk), 1); band(0.1205, 0.1218, ink(stripeInk), 1)
            band(0.0372, 0.0378, ink(stripeInk), 1); band(0.1180, 0.1186, ink(stripeInk), 1)
            // Bolt logo on the front (+Z): three sheared patches with a white outline plate behind.
            let rb = r + 0.0009
            let cols = l == 0 ? 10 : 5
            let k: Float = 1 / r
            func bolt(_ grow: Float, _ rr: Float, _ mat: MaterialKey) {
                let g = grow
                m.add(patch(a0: -0.16 - g * k, a1: 0.14 + g * k, y0: 0.0985 - g, y1: 0.1150 + g, shear: 0.22, r: rr, cols: cols, material: mat))
                m.add(patch(a0: -0.24 - g * k, a1: 0.20 + g * k, y0: 0.0855 - g * 0.5, y1: 0.0990 + g * 0.5, shear: 0, r: rr, cols: cols, material: mat))
                m.add(patch(a0: -0.14 - g * k, a1: 0.16 + g * k, y0: 0.0690 - g, y1: 0.0860 + g * 0.5, shear: -0.22, r: rr, cols: cols, material: mat))
            }
            if l < 2 {
                bolt(0.0016, r + 0.0005, ink(stripeInk))
                bolt(0, r + 0.0007, ink(accentInk))
                // Wordmark bars below and above the bolt.
                m.add(patch(a0: -0.30, a1: 0.30, y0: 0.0505, y1: 0.0575, r: rb, cols: 8, material: ink(stripeInk)))
                m.add(patch(a0: -0.28, a1: 0.28, y0: 0.0400 + 0.0045, y1: 0.0480, r: rb, cols: 8, material: ink(accentInk)))
                m.add(patch(a0: -0.30, a1: 0.30, y0: 0.1200 - 0.0095, y1: 0.1200 - 0.0065, r: rb, cols: 8, material: ink(stripeInk)))
            }
            // Stay tab on the lid: lever plate, finger ring, rivet, opening score.
            let lid: Float = 0.1510
            let flat = simd_quatf(degrees: 90, axis: V3(1, 0, 0))
            m.add(Prim.extrude(Shape2D.superellipse(0.0150, 0.0105, exponent: 3, segments: 28), depth: 0.0007, bevel: 0.00025, bevelSegments: 1, material: aluminum),
                  Xform(translation: V3(-0.0045, lid + 0.0020, 0.0005), rotation: flat))
            let ringPath: [V3] = (0..<(l == 0 ? 40 : 20)).map { i -> V3 in
                let a = Float(i) / Float(l == 0 ? 40 : 20) * 2 * .pi
                let c = cos(a), s = sin(a)
                let ex: Float = 0.0095, ez: Float = 0.0065, n: Float = 2.6
                let px = (c < 0 ? -1 : 1) * pow(abs(c), 2 / n) * ex, pz = (s < 0 ? -1 : 1) * pow(abs(s), 2 / n) * ez
                return V3(px + 0.0105, lid + 0.0025, pz)
            }
            m.add(Prim.sweep(Shape2D.roundedRect(0.0020, 0.0009, radius: 0.0004, segments: 2), along: ringPath, up: .up, closedPath: true, caps: false, material: aluminum))
            m.add(Prim.cylinder(radius: 0.0022, height: 0.0030, bevel: 0.0007, segments: l == 0 ? 20 : 10, bevelSegments: 2, material: "metal.chrome"),
                  Xform(translation: V3(-0.0010, lid - 0.0006, 0)))
            m.add(Prim.extrude(Shape2D.superellipse(0.0150, 0.0100, exponent: 2.6, segments: 28), depth: 0.0004, bevel: 0.00015, bevelSegments: 1, material: "metal.painted:3A3D40"),
                  Xform(translation: V3(-0.0125 + 0.0185, lid - 0.0001, -0.0 ), rotation: flat))
            groundAO(&m, height: 0.012, floor: 0.75)
            let b = m.bounds
            m = m.transformed(Xform(translation: V3(0, -b.min.y, 0)))
            levels.append(m)
        }
        return LODModel(levels: levels, switchDistances: [0.7, 2.2])
    }
}
