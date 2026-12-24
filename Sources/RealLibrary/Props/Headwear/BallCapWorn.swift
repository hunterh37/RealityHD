import simd
import Foundation

/// Six-panel structured baseball cap in its worn pose: front +Z, +Y up, origin at the centre of the head opening
/// on the rim plane. Opening 0.19 x 0.16 m, crown 0.105 m, curved bill projecting 7 cm past the crown front with a
/// downward curve, covered top button, six stitched eyelets, panel seams, cotton sweatband.
public struct BallCapWorn: RealAsset {
    public static let id = "ball-cap-worn"
    public static let summary = "Six-panel structured baseball cap in worn pose: cotton twill, curved bill, top button, eyelets, seam stitching, sweatband."
    public static let tags = ["prop", "headwear", "worn", "fabric", "sports"]
    public static let budget = 12500
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 40, elevation: 20, distance: 0.8, ground: false, studio: true)

    /// Twill colour (sRGB hex).
    public var color: UInt32 = 0x1F3358
    public init() {}

    public func build(seed: UInt64) -> LODModel {
        LODModel(levels: [model(lod: 0), model(lod: 1)], switchDistances: [4])
    }

    func model(lod: Int) -> Model {
        let twill = MaterialKey("fabric.canvas:" + String(format: "%06X", color))
        let liner: MaterialKey = "fabric.canvas", black: MaterialKey = "plastic.black"
        let ax: Float = 0.0855, az: Float = 0.099, H: Float = 0.105
        let N = lod == 0 ? 64 : 32
        var m = Model(name: Self.id)
        func sm(_ e0: Float, _ e1: Float, _ x: Float) -> Float { let t = max(0, min(1, (x - e0) / (e1 - e0))); return t * t * (3 - 2 * t) }
        /// Crown point. a = 0 is +X, front is +Z (a = 3pi/2). Front panels stand a little taller, the crown leans back.
        func crown(_ rf: Float, _ y0: Float, _ a: Float, inset: Float = 0) -> V3 {
            let z0 = -(az - inset) * rf * sin(a)
            let front = sm(-0.02, 0.09, z0)
            let t = y0 / H
            return V3((ax - inset) * rf * cos(a), y0 + 0.006 * front * t, z0 - 0.012 * t * t)
        }
        let phiMax: Float = 1.554
        let rows = lod == 0 ? 16 : 8
        func rfOf(_ phi: Float) -> Float { pow(cos(phi), 0.62) }
        func yOf(_ phi: Float) -> Float { H * pow(sin(phi), 0.85) }
        let phis = (0...rows).map { phiMax * sin(Float($0) / Float(rows) * .pi / 2) }
        func ring(_ phi: Float, inset: Float) -> [V3] {
            let y = yOf(phi) - (inset > 0 ? 0.0025 * yOf(phi) / H : 0)
            return (0..<N).map { crown(rfOf(phi), y, 2 * .pi * Float($0) / Float(N), inset: inset) }
        }
        m.add(Prim.loft(phis.map { ring($0, inset: 0) }, capEnd: true, material: twill))
        m.add(Prim.loft(phis.reversed().map { ring($0, inset: 0.0025) }, capStart: true, material: liner))
        // Sweatband, showing below the rim.
        let sweat = (0..<N).map { crown(1, 0.012, 2 * .pi * Float($0) / Float(N), inset: 0.0032) }
        m.add(Prim.sweep(Shape2D.roundedRect(0.03, 0.0018, radius: 0.0007, segments: 1), along: sweat, up: .up, closedPath: true, material: liner))

        // Panel seams: six meridians from the front centre, each a double row of stitching.
        func outward(_ p: V3) -> V3 { simd_normalize(p - V3(0, 0.03, -0.006)) }
        if lod == 0 {
            let seamSteps = 16
            for k in 0..<6 {
                let aSeam = 1.5 * .pi + Float(k) * .pi / 3
                for side: Float in [-1, 1] {
                    let pts = (0...seamSteps).map { i -> V3 in
                        let phi = 0.03 + (phiMax * 0.965 - 0.03) * Float(i) / Float(seamSteps)
                        let da = side * 0.0026 / (ax * rfOf(phi) + 0.01)
                        let p = crown(rfOf(phi), yOf(phi), aSeam + da)
                        return p + outward(p) * 0.0005
                    }
                    m.add(Prim.tube(pts, radii: pts.map { _ in 0.0006 }, sides: 4, seamTile: 0.02, material: twill, capEnd: true))
                }
            }
        }
        // Eyelets: one per panel, high on the crown.
        let phiE: Float = 1.28
        for k in 0..<6 {
            let a = 1.5 * .pi + Float(k) * .pi / 3 + .pi / 6
            let p = crown(rfOf(phiE), yOf(phiE), a)
            let dP = crown(rfOf(phiE + 0.02), yOf(phiE + 0.02), a) - p, dA = crown(rfOf(phiE), yOf(phiE), a + 0.02) - p
            var n = simd_normalize(simd_cross(dP, dA))
            if simd_dot(n, outward(p)) < 0 { n = -n }
            m.add(Prim.torus(major: 0.0028, minor: 0.0009, segments: lod == 0 ? 20 : 10, sides: 6, material: twill),
                  Xform(translation: p + n * 0.0004, rotation: facing(n)))
            m.add(Prim.cylinder(radius: 0.0029, height: 0.0008, bevel: 0.0002, segments: lod == 0 ? 14 : 8, material: black),
                  Xform(translation: p - n * 0.0006, rotation: facing(n)))
        }
        // Top button, covered in the same twill.
        let apexRing = ring(phis[rows], inset: 0)
        let apex = apexRing.reduce(V3.zero, +) / Float(N)
        m.add(Prim.lathe([V2(0.0108, 0), V2(0.0108, 0.0018), V2(0.0098, 0.0046), V2(0.0072, 0.0065), V2(0.0036, 0.0074), V2(0.0001, 0.0076)],
                         segments: lod == 0 ? 32 : 16, seamTile: 0.05, material: twill),
              Xform(translation: apex - V3(0, 0.0012, 0)))

        // Bill: base follows the crown front curve, projects 7 cm past the crown, curves down at the edges and the tip.
        let th: Float = 0.0036
        var bill = Prim.superellipsoid(V3(2, th, 1), exponent: 4, subdivisions: lod == 0 ? 12 : 6, material: twill)
        bill.deform { p in
            let u = max(-1, min(1, p.x)), t = max(0, min(1, p.z + 0.5))
            let x = u * (0.075 + 0.02 * pow(t, 1.5))
            let xb = u * 0.075
            let zb = az * sqrt(max(0, 1 - pow(xb / ax, 2))) - 0.01
            let z = zb + t * 0.08 * (1 - 0.4 * u * u)
            let y = 0.002 - 0.011 * u * u * (0.3 + 0.7 * t) - 0.011 * pow(t, 1.6) + p.y
            return V3(x, y, z)
        }
        m.add(bill)
        return m
    }
}
