import simd
import Foundation

/// Jewelry building blocks for tiaras and crowns: faceted gems with flat facet normals, bezel and prong settings,
/// pearls, filigree scrolls, and a head-arc frame (front +Z, up +Y, metres).
enum Jewel {
    /// Point on a head ellipse at angle `t` from the front (+Z), radians, lifted by `y`.
    static func arc(_ t: Float, y: Float, ax: Float, az: Float) -> V3 { V3(ax * sin(t), y, az * cos(t)) }

    /// Outward normal of the head ellipse at `t`.
    static func outward(_ t: Float, ax: Float, az: Float) -> V3 { V3(sin(t) / ax, 0, cos(t) / az).normalized }

    /// Rotation taking +Y (gem table) to `n`.
    static func facing(_ n: V3) -> simd_quatf { simd_quatf(from: V3(0, 1, 0), to: n.normalized) }

    private static func facet(_ s: inout Surface, _ a: V3, _ b: V3, _ c: V3, centre: V3) {
        var n = simd_cross(b - a, c - a)
        let len = simd_length(n)
        guard len > 1e-12 else { return }
        n /= len
        let m = (a + b + c) / 3
        if simd_dot(n, m - centre) < 0 {
            let i0 = s.add(a, -n, V2(a.x, a.z)), i1 = s.add(c, -n, V2(c.x, c.z)), i2 = s.add(b, -n, V2(b.x, b.z))
            s.tri(i0, i1, i2)
        } else {
            let i0 = s.add(a, n, V2(a.x, a.z)), i1 = s.add(b, n, V2(b.x, b.z)), i2 = s.add(c, n, V2(c.x, c.z))
            s.tri(i0, i1, i2)
        }
    }

    /// Round brilliant (or pear when `pear` > 0, point toward +Z) with the table up +Y, girdle radius `r`.
    /// 57 facets: 8-sided table, star and kite crown facets, 16 girdle points, pavilion to a culet.
    static func brilliant(_ r: Float, pear: Float = 0, oval: Float = 1, material: MaterialKey) -> Surface {
        var s = Surface(material: material)
        let n = 16
        func shape(_ a: Float) -> V2 {
            var p = V2(cos(a), sin(a) * oval)
            if pear > 0 { let k = pow(max(0, sin(a)), 3); p.y *= 1 + pear * k; p.x *= 1 - 0.25 * pear * k }
            return p
        }
        let girdleTop = (0..<n).map { i -> V3 in let p = shape(Float(i) / Float(n) * 2 * .pi) * r; return V3(p.x, 0.012 * r, p.y) }
        let girdleBot = girdleTop.map { V3($0.x, -0.012 * r, $0.z) }
        let mid = (0..<n).map { i -> V3 in
            let a = (Float(i) + 0.5) / Float(n) * 2 * .pi
            let p = shape(a) * r * 0.78; return V3(p.x, 0.11 * r, p.y)
        }
        let table = (0..<8).map { i -> V3 in let p = shape(Float(i) / 8 * 2 * .pi) * r * 0.54; return V3(p.x, 0.19 * r, p.y) }
        let tc = V3(0, 0.19 * r, pear * 0.12 * r)
        let centre = V3(0, -0.05 * r, pear * 0.1 * r)
        for i in 0..<8 { facet(&s, tc, table[i], table[(i + 1) % 8], centre: V3(0, -1, 0) + centre) }
        for k in 0..<8 {
            let t0 = table[k], t1 = table[(k + 1) % 8]
            let g0 = girdleTop[2 * k], g1 = girdleTop[2 * k + 1], g2 = girdleTop[(2 * k + 2) % n]
            let m0 = mid[2 * k], m1 = mid[2 * k + 1]
            facet(&s, g0, g1, m0, centre: centre)
            facet(&s, g1, g2, m1, centre: centre)
            facet(&s, g0, m0, t0, centre: centre)
            facet(&s, g2, t1, m1, centre: centre)
            facet(&s, m0, g1, m1, centre: centre)
            facet(&s, t0, m0, m1, centre: centre)
            facet(&s, t0, m1, t1, centre: centre)
        }
        for i in 0..<n {
            let j = (i + 1) % n
            facet(&s, girdleTop[i], girdleBot[i], girdleBot[j], centre: centre)
            facet(&s, girdleTop[i], girdleBot[j], girdleTop[j], centre: centre)
        }
        let culet = V3(0, -0.43 * r, pear * 0.1 * r)
        let pmid = (0..<n).map { i -> V3 in let p = shape(Float(i) / Float(n) * 2 * .pi) * r * 0.45; return V3(p.x, -0.23 * r, p.y) }
        for i in 0..<n {
            let j = (i + 1) % n
            facet(&s, girdleBot[i], pmid[i], pmid[j], centre: centre)
            facet(&s, girdleBot[i], pmid[j], girdleBot[j], centre: centre)
            facet(&s, pmid[i], culet, pmid[j], centre: centre)
        }
        s.computeTangents()
        return s
    }

    /// Long hexagonal ice crystal along +Y, base at y 0: faceted prism with pointed tip and short base point.
    static func crystal(length: Float, radius r: Float, twist: Float = 0, material: MaterialKey) -> Surface {
        var s = Surface(material: material)
        let sides = 6
        let lo = (0..<sides).map { i -> V3 in let a = Float(i) / Float(sides) * 2 * .pi + twist; return V3(cos(a) * r, length * 0.08, sin(a) * r) }
        let hi = (0..<sides).map { i -> V3 in let a = Float(i) / Float(sides) * 2 * .pi + twist; return V3(cos(a) * r * 0.82, length * 0.74, sin(a) * r * 0.82) }
        let tip = V3(0, length, 0), base = V3(0, 0, 0)
        let c = V3(0, length * 0.45, 0)
        for i in 0..<sides {
            let j = (i + 1) % sides
            facet(&s, lo[i], hi[i], hi[j], centre: c)
            facet(&s, lo[i], hi[j], lo[j], centre: c)
            facet(&s, hi[i], tip, hi[j], centre: c)
            facet(&s, lo[i], lo[j], base, centre: c)
        }
        s.computeTangents()
        return s
    }

    /// Smooth pearl.
    static func pearl(_ r: Float, material: MaterialKey = "pearl.nacre") -> Surface {
        Prim.superellipsoid(V3(2 * r, 2 * r, 2 * r), exponent: 2, subdivisions: r > 0.004 ? 10 : (r >= 0.0018 ? 6 : 4), material: material)
    }

    /// Gem in a polished bezel cup with four claw prongs, table along `n`, girdle at `p`.
    static func set(_ m: inout Model, gem: Surface, r: Float, at p: V3, facing n: V3, metal: MaterialKey) {
        let q = facing(n)
        m.add(gem, Xform(translation: p, rotation: q))
        let cup: [V2] = [V2(0.0001, -0.42 * r), V2(r * 0.55, -0.40 * r), V2(r * 1.02, -0.12 * r), V2(r * 1.08, 0.02 * r),
                         V2(r * 0.98, 0.04 * r), V2(r * 0.9, -0.1 * r)]
        m.add(Prim.lathe(cup, segments: 48, seamTile: 0.01, material: metal), Xform(translation: p, rotation: q))
        for k in 0..<4 {
            let a = (Float(k) + 0.5) / 4 * 2 * .pi
            let path = [V3(cos(a) * r * 1.0, -0.1 * r, sin(a) * r * 1.0), V3(cos(a) * r * 1.02, 0.08 * r, sin(a) * r * 1.02),
                        V3(cos(a) * r * 0.86, 0.17 * r, sin(a) * r * 0.86)].map { q.act($0) + p }
            m.add(Prim.tube(path, radii: [r * 0.13, r * 0.12, r * 0.09], sides: 10, seamTile: 0.01, material: metal))
        }
    }

    /// Wire tube with a soft round section.
    static func wire(_ path: [V3], radius: Float, material: MaterialKey, taper: Bool = false) -> Surface {
        let n = path.count
        let radii = (0..<n).map { i -> Float in taper ? radius * (1 - 0.55 * Float(i) / Float(max(1, n - 1))) : radius }
        return Prim.tube(path, radii: radii, sides: 16, seamTile: 0.01, material: material)
    }

    /// Catmull-Rom resample of control points to `per` samples per span.
    static func spline(_ pts: [V3], per: Int = 8) -> [V3] {
        guard pts.count > 1 else { return pts }
        var out: [V3] = []
        for i in 0..<(pts.count - 1) {
            let p0 = pts[max(0, i - 1)], p1 = pts[i], p2 = pts[i + 1], p3 = pts[min(pts.count - 1, i + 2)]
            for k in 0..<per {
                let t = Float(k) / Float(per), t2 = t * t, t3 = t2 * t
                let a = 2 * p1, b = p2 - p0, c = 2 * p0 - 5 * p1 + 4 * p2 - p3, d = -p0 + 3 * p1 - 3 * p2 + p3
                out.append(0.5 * (a + b * t + c * t2 + d * t3))
            }
        }
        out.append(pts.last!)
        return out
    }

    /// Filigree C-scroll in arc space: spiral around (`u`, `v`) with radius `r0`, `turns` turns, mirrored by `side`.
    /// `map(u, v)` lifts arc-length / height coordinates onto the head arc.
    static func scroll(u: Float, v: Float, r0: Float, turns: Float, side: Float, start: Float, samples: Int = 40,
                       map: (Float, Float) -> V3) -> [V3] {
        (0...samples).map { k in
            let s = Float(k) / Float(samples)
            let a = start + side * s * turns * 2 * .pi
            let r = r0 * (1 - 0.78 * s)
            return map(u + side * cos(a) * r * -1, v + sin(a) * r)
        }
    }
}
