import simd
import Foundation

/// Quilted leather designer handbag standing upright, 28 cm wide, 20 cm tall body, 9 cm deep, with a gold chain strap
/// arching over the top. Diamond-quilted pillows on the front and back panels with deep stitch grooves, a smooth
/// front flap with a gold turn-lock, gold D-rings, corner studs and a leather shoulder pad on the chain.
/// y = 0 at the base, centered on X and Z, front faces +Z.
public struct DesignerHandbag: RealAsset {
    public static let id = "designer-handbag"
    public static let summary = "Designer handbag, 28 cm wide: diamond-quilted clearcoat leather body, front flap with gold turn-lock, gold chain strap arch, D-rings and corner studs."
    public static let tags = ["prop", "leather", "metal", "handheld", "decor"]
    public static let budget = 16_500
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 24, elevation: 12, distance: 1.4, studio: true)

    public var leather: MaterialKey = "leather.quilted"
    public var hardware: MaterialKey = "metal.gold"
    public var width: Float = 0.28
    public var height: Float = 0.20
    public var depth: Float = 0.09
    public init() {}

    static func smooth(_ a: Float, _ b: Float, _ x: Float) -> Float {
        let t = min(1, max(0, (x - a) / (b - a)))
        return t * t * (3 - 2 * t)
    }

    func ring(_ r: Float, tube: Float, sides: Int, segs: Int, center: V3, material: MaterialKey) -> Surface {
        let path = (0..<segs).map { k -> V3 in
            let a = Float(k) / Float(segs) * 2 * .pi
            return center + V3(r * cos(a), r * sin(a), 0)
        }
        return Prim.sweep(Shape2D.circle(tube, segments: sides), along: path, up: V3(0, 0, 1), closedPath: true, material: material)
    }

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        let bodySub = [24, 14, 8], amp: [Float] = [1, 0.8, 0.45]
        let sides = [5, 4, 3], linkPts = [10, 8, 6]
        let flapY: Float = 0.046     // local y of the flap seam (body centered)
        let pitch: Float = 0.040
        let shift = rng.float(0...0.01)
        let hh = height / 2
        var levels: [Model] = []
        for l in 0..<3 {
            var m = Model(name: Self.id)
            var body = Prim.superellipsoid(V3(width, height, depth), exponent: 6, subdivisions: bodySub[l], material: leather)
            let a = amp[l]
            body.displace { p, n in
                let wn = Self.smooth(0.55, 0.92, abs(n.z))
                var d: Float = 0
                let front = n.z > 0
                // Quilting below the flap on the front, nearly to the top on the back.
                let top = front ? flapY - 0.006 : 0.075
                let wy = Self.smooth(top, top - 0.012, p.y) * Self.smooth(-hh + 0.004, -hh + 0.03, p.y)
                let u = (p.x + p.y + shift) / pitch * .pi, v = (p.x - p.y + shift) / pitch * .pi
                let pillow = abs(sin(u)) * abs(sin(v))
                d += 0.0052 * a * pow(pillow, 0.55) * wn * wy
                if front {
                    // Flap: seam groove and a raised lip over the quilting.
                    let groove = exp(-pow((p.y - flapY) / 0.0022, 2)) * 0.0016
                    let lip = Self.smooth(flapY - 0.001, flapY + 0.004, p.y) * 0.0016
                    d += (lip - groove * 1.0) * wn * Self.smooth(0.3, 0.8, n.z)
                }
                return d
            }
            m.add(body, Xform(translation: V3(0, hh, 0)))
            let fz = depth / 2 + 0.0016
            // Turn-lock on the flap seam.
            m.add(Prim.roundedBox(V3(0.038, 0.027, 0.0045), radius: 0.0016, bevelSegments: l == 0 ? 4 : 2, material: hardware),
                  Xform(translation: V3(0, hh + flapY - 0.004, fz + 0.0006)))
            if l < 2 {
                m.add(ring(0.0068, tube: 0.0014, sides: l == 0 ? 10 : 6, segs: l == 0 ? 36 : 20, center: V3(0, hh + flapY - 0.004, fz + 0.0046), material: hardware))
                m.add(Prim.superellipsoid(V3(0.007, 0.007, 0.004), exponent: 2, subdivisions: l == 0 ? 8 : 4, material: hardware),
                      Xform(translation: V3(0, hh + flapY - 0.004, fz + 0.0044)))
            }
            // Corner studs and base feet.
            for sx: Float in [-1, 1] { for sz: Float in [-1, 1] {
                m.add(Prim.superellipsoid(V3(0.0085, 0.0085, 0.0085), exponent: 2, subdivisions: [7, 4, 3][l], material: hardware),
                      Xform(translation: V3(sx * (width / 2 - 0.040), 0.0045, sz * (depth / 2 - 0.019))))
            }}
            // D-rings at the top corners and the chain arch.
            let rx: Float = 0.097, ry = height + 0.0065
            for sx: Float in [-1, 1] {
                m.add(Prim.roundedBox(V3(0.013, 0.008, 0.0065), radius: 0.0018, bevelSegments: l == 0 ? 3 : 1, material: hardware),
                      Xform(translation: V3(sx * rx, height - 0.0035, 0)))
                m.add(ring(0.0062, tube: 0.0014, sides: l == 0 ? 8 : 5, segs: l == 0 ? 28 : 16, center: V3(sx * rx, ry + 0.0045, 0), material: hardware))
            }
            let cy: Float = ry + 0.0105
            let ax: Float = rx, by: Float = 0.145
            func arch(_ phi: Float) -> V3 { V3(-ax * cos(phi), cy + by * sin(phi) - 0.01 * sin(phi) * sin(phi), 0) }
            let dense = (0...240).map { arch(Float($0) / 240 * .pi) }
            var cum: [Float] = [0]
            for i in 1..<dense.count { cum.append(cum[i - 1] + simd_distance(dense[i], dense[i - 1])) }
            func at(_ s: Float) -> (V3, V3) {
                var i = 1
                while i < cum.count - 1 && cum[i] < s { i += 1 }
                let t = (s - cum[i - 1]) / max(1e-6, cum[i] - cum[i - 1])
                return (dense[i - 1] + (dense[i] - dense[i - 1]) * t, simd_normalize(dense[i] - dense[i - 1]))
            }
            let total = cum.last!, spacing: Float = 0.0128
            let count = Int(total / spacing)
            let padLo = total * 0.5 - 0.05, padHi = total * 0.5 + 0.05
            if l < 2 {
                let la: Float = 0.0088, lb: Float = 0.0046, lr: Float = 0.00125
                for i in 0..<count {
                    let s = (Float(i) + 0.5) * total / Float(count)
                    if s > padLo && s < padHi { continue }
                    let (pos, t) = at(s)
                    let p2 = V3(-t.y, t.x, 0), w = i % 2 == 0 ? p2 : V3(0, 0, 1)
                    let pts = (0..<linkPts[l]).map { k -> V3 in
                        let ang = Float(k) / Float(linkPts[l]) * 2 * .pi
                        return pos + t * (la * cos(ang)) + w * (lb * sin(ang))
                    }
                    m.add(Prim.sweep(Shape2D.circle(lr, segments: sides[l]), along: pts, up: i % 2 == 0 ? V3(0, 0, 1) : p2, closedPath: true, material: hardware))
                }
                // Leather shoulder pad over the apex.
                let padPts = (0...(l == 0 ? 14 : 8)).map { k -> V3 in at(padLo + (padHi - padLo) * Float(k) / Float(l == 0 ? 14 : 8)).0 }
                m.add(Prim.sweep(Shape2D.circle(0.0052, ry: 0.0034, segments: l == 0 ? 20 : 10), along: padPts, up: V3(0, 0, 1),
                                 scales: padPts.indices.map { i in let t = Float(i) / Float(padPts.count - 1); return 0.85 + 0.15 * sin(t * .pi) }, material: leather))
            } else {
                let pts = (0...22).map { k in arch(Float(k) / 22 * .pi) }
                m.add(Prim.sweep(Shape2D.circle(0.0035, segments: 4), along: pts, up: V3(0, 0, 1), material: hardware))
            }
            let b = m.bounds
            m = m.transformed(Xform(translation: V3(-(b.min.x + b.max.x) / 2, -b.min.y, -(b.min.z + b.max.z) / 2)))
            levels.append(m)
        }
        return LODModel(levels: levels, switchDistances: [1.0, 3.0])
    }
}
