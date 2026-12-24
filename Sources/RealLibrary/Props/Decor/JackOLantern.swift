import simd
import Foundation

/// Carved jack-o'-lantern, 30 cm wide: ribbed squat gourd (160 radial segments at LOD0, 64 at LOD2) with dimpled poles, a curved
/// ridged stem on a flared calyx, a curling tendril, carved eyes, nose and jagged mouth cut through the skin, pale cut walls and an
/// emissive inner shell that glows through the holes. Face on +Z, centered on X/Z, y = 0 at the base.
public struct JackOLantern: RealAsset {
    public static let id = "jack-o-lantern"
    public static let summary = "Jack-o'-lantern, 30 cm: ribbed carved gourd, curved stem, tendril, cut eyes, nose and jagged mouth, inner emissive glow."
    public static let tags = ["prop", "halloween", "decor", "handheld"]
    public static let budget = 32_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 20, elevation: 12, distance: 0.9, studio: true)

    /// Skin, stem, carved flesh wall and the emissive interior (the glow slot).
    public var skin: MaterialKey = "plastic.matte:E2681A"
    public var stem: MaterialKey = "plant.stem"
    public var flesh: MaterialKey = "plastic.matte:C9833A"
    public var rind: MaterialKey = "plastic.matte:D4601A"
    public var ember: MaterialKey = "emissive.pumpkin-ember"
    public var glow: MaterialKey = "emissive.warm"
    /// Gourd width (m).
    public var width: Float = 0.30
    public init() {}

    private struct Hole { var dense: [V2] }

    public func build(seed: UInt64) -> LODModel {
        let a = width / 2, hy = a * 0.80, cy = hy + 0.03
        let center = V3(0, cy, 0)
        let px: Float = 0.14, py: Float = 0.115
        let topY = cy + hy - 0.024

        func gourd(_ phi: Float, _ th: Float, _ k: Float = 1) -> V3 {
            let c = max(cos(th), 0), s = sin(th)
            let rib = 1 - 0.075 * (1 - pow(abs(cos(5 * phi)), 0.8)) * pow(c, 0.6)
            let r = a * pow(c, 0.85) * rib
            var y = hy * s
            let dim = 0.024 * exp(-pow(r / 0.055, 2))
            y += s > 0 ? -dim : dim
            return center + V3(r * sin(phi), y, r * cos(phi)) * k
        }
        func toP(_ x: Float, _ y: Float) -> V2 {
            let th = asin(max(-1, min(1, y / hy)))
            let rr = a * pow(cos(th), 0.85) * 0.97
            let phi = asin(max(-1, min(1, x / rr)))
            return V2(px * phi, py * th)
        }
        func densify(_ pts: [(Float, Float)]) -> Hole {
            let p = pts.map { toP($0.0, $0.1) }
            var out: [V2] = []
            for i in 0..<p.count {
                let p0 = p[i], p1 = p[(i + 1) % p.count]
                let n = max(1, Int((simd_length(p1 - p0) / 0.003).rounded(.up)))
                for k in 0..<n { out.append(p0 + (p1 - p0) * (Float(k) / Float(n))) }
            }
            return Hole(dense: out)
        }
        func contains(_ poly: [V2], _ q: V2) -> Bool {
            var inside = false
            var j = poly.count - 1
            for i in 0..<poly.count {
                let a = poly[i], b = poly[j]
                if (a.y > q.y) != (b.y > q.y), q.x < (b.x - a.x) * (q.y - a.y) / (b.y - a.y) + a.x { inside.toggle() }
                j = i
            }
            return inside
        }
        func area(_ poly: [V2]) -> Float {
            var s: Float = 0
            for i in 0..<poly.count { let a = poly[i], b = poly[(i + 1) % poly.count]; s += a.x * b.y - b.x * a.y }
            return s / 2
        }

        // Carved shapes in meters relative to the gourd center (x right, y up).
        var mouth: [(Float, Float)] = []
        for i in 0...8 {
            let x = -0.09 + 0.0225 * Float(i), t = (x / 0.09) * (x / 0.09)
            mouth.append((x, -0.046 + 0.026 * t - (i % 2 == 1 ? 0.016 : 0)))
        }
        for i in stride(from: 8, through: 0, by: -1) {
            let x = -0.09 + 0.0225 * Float(i), t = (x / 0.09) * (x / 0.09)
            mouth.append((x, -0.082 + 0.028 * t + (i % 2 == 0 && i > 0 && i < 8 ? 0.014 : 0)))
        }
        let holes = [
            densify([(-0.066, 0.016), (-0.020, 0.012), (-0.040, 0.058)]),
            densify([(0.066, 0.016), (0.040, 0.058), (0.020, 0.012)]),
            densify([(0, -0.002), (-0.014, -0.026), (0.014, -0.026)].reversed()),
            densify(mouth),
        ]

        func shell(nPhi: Int, nTh: Int, carved: Bool, k: Float, material: MaterialKey) -> Surface {
            let cols = nPhi + 1
            var sk = Surface(material: material)
            var inside = [Bool](repeating: false, count: cols * (nTh + 1))
            for j in 0...nTh {
                let th0 = -Float.pi / 2 + Float.pi * Float(j) / Float(nTh)
                for i in 0...nPhi {
                    let ph0 = 2 * Float.pi * Float(i) / Float(nPhi)
                    let phW = ph0 > .pi ? ph0 - 2 * .pi : ph0
                    var ph = ph0, th = th0
                    if carved, abs(phW) < 1.4 {
                        let P = V2(px * phW, py * th0)
                        for h in holes where contains(h.dense, P) {
                            var best = h.dense[0], bd = Float.greatestFiniteMagnitude
                            for q in h.dense { let d = simd_distance_squared(q, P); if d < bd { bd = d; best = q } }
                            ph = best.x / px; th = best.y / py
                            if ph < 0 { ph += 2 * .pi }
                            inside[j * cols + i] = true
                            break
                        }
                    }
                    _ = sk.add(gourd(ph, th, k), V3(0, 1, 0), V2(ph * px, (th + .pi / 2) * py))
                }
            }
            for j in 0..<nTh {
                for i in 0..<nPhi {
                    let a0 = j * cols + i, b0 = a0 + 1, c0 = a0 + cols, d0 = c0 + 1
                    for t in [(a0, b0, c0), (b0, d0, c0)] {
                        if inside[t.0] && inside[t.1] && inside[t.2] { continue }
                        let pa = sk.positions[t.0], pb = sk.positions[t.1], pc = sk.positions[t.2]
                        let n = simd_cross(pb - pa, pc - pa)
                        if simd_length(n) < 1e-10 { continue }
                        let out = simd_dot(n, (pa + pb + pc) / 3 - center) >= 0
                        if out { sk.tri(UInt32(t.0), UInt32(t.1), UInt32(t.2)) } else { sk.tri(UInt32(t.0), UInt32(t.2), UInt32(t.1)) }
                    }
                }
            }
            sk.recomputeNormals()
            sk.computeTangents()
            return sk
        }

        func wall(_ k0: Float, _ k1: Float, _ mat: MaterialKey) -> Surface {
            var wl = Surface(material: mat)
            for h in holes {
                let d = h.dense
                let sgn: Float = area(d) >= 0 ? 1 : -1
                var u: Float = 0
                for k in 0..<d.count {
                    let p0 = d[k], p1 = d[(k + 1) % d.count]
                    let e = p1 - p0, L = simd_length(e)
                    if L < 1e-9 { continue }
                    let inN = V2(-e.y, e.x) / L * sgn
                    let o0 = gourd(p0.x / px, p0.y / py, k0), o1 = gourd(p1.x / px, p1.y / py, k0)
                    let i0 = gourd(p0.x / px, p0.y / py, k1), i1 = gourd(p1.x / px, p1.y / py, k1)
                    let pm = (p0 + p1) / 2, pq = pm + inN * 0.002
                    let toIn = gourd(pq.x / px, pq.y / py) - gourd(pm.x / px, pm.y / py)
                    var n = simd_cross(o1 - o0, i0 - o0)
                    if simd_length(n) < 1e-12 { u += L; continue }
                    n = simd_normalize(n)
                    let flip = simd_dot(n, toIn) < 0
                    if flip { n = -n }
                    let a = wl.add(o0, n, V2(u, 0)), b = wl.add(o1, n, V2(u + L, 0))
                    let c = wl.add(i1, n, V2(u + L, 0.013)), dd = wl.add(i0, n, V2(u, 0.013))
                    if flip { wl.quad(a, dd, c, b) } else { wl.quad(a, b, c, dd) }
                    u += L
                }
            }
            wl.computeTangents()
            return wl
        }

        let nPhis = [160, 96, 64], nThs = [80, 48, 32]
        var levels: [Model] = []
        for l in 0..<3 {
            var m = Model(name: Self.id)
            m.add(shell(nPhi: nPhis[l], nTh: nThs[l], carved: true, k: 1, material: skin))
            // Calyx flare, ridged curved stem and a curling tendril.
            let fl: [V2] = [V2(0.062, -0.022), V2(0.044, -0.008), V2(0.030, 0.006), V2(0.024, 0.020), V2(0.022, 0.032)]
            m.add(Prim.lathe(Profile.smooth(fl, per: 3), segments: [48, 32, 24][l], seamTile: 0.05, material: stem), Xform(translation: V3(0, topY, 0)))
            let sp = catmull([V3(0, topY + 0.010, 0), V3(0.002, topY + 0.035, 0.001), V3(0.010, topY + 0.058, 0.004),
                              V3(0.026, topY + 0.074, 0.010), V3(0.044, topY + 0.080, 0.016)], per: [8, 5, 3][l])
            let rad: [Float] = sp.indices.map { i in
                let t = Float(i) / Float(sp.count - 1)
                return 0.0185 - 0.0055 * t + 0.0012 * sin(t * 18)
            }
            m.add(Prim.tube(sp, radii: rad, sides: [32, 20, 12][l], seamTile: 0.05, material: stem))
            var vine: [V3] = []
            let cc = V3(0.052, topY + 0.052, 0.004)
            for i in 0...28 {
                let t = Float(i) / 28, al = Float.pi + t * 3.0 * .pi, r = 0.034 - 0.027 * t
                vine.append(cc + V3(r * cos(al), r * sin(al), 0.0006 * Float(i)))
            }
            m.add(Prim.tube(vine, radii: vine.indices.map { 0.0030 - 0.0016 * Float($0) / 28 }, sides: [12, 8, 6][l], seamTile: 0.03, material: stem))
            groundAO(&m, height: 0.07, floor: 0.72)
            m.add(wall(1.0, 0.955, rind))
            m.add(wall(0.955, 0.90, flesh))
            m.add(shell(nPhi: nPhis[l] / 2, nTh: nThs[l] / 2, carved: false, k: 0.80, material: ember))
            m.add(shell(nPhi: nPhis[l] / 2, nTh: nThs[l] / 2, carved: false, k: 0.60, material: glow))
            let b = m.bounds
            m = m.transformed(Xform(translation: V3(0, -b.min.y, 0)))
            levels.append(m)
        }
        return LODModel(levels: levels, switchDistances: [1.0, 3.0])
    }
}
