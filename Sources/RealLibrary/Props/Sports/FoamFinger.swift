import simd
import Foundation

/// Stadium foam finger, 45 cm tall: a soft red EVA-foam mitt with one tall pointing index finger, three curled fingers
/// wrapped over the front, a side thumb and a hollow white cuff with two printed blue bands. Front (curled fingers) faces +Z,
/// thumb on +X, cuff opening at y = 0, centered on X/Z.
public struct FoamFinger: RealAsset {
    public static let id = "foam-finger"
    public static let summary = "Foam finger, 45 cm: red foam mitt, tall pointing index, curled fingers, thumb, white cuff with blue printed bands."
    public static let tags = ["prop", "sports", "handheld"]
    public static let budget = 15_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 32, elevation: 12, distance: 1.3, studio: true)

    /// Mitt and fingers foam.
    public var foam: MaterialKey = "foam.eva:E0142A"
    /// Cuff foam.
    public var cuff: MaterialKey = "foam.eva:F4F2EC"
    /// Printed cuff bands.
    public var stripe: MaterialKey = "foam.eva:1535B8"
    public init() {}

    /// Tube along `pts` closed at the far end by a hemispherical cap.
    private func capped(_ pts: [V3], radii: [Float], sides: Int, rings: Int, material: MaterialKey) -> Surface {
        var p = pts, r = radii
        let t = simd_normalize(pts[pts.count - 1] - pts[pts.count - 2]), end = pts[pts.count - 1], e = radii[radii.count - 1]
        for k in 1...rings {
            let a = Float(k) / Float(rings) * (.pi / 2)
            p.append(end + t * (e * sin(a))); r.append(max(0.0006, e * cos(a)))
        }
        return Prim.tube(p, radii: r, sides: sides, seamTile: 0.1, material: material)
    }

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        _ = rng.float()
        let sIdx = [64, 36, 18], sCurl = [44, 26, 14], sub = [12, 8, 5], cap = [4, 3, 2], per = [2, 1, 1]
        var levels: [Model] = []
        for l in 0..<3 {
            var m = Model(name: Self.id)
            let flat = simd_quatf(degrees: 90, axis: V3(1, 0, 0))
            // Hollow cuff (open at the bottom), rolled rim, two printed bands.
            let cp: [V2] = [V2(0.0470, 0.060), V2(0.0472, 0.012), V2(0.0486, 0.003), V2(0.0522, 0.0), V2(0.0556, 0.003), V2(0.0566, 0.015),
                            V2(0.0566, 0.068), V2(0.0548, 0.0765), V2(0.0400, 0.0790), V2(0, 0.0790)]
            m.add(Prim.lathe(Profile.smooth(cp, per: l == 0 ? 3 : 1), segments: l == 0 ? 64 : 40, seamTile: 0.1, material: cuff), Xform.identity)
            for y: Float in [0.030, 0.054] {
                m.add(Prim.torus(major: 0.0567, minor: 0.0012, segments: l == 0 ? 64 : 40, sides: 8, minorY: 0.0085, material: stripe), Xform(translation: V3(0, y, 0)))
            }
            // Mitt body: soft rounded block.
            m.add(Prim.superellipsoid(V3(0.200, 0.172, 0.118), exponent: 3.0, subdivisions: sub[l], material: foam), Xform(translation: V3(0, 0.152, 0)))
            // Pointing index finger on the thumb side.
            let ix: Float = 0.0675
            let ip = catmull([V3(ix, 0.19, 0), V3(ix, 0.26, 0.002), V3(ix, 0.34, 0.004), V3(ix, 0.418, 0.004)], per: per[l])
            let ir = ip.indices.map { k -> Float in 0.0315 - 0.0052 * smoothstep(Float(k) / Float(ip.count - 1)) }
            m.add(capped(ip, radii: ir, sides: sIdx[l], rings: cap[l], material: foam))
            // Three curled fingers draped over the front.
            for x: Float in [-0.0675, -0.0225, 0.0225] {
                let cpth = catmull([V3(x, 0.19, 0), V3(x, 0.24, 0), V3(x, 0.268, 0.02), V3(x, 0.276, 0.048), V3(x, 0.264, 0.075),
                                    V3(x, 0.238, 0.092), V3(x, 0.205, 0.097), V3(x, 0.178, 0.092)], per: per[l])
                let cr = cpth.indices.map { k -> Float in 0.0235 - 0.0020 * smoothstep(Float(k) / Float(cpth.count - 1)) }
                m.add(capped(cpth, radii: cr, sides: sCurl[l], rings: cap[l], material: foam))
            }
            // Thumb out to the side, tipped forward.
            let tp = catmull([V3(0.075, 0.135, 0.01), V3(0.112, 0.150, 0.030), V3(0.137, 0.176, 0.050), V3(0.147, 0.208, 0.062)], per: per[l])
            let tr = tp.indices.map { k -> Float in 0.0285 - 0.004 * smoothstep(Float(k) / Float(tp.count - 1)) }
            m.add(capped(tp, radii: tr, sides: sCurl[l], rings: cap[l], material: foam))
            _ = flat
            let b = m.bounds
            m = m.transformed(Xform(translation: V3(0, -b.min.y, 0)))
            levels.append(m)
        }
        return LODModel(levels: levels, switchDistances: [1.0, 3.5])
    }

    private func smoothstep(_ t: Float) -> Float { t * t * (3 - 2 * t) }
}
