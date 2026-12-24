import simd
import Foundation

/// Classic aviator sunglasses, 14.2 cm across the lenses and 13.5 cm to the ear tips. Standing as worn: lenses in the
/// XY plane facing +Z, temples running back along -Z, centered on X, y = 0 at the bottom of the temple tips.
/// Thin gold wire rims (58 mm teardrop lenses), double bridge with a brow bar, two oval nose pads on wire arms,
/// hinge blocks, and temples that drop at the ear with dark acetate sleeves. Gradient lenses are a light tinted
/// pane with a darker upper band layered over it.
public struct AviatorSunglasses: RealAsset {
    public static let id = "aviator-sunglasses"
    public static let summary = "Aviator sunglasses, 14 cm wide: gold wire frame, double bridge, nose pads, acetate temple tips and gradient tinted teardrop lenses."
    public static let tags = ["prop", "handheld", "metal", "glass", "decor"]
    public static let budget = 15_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 24, elevation: 14, distance: 1.3, studio: true)

    /// Frame metal.
    public var frame: MaterialKey = "metal.gold"
    /// Temple tip sleeve material.
    public var sleeve: MaterialKey = "plastic.gloss:2A1A10"
    /// Light lens tint (lower band) and dark band material.
    public var lensLight: MaterialKey = "glass.aviator-light"
    public var lensDark: MaterialKey = "glass.aviator-dark"
    /// Lens width and height (m).
    public var lensWidth: Float = 0.058
    public var lensHeight: Float = 0.050
    public init() {}

    func lensOutline(_ n: Int, side: Float, grow: Float = 0) -> [V2] {
        let a = lensWidth / 2 + grow, b = lensHeight / 2 + grow
        return (0..<n).map { k in
            let t = Float(k) / Float(n) * 2 * .pi
            let c = cos(t), s = sin(t)
            let u = max(0, -s)               // 0 at the top half, 1 at the bottom
            let x = a * c * (1 - 0.14 * pow(u, 1.5)) - side * 0.0035 * pow(u, 1.2) - side * 0.0012 * max(0, s)
            let y = b * (s > 0 ? pow(s, 0.85) : -pow(-s, 1.08)) * (s > 0 ? 1 : 1)
            return V2(x, y)
        }
    }

    /// Clip a polygon to y >= cut.
    func clipAbove(_ p: [V2], _ cut: Float) -> [V2] {
        var out: [V2] = []
        for i in p.indices {
            let a = p[i], b = p[(i + 1) % p.count]
            let ia = a.y >= cut, ib = b.y >= cut
            if ia { out.append(a) }
            if ia != ib {
                let t = (cut - a.y) / (b.y - a.y)
                out.append(V2(a.x + (b.x - a.x) * t, cut))
            }
        }
        return out
    }

    func smoothPath(_ pts: [V3], per: Int) -> [V3] {
        var out: [V3] = []
        for i in 0..<(pts.count - 1) {
            let p0 = pts[max(0, i - 1)], p1 = pts[i], p2 = pts[i + 1], p3 = pts[min(pts.count - 1, i + 2)]
            for k in 0..<per {
                let t = Float(k) / Float(per), t2 = t * t, t3 = t2 * t
                let c0: V3 = 2 * p1
                let c1: V3 = p2 - p0
                let c2: V3 = 2 * p0 - 5 * p1 + 4 * p2 - p3
                let c3: V3 = 3 * p1 - p0 - 3 * p2 + p3
                out.append(0.5 * (c0 + c1 * t + c2 * t2 + c3 * t3))
            }
        }
        out.append(pts[pts.count - 1])
        return out
    }

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        let cx = lensWidth / 2 + 0.0075          // lens centers at +-cx
        let wireR: Float = 0.00072
        let lodN = [72, 44, 28], sides = [10, 7, 5], per = [5, 3, 2]
        let hingeY: Float = lensHeight * 0.36
        let spread = rng.float(-0.01...0.01)     // slight asymmetry in temple angle (rad)
        var levels: [Model] = []
        for l in 0..<3 {
            var m = Model(name: Self.id)
            let rimProfile = Shape2D.circle(wireR, segments: sides[l])
            for side: Float in [-1, 1] {
                let off = V3(side * cx, 0, 0)
                // Wire rim.
                let rim = lensOutline(lodN[l], side: side, grow: wireR * 0.8).map { V3($0.x, $0.y, 0) + off }
                m.add(Prim.sweep(rimProfile, along: rim, up: V3(0, 0, 1), closedPath: true, material: frame))
                // Lens: light pane and darker upper band, a hair proud of each other.
                let outline = lensOutline(lodN[l], side: side)
                m.add(Prim.extrude(outline, depth: 0.0014, bevel: 0.0002, bevelSegments: 1, material: lensLight),
                      Xform(translation: V3(side * cx, 0, -0.0007)))
                let band = clipAbove(outline, -lensHeight * 0.06)
                m.add(Prim.extrude(band, depth: 0.0016, bevel: 0.00015, bevelSegments: 1, material: lensDark),
                      Xform(translation: V3(side * cx, 0, -0.0008)))
                // Hinge block at the outer upper rim and the temple.
                let hx = side * (cx + lensWidth / 2 + 0.0009), hy = hingeY
                m.add(Prim.roundedBox(V3(0.0032, 0.0042, 0.0045), radius: 0.0008, bevelSegments: l == 0 ? 3 : 1, material: frame),
                      Xform(translation: V3(hx + side * 0.0008, hy, -0.0022)))
                let ang = side * spread
                let hinge = V3(hx + side * 0.0012, hy, -0.0036)
                let bendZ: Float = -0.1, endZ: Float = -0.1355
                let pts: [V3] = [hinge, hinge + V3(side * -0.0009 + ang * 0.02, 0, -0.03), V3(hinge.x - side * 0.0016, hy - 0.001, bendZ),
                                 V3(hinge.x - side * 0.0018, hy - 0.006, bendZ - 0.014), V3(hinge.x - side * 0.002, hy - 0.016, endZ + 0.003),
                                 V3(hinge.x - side * 0.0022, hy - 0.0185, endZ)]
                let path = smoothPath(pts, per: per[l] * 2)
                m.add(Prim.sweep(Shape2D.circle(0.00085, ry: 0.0011, segments: sides[l]), along: path, up: V3(side, 0, 0), material: frame))
                // Acetate sleeve over the last ~45 mm.
                let sl = Array(path.suffix(max(4, path.count * 5 / 12)))
                m.add(Prim.sweep(Shape2D.circle(0.00145, ry: 0.0021, segments: sides[l] + 2), along: sl, up: V3(side, 0, 0),
                                 scales: sl.indices.map { i in i == 0 ? 0.8 : (i < 3 ? 0.95 : 1.0) }, material: sleeve))
                // Nose pad on a wire arm from the lower inner rim.
                if l < 2 {
                    let rimIn = V3(side * (cx - lensWidth * 0.42), -0.004, 0)
                    let pad = V3(side * 0.0098, -0.0095, -0.0075)
                    let arm = smoothPath([rimIn, V3(side * 0.0125, -0.0075, -0.0025), pad], per: per[l] * 2)
                    m.add(Prim.sweep(Shape2D.circle(0.00045, segments: 6), along: arm, up: V3(0, 0, 1), material: frame))
                    var padS = Prim.superellipsoid(V3(0.0028, 0.0105, 0.0058), exponent: 2.6, subdivisions: l == 0 ? 10 : 5, material: "plastic.translucent")
                    padS.deform { p in p }
                    let tilt = simd_quatf(angle: side * -0.35, axis: V3(0, 0, 1)) * simd_quatf(angle: side * 0.45, axis: V3(0, 1, 0))
                    m.add(padS, Xform(translation: pad + V3(side * 0.0006, -0.0006, -0.0006), rotation: tilt))
                }
            }
            // Double bridge: brow bar across the top and lower nose bridge.
            let bar: [V3] = [V3(-cx - lensWidth * 0.34, lensHeight * 0.50 + 0.0003, 0), V3(-cx + 0.0, lensHeight * 0.5 + 0.0012, 0),
                             V3(-0.0075, lensHeight * 0.5 + 0.0042, 0.0006), V3(0, lensHeight * 0.5 + 0.0048, 0.0014),
                             V3(0.0075, lensHeight * 0.5 + 0.0042, 0.0006), V3(cx, lensHeight * 0.5 + 0.0012, 0), V3(cx + lensWidth * 0.34, lensHeight * 0.5 + 0.0003, 0)]
            m.add(Prim.sweep(Shape2D.circle(0.00092, segments: sides[l]), along: smoothPath(bar, per: per[l] * 2), up: V3(0, 0, 1), material: frame))
            let low: [V3] = [V3(-cx + lensWidth * 0.46, 0.0075, 0), V3(-0.005, 0.0105, 0.003), V3(0, 0.0115, 0.0045), V3(0.005, 0.0105, 0.003), V3(cx - lensWidth * 0.46, 0.0075, 0)]
            m.add(Prim.sweep(Shape2D.circle(0.0008, segments: sides[l]), along: smoothPath(low, per: per[l] * 2), up: V3(0, 0, 1), material: frame))
            // Short joins from brow bar to rims at the nose side.
            if l < 2 {
                for side: Float in [-1, 1] {
                    let j = [V3(side * 0.0075, lensHeight * 0.5 + 0.0042, 0.0006), V3(side * 0.0092, lensHeight * 0.5 - 0.0008, 0.0001)]
                    m.add(Prim.sweep(Shape2D.circle(0.0007, segments: 6), along: j, up: V3(0, 0, 1), material: frame))
                }
            }
            let b = m.bounds
            m = m.transformed(Xform(translation: V3(-(b.min.x + b.max.x) / 2, -b.min.y, 0)))
            levels.append(m)
        }
        return LODModel(levels: levels, switchDistances: [0.9, 2.5])
    }
}
