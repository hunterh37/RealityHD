import simd
import Foundation

/// Propeller beanie (child's novelty cap), 17.6 cm across and 13 cm tall with the propeller. Standing as worn: rim in the
/// XZ plane at y = 0, crown up, centered on X/Z; the face looks toward +Z and the propeller blades span X.
/// Six puffed felt-wool panels in alternating primary colors with cream piping on every seam, a cream rolled
/// rim, a glossy top button, a chrome spindle and a two-blade pitched plastic propeller.
public struct PropellerBeanie: RealAsset {
    public static let id = "propeller-beanie"
    public static let summary = "Propeller beanie, 17.6 cm wide: six striped wool panels, piped seams, rolled rim, glossy button, chrome spindle and a pitched two-blade propeller."
    public static let tags = ["prop", "fabric", "plastic", "decor"]
    public static let budget = 15_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 28, elevation: 20, distance: 1.35, studio: true)

    /// Panel colors, repeated around the cap.
    public var panelColors: [UInt32] = [0xC41E2A, 0xF1BE2A, 0x1E5CAD, 0xC41E2A, 0xF1BE2A, 0x1E5CAD]
    /// Piping and rim color.
    public var pipingColor: UInt32 = 0xEFE7D2
    /// Propeller blade colors.
    public var bladeColors: [UInt32] = [0xD42B30, 0x1E5CAD]
    /// Cap radius at the rim and crown height (m).
    public var radius: Float = 0.088
    public var height: Float = 0.092
    public init() {}

    func dome(_ R: Float, _ H: Float, _ a: Float, _ th: Float, _ puff: Float) -> V3 {
        let r = R * sin(th) * puff
        return V3(r * cos(a), H * cos(th) * (1 + (puff - 1) * 0.5), -r * sin(a))
    }

    func panel(a0: Float, a1: Float, nu: Int, nv: Int, material: MaterialKey) -> Surface {
        var s = Surface(material: material)
        for j in 0...nv {
            let v = Float(j) / Float(nv), th = (.pi / 2) * (1 - v)
            for k in 0...nu {
                let t = Float(k) / Float(nu), a = a0 + (a1 - a0) * t
                // Each panel puffs between its seams; the swell fades at the rim and the crown.
                let puff = 1 + 0.07 * pow(sin(.pi * t), 0.8) * sin(.pi * min(1, v * 1.05 + 0.04)) * (1 - 0.3 * v)
                let p = dome(radius, height, a, th, puff)
                s.add(p, .up, V2(a * radius * sin(th), th * radius))
            }
        }
        let row = UInt32(nu + 1)
        for j in 0..<nv { for k in 0..<nu {
            let b = UInt32(j) * row + UInt32(k)
            s.quad(b, b + 1, b + row + 1, b + row)
        }}
        s.recomputeNormals()
        s.computeTangents()
        return s
    }

    /// One propeller blade along +X: tapered, rounded tip, twisted and cambered lens sections.
    func blade(x0: Float, x1: Float, spans: Int, pts: Int, material: MaterialKey) -> Surface {
        var rings: [[V3]] = []
        for i in 0...spans {
            let u = Float(i) / Float(spans)
            let x = x0 + (x1 - x0) * u
            let tip = sqrt(max(0.04, 1 - pow(u, 3.2)))
            let chord = 0.034 * (1 - 0.25 * u) * tip
            let thick = 0.0017 * (1 - 0.35 * u) * tip
            let twist = (28 - 20 * u) * .pi / 180
            let c = cos(twist), sn = sin(twist)
            rings.append((0..<pts).map { k in
                let t = Float(k) / Float(pts) * 2 * .pi
                let z = cos(t) * chord / 2, y = sin(t) * thick + 0.0022 * (1 - cos(t) * cos(t)) * (1 - 0.5 * u) * tip
                return V3(x, z * sn + y * c, z * c - y * sn)
            })
        }
        return Prim.loft(rings, capStart: false, capEnd: true, material: material)
    }

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        let nu = [14, 8, 5], nv = [16, 10, 6], seg = [64, 40, 24], btn = [12, 8, 5], bsp = [18, 10, 6], bpt = [16, 12, 8]
        let tilt = rng.float(-0.04...0.04)
        let np = panelColors.count
        var levels: [Model] = []
        for l in 0..<3 {
            var m = Model(name: Self.id)
            let da = 2 * Float.pi / Float(np)
            for i in 0..<np {
                m.add(panel(a0: Float(i) * da, a1: Float(i + 1) * da, nu: nu[l], nv: nv[l], material: "fabric.velvet:" + String(panelColors[i], radix: 16, uppercase: true)))
            }
            // Cream piping along each seam.
            let pipe = "fabric.velvet:" + String(pipingColor, radix: 16, uppercase: true)
            let steps = nv[l]
            for i in 0..<np {
                let a = Float(i) * da
                let path = (0...steps).map { j -> V3 in dome(radius * 1.002, height * 1.002, a, (.pi / 2) * (1 - Float(j) / Float(steps)), 1) }
                m.add(Prim.tube(path, radii: path.indices.map { j in 0.0017 * (1 - 0.5 * Float(j) / Float(steps)) }, sides: l == 0 ? 8 : 5, seamTile: 0.05, material: pipe))
            }
            // Lining, facing inward.
            let lin = (0...nv[l]).reversed().map { j -> V2 in
                let th = (.pi / 2) * (1 - Float(j) / Float(nv[l]))
                return V2((radius - 0.0025) * sin(th), (height - 0.0025) * cos(th) + 0.0004)
            }
            m.add(Prim.lathe(lin, segments: seg[l], seamTile: 0.1, material: "fabric.velvet:D9CDB4"))
            // Rolled rim.
            m.add(Prim.torus(major: radius - 0.0012, minor: 0.0031, segments: seg[l], sides: l == 0 ? 14 : 8, minorY: 0.0033, material: pipe), Xform(translation: V3(0, 0.0014, 0)))
            // Button, spindle, hub, bead.
            m.add(Prim.superellipsoid(V3(0.028, 0.02, 0.028), exponent: 2.2, subdivisions: btn[l], material: "plastic.gloss:D42B30"), Xform(translation: V3(0, height + 0.0015, 0)))
            let top = height + 0.012
            m.add(Prim.cylinder(radius: 0.0012, height: 0.03, bevel: 0.0003, segments: l == 0 ? 16 : 8, bevelSegments: 1, material: "metal.chrome"), Xform(translation: V3(0, top - 0.004, 0)))
            m.add(Prim.cylinder(radius: 0.0075, height: 0.0075, bevel: 0.0022, segments: l == 0 ? 40 : 20, bevelSegments: 2, material: "plastic.gloss:F4F0E6"), Xform(translation: V3(0, top + 0.009, 0)))
            m.add(Prim.superellipsoid(V3(0.0085, 0.0085, 0.0085), exponent: 2, subdivisions: l == 0 ? 8 : 4, material: "metal.chrome"), Xform(translation: V3(0, top + 0.0275, 0)))
            // Blades, opposite hand so the pair is one propeller.
            let by = top + 0.0126
            for i in 0..<2 {
                let q = simd_quatf(angle: Float(i) * .pi, axis: V3(0, 1, 0))
                m.add(blade(x0: 0.005, x1: 0.1, spans: bsp[l], pts: bpt[l], material: "plastic.gloss:" + String(bladeColors[i % bladeColors.count], radix: 16, uppercase: true)),
                      Xform(translation: V3(0, by, 0), rotation: q))
            }
            m = m.transformed(Xform(rotation: simd_quatf(angle: tilt, axis: V3(0, 1, 0))))
            groundAO(&m, height: 0.03, floor: 0.75)
            levels.append(m)
        }
        return LODModel(levels: levels, switchDistances: [0.8, 2.2])
    }
}
