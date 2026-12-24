import simd
import Foundation

/// Pineapple wedge, 6 cm radius and 2.5 cm thick: a quarter-slice lying flat with the juicy cut face up. Rind with
/// diamond scales on the outer arc, fibrous radial flesh, pale tough core at the point and glossy juice beads.
/// Lying flat as served: the arc runs along +X (rind side), the core point faces -X, centered on X/Z, y = 0 at the base.
public struct PineappleWedge: RealAsset {
    public static let id = "pineapple-wedge"
    public static let summary = "Pineapple wedge, 6 cm radius: scaled rind, fibrous glossy flesh on the cut face, pale core point and juice beads."
    public static let tags = ["prop", "food", "handheld"]
    public static let budget = 13_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 30, elevation: 38, distance: 1.3, studio: true)

    /// Flesh, rind, core and scale materials.
    public var flesh: MaterialKey = "food.lemon-flesh:F0C93A"
    public var rind: MaterialKey = "food.lemon:9A7428"
    public var scaleMat: MaterialKey = "food.lemon:7A5A20"
    public var core: MaterialKey = "food.lemon-pith:F5E7A8"
    /// Outer flesh radius, thickness and half-angle of the wedge (rad).
    public var radius: Float = 0.055
    public var thickness: Float = 0.025
    public var halfAngle: Float = 0.62
    public init() {}

    func sector(_ r0: Float, _ r1: Float, _ a: Float, _ n: Int) -> [V2] {
        var out: [V2] = []
        for k in 0...n { let t = -a + 2 * a * Float(k) / Float(n); out.append(V2(r1 * cos(t), r1 * sin(t))) }
        for k in (0...n).reversed() { let t = -a + 2 * a * Float(k) / Float(n); out.append(V2(r0 * cos(t), r0 * sin(t))) }
        return out
    }

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        let arcN = [30, 16, 8], fibers = [30, 12, 0], scaleRows = [6, 4, 0], drops = [9, 4, 0]
        let a = halfAngle * rng.vary(1, 0.05)
        let rf = radius, rr: Float = radius + 0.0026, rc: Float = 0.017 * rng.vary(1, 0.1), tip: Float = 0.006
        let lay = Xform(translation: V3(0, thickness / 2, 0), rotation: simd_quatf(angle: -.pi / 2, axis: V3(1, 0, 0)))   // extrude Z -> up
        var levels: [Model] = []
        for l in 0..<3 {
            var m = Model(name: Self.id)
            let bev: Float = l == 0 ? 0.0025 : 0.0015
            let bs = l == 0 ? 3 : 1
            // Flesh slab and core band (core is slightly taller so it reads as a harder tissue).
            m.add(Prim.extrude(sector(rc, rf, a * 0.97, arcN[l]), depth: thickness, bevel: bev, bevelSegments: bs, material: flesh), lay)
            m.add(Prim.extrude(sector(tip, rc + 0.0006, a * 0.55, max(6, arcN[l] / 3)), depth: thickness * 0.97, bevel: bev * 0.6, bevelSegments: bs, material: core), lay)
            // Rind shell on the outer arc.
            m.add(Prim.extrude(sector(rf - 0.0005, rr, a, arcN[l]), depth: thickness * 1.0, bevel: 0.0009, bevelSegments: bs, material: rind), lay)
            // Diamond scales: offset rows of flattened bumps on the rind.
            let rows = scaleRows[l]
            if rows > 0 {
                let cols = l == 0 ? 11 : 6
                for r in 0..<rows {
                    let y = thickness * (Float(r) + 0.5) / Float(rows)
                    for c in 0..<cols {
                        let off: Float = r % 2 == 0 ? 0 : 0.5
                        let t = -a * 0.9 + 1.8 * a * (Float(c) + 0.5 + off * 0.9 - 0.2) / Float(cols)
                        if abs(t) > a * 0.97 { continue }
                        var sc = Prim.superellipsoid(V3(0.0058, thickness / Float(rows) * 0.92, 0.0021), exponent: 3.2, subdivisions: l == 0 ? 3 : 2, material: scaleMat)
                        sc.deform { p in V3(p.x, p.y, p.z + 0.0006 * max(0, 1 - abs(p.x) / 0.003) * (p.z > 0 ? 1 : 0)) }
                        let rot = simd_quatf(angle: -t, axis: V3(0, 1, 0))
                        let pos = V3((rr + 0.0007) * cos(t), y, -(rr + 0.0007) * sin(t))
                        m.add(sc, Xform(translation: pos, rotation: rot * simd_quatf(angle: .pi / 2, axis: V3(0, 1, 0))).jittered(&rng, deg: 3, offset: 0.0003))
                    }
                }
            }
            // Radial fibers on the cut face.
            let top = thickness + 0.0002
            for f in 0..<fibers[l] {
                let t = -a * 0.93 + 1.86 * a * (Float(f) + rng.float(0.1...0.9)) / Float(fibers[l])
                let r0 = rc + rng.float(0.001...0.008), r1 = rf - rng.float(0.002...0.012)
                let w = rng.float(-0.012...0.012)
                let pts = (0..<4).map { i -> V3 in
                    let u = Float(i) / 3, rad = r0 + (r1 - r0) * u, tt = t + w * sin(u * .pi)
                    return V3(rad * cos(tt), top, -rad * sin(tt))
                }
                m.add(Prim.tube(pts, radii: [0.0004, 0.00065, 0.00065, 0.0004], sides: l == 0 ? 4 : 3, seamTile: 0.05, material: core))
            }
            // Juice beads.
            for _ in 0..<drops[l] {
                let t = rng.float(-a * 0.8...a * 0.8), rad = rng.float((rc + 0.006)...(rf - 0.006)), s = rng.float(0.0025...0.0055)
                m.add(Prim.superellipsoid(V3(s, s * 0.55, s), exponent: 2, subdivisions: l == 0 ? 4 : 2, material: "glass.clear"),
                      Xform(translation: V3(rad * cos(t), thickness + s * 0.18, -rad * sin(t))))
            }
            let b = m.bounds
            m = m.transformed(Xform(translation: V3(-(b.min.x + b.max.x) / 2, -b.min.y, -(b.min.z + b.max.z) / 2)))
            groundAO(&m)
            levels.append(m)
        }
        return LODModel(levels: levels, switchDistances: [0.7, 2.0])
    }
}
