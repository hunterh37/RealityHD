import simd
import Foundation

/// Chocolate chip cookie, 9 cm across and 1.5 cm thick: baked dough disc with an uneven spread edge, crackled
/// domed top, browner rim, 15 chocolate chips pressed into the surface and loose crumbs on the table.
/// Lying flat, y = 0 at the table, centered on X/Z.
public struct ChocChipCookie: RealAsset {
    public static let id = "choc-chip-cookie"
    public static let summary = "Chocolate chip cookie, 9 cm: baked dough disc with uneven edge, crackled top, chocolate chips and crumbs."
    public static let tags = ["prop", "food", "kitchen", "handheld"]
    public static let budget = 12_500
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 30, elevation: 40, distance: 0.4, studio: true)

    /// Diameter (m) and thickness at the center (m).
    public var diameter: Float = 0.09
    public var thickness: Float = 0.015
    /// Chip count on the top surface.
    public var chips = 15
    /// Baked dough and chocolate materials.
    public var dough: MaterialKey = "food.cookie-dough-cooked"
    public var chocolate: MaterialKey = "food.chocolate-chunk"
    public init() {}

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        let ph = (0..<6).map { _ in rng.float(0...6.28) }
        let R = diameter / 2, H = thickness
        let crack = (0..<5).map { _ in (rng.float(0...6.28), rng.float(0.2...0.8)) }
        // Dough shell: cube sphere squashed into a disc with a wobbling outline and a domed top.
        func shape(_ d: V3) -> V3 {
            let a = atan2(d.z, d.x)
            let edge = R * (1 + 0.045 * sin(3 * a + ph[0]) + 0.03 * sin(5 * a + ph[1]) + 0.018 * sin(9 * a + ph[2]) + 0.01 * sin(15 * a + ph[3]))
            let e: Float = 3.2
            func sp(_ v: Float) -> Float { (v < 0 ? -1 : 1) * pow(abs(v), 2 / e) }
            let lat = V3(sp(d.x), 0, sp(d.z))
            let rl = simd_length(V2(lat.x, lat.z))
            var y = sp(d.y) * H / 2
            if d.y > 0 { y *= 1 - 0.35 * smoothstep(0.3, 1.0, rl) }
            if d.y < 0 { y = max(y * 0.55, -H * 0.25) }
            return V3(lat.x * edge, y, lat.z * edge)
        }
        func build(_ n: Int, chipN: Int, chipCount: Int, crumbs: Int) -> Model {
            var m = Model(name: Self.id)
            var s = Prim.cubeSphere(subdivisions: n, material: dough) { shape($0) }
            let top = H / 2
            s.deform { p in
                var q = p
                let r = simd_length(V2(p.x, p.z)) / R
                if p.y > 0 {
                    // crackled dome: broad ridges plus small pits, softened toward the rim
                    var k = 0.0018 * sin(p.x * 120 + ph[4]) * sin(p.z * 105 + ph[5]) + 0.0012 * sin(p.x * 260 + p.z * 90 + ph[1])
                    for (a, w) in crack {
                        let t = (p.x * cos(a) + p.z * sin(a)) / R
                        k -= 0.0016 * w * exp(-pow((t - 0.15) * 14, 2)) * (1 - r)
                    }
                    q.y += k * (1 - 0.5 * r) + (1 - r * r) * 0.0025
                }
                q.y += 0.0005 * sin(p.x * 340 + p.z * 280)
                return V3(q.x, q.y + top * 0.55, q.z)
            }
            m.add(s)
            // Chips: sample surface points facing up, press them in and rotate to the local normal.
            var picks: [(V3, V3)] = []
            var guardN = 0
            while picks.count < chipCount && guardN < 4000 {
                guardN += 1
                let i = rng.int(0...(s.positions.count - 1))
                let p = s.positions[i], nrm = s.normals[i]
                if nrm.y > 0.55 && simd_length(V2(p.x, p.z)) < R * 0.86
                    && picks.allSatisfy({ simd_distance($0.0, p) > 0.014 }) { picks.append((p, nrm)) }
            }
            for (p, nrm) in picks {
                let sz = V3(rng.float(0.007...0.012), rng.float(0.0034...0.0052), rng.float(0.006...0.011))
                let chip = Prim.cubeSphere(subdivisions: chipN, material: chocolate) { d in
                    // blocky chunk: superellipsoid with a flat top and rough corners
                    func sp(_ v: Float) -> Float { (v < 0 ? -1 : 1) * pow(abs(v), 2 / 3.5) }
                    let j = 1 + 0.12 * sin(d.x * 7 + d.z * 5) * sin(d.y * 6 + 1)
                    return V3(sp(d.x) * sz.x / 2, sp(d.y) * sz.y / 2, sp(d.z) * sz.z / 2) * j
                }
                let rot = simd_quatf(angle: rng.float(0...6.28), axis: V3(0, 1, 0))
                let tilt = facing(nrm)
                m.add(chip, Xform(translation: p - nrm * (sz.y * 0.18), rotation: tilt * rot))
            }
            // Loose crumbs on the table around the cookie.
            for _ in 0..<crumbs {
                let a = rng.float(0...6.28), rr = R * rng.float(1.05...1.45)
                let cs = rng.float(0.0009...0.0022)
                let c = Prim.cubeSphere(subdivisions: 2, material: rng.chance(0.25) ? chocolate : dough) { d in
                    V3(d.x * cs, d.y * cs * 0.6, d.z * cs) * (1 + 0.25 * sin(d.x * 9 + d.y * 7))
                }
                m.add(c, Xform(translation: V3(rr * cos(a), cs * 0.6, rr * sin(a)), rotation: simd_quatf(angle: rng.float(0...6.28), axis: V3(0, 1, 0))))
            }
            groundAO(&m)
            return m
        }
        let full = build(24, chipN: 4, chipCount: chips, crumbs: 22)
        rng = SeededRNG(seed: seed &+ 1)
        let lite = build(14, chipN: 3, chipCount: chips, crumbs: 8)
        return LODModel(levels: [full, lite], switchDistances: [0.6])
    }
}
