import simd
import Foundation

/// 1980s stereo boombox, 50 cm wide, 20 cm tall, 16 cm deep: black ABS body, two chrome-ringed speaker pods with paper cones,
/// dust caps and rubber surrounds, a center deck with tuner dial, smoked cassette door, piano-key transport buttons, two knobs,
/// a carry handle with rubber grip and a telescoping antenna. Front faces +Z, centered on X/Z, y = 0 at the feet.
public struct Boombox: RealAsset {
    public static let id = "boombox"
    public static let summary = "Boombox, 50 cm: black body, two chrome speaker pods with cones, cassette door, dial, knobs, handle, antenna."
    public static let tags = ["prop", "audio", "handheld", "electronics"]
    public static let budget = 15_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 28, elevation: 16, distance: 1.7, studio: true)

    /// Body plastic, chrome trim, cone paper, rubber, smoked window.
    public var body: MaterialKey = "plastic.gloss:121214"
    public var trim: MaterialKey = "metal.chrome"
    public var cone: MaterialKey = "plastic.matte:26262A"
    public var rubber: MaterialKey = "plastic.matte:0C0C0D"
    public var window: MaterialKey = "glass.clear"
    /// Body size (m): width, height, depth.
    public var width: Float = 0.50
    public var height: Float = 0.20
    public var depth: Float = 0.16
    public init() {}

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        _ = rng.float()
        let seg = [32, 20, 12], bev = [2, 1, 1], sm = [1, 1, 1]
        let W = width, H = height, D = depth
        let fz = D / 2
        let foot: Float = 0.008
        var levels: [Model] = []
        for l in 0..<3 {
            var m = Model(name: Self.id)
            let up = V3(0, foot, 0)
            m.add(Prim.roundedBox(V3(W, H, D), radius: 0.014, bevelSegments: bev[l], material: body), Xform(translation: up + V3(0, H / 2, 0)))
            // Feet.
            for sx: Float in [-1, 1] { for sz: Float in [-1, 1] {
                m.add(Prim.cylinder(radius: 0.014, height: foot, bevel: 0.002, segments: seg[l] / 2, bevelSegments: bev[l], material: rubber),
                      Xform(translation: V3(sx * (W / 2 - 0.04), 0, sz * (D / 2 - 0.03))))
            } }
            // Speaker pods: chrome bezel cup, rubber surround, paper cone, dust cap. Built along +Y, rotated onto +Z.
            let flat = simd_quatf(degrees: 90, axis: V3(1, 0, 0))
            for sx: Float in [-1, 1] {
                let c = V3(sx * 0.163, foot + 0.098, fz)
                let bezel: [V2] = [V2(0.0800, 0), V2(0.0792, 0.0120), V2(0.0770, 0.0180), V2(0.0735, 0.0204), V2(0.0705, 0.0190), V2(0.0690, 0.0140), V2(0.0688, 0.0060), V2(0.0600, 0.0030), V2(0, 0.0030)]
                m.add(Prim.lathe(Profile.smooth(bezel, per: sm[l] + 1), segments: seg[l], seamTile: 0.1, material: trim), Xform(translation: c, rotation: flat))
                // Surround (half-roll), then the cone: rim at r 0.060 down to the voice coil, dust cap dome.
                m.add(Prim.torus(major: 0.0630, minor: 0.0042, segments: seg[l], sides: l == 0 ? 12 : 6, minorY: 0.0030, material: rubber),
                      Xform(translation: c + V3(0, 0, 0.0145), rotation: flat))
                let cp: [V2] = [V2(0.0600, 0.0142), V2(0.0540, 0.0128), V2(0.0430, 0.0100), V2(0.0320, 0.0070), V2(0.0235, 0.0050),
                                V2(0.0215, 0.0053), V2(0.0200, 0.0075), V2(0.0150, 0.0110), V2(0.0075, 0.0128), V2(0, 0.0132)]
                m.add(Prim.lathe(Profile.smooth(cp, per: sm[l]), segments: seg[l], seamTile: 0.1, material: cone), Xform(translation: c, rotation: flat))
                // Concentric cone ribs (paper corrugation).
                if l < 2 {
                    for k in 0..<2 {
                        let rr = 0.052 - Float(k) * 0.0115, hh = 0.0142 - (0.060 - rr) * 0.2
                        m.add(Prim.torus(major: rr, minor: 0.0006, segments: seg[l], sides: 4, material: cone),
                              Xform(translation: c + V3(0, 0, hh + 0.0004), rotation: flat))
                    }
                }
            }
            // Center deck. Dial window, cassette door, transport keys, knobs.
            let dz = fz + 0.0006
            let yBase = foot
            m.add(Prim.roundedBox(V3(0.168, 0.170, 0.004), radius: 0.0015, bevelSegments: 1, material: "plastic.matte:1C1C1F"), Xform(translation: V3(0, yBase + 0.098, dz + 0.0005)))
            m.add(Prim.roundedBox(V3(0.100, 0.020, 0.004), radius: 0.002, bevelSegments: bev[l], material: window), Xform(translation: V3(0, yBase + 0.178, dz + 0.0030)))
            m.add(Prim.roundedBox(V3(0.0016, 0.016, 0.0016), radius: 0.0004, bevelSegments: 1, material: "metal.painted:E23A24"), Xform(translation: V3(0.012, yBase + 0.178, dz + 0.0056)))
            m.add(Prim.roundedBox(V3(0.140, 0.074, 0.004), radius: 0.003, bevelSegments: bev[l], material: trim), Xform(translation: V3(0, yBase + 0.118, dz + 0.0030)))
            m.add(Prim.roundedBox(V3(0.128, 0.062, 0.004), radius: 0.002, bevelSegments: bev[l], material: window), Xform(translation: V3(0, yBase + 0.118, dz + 0.0042)))
            if l < 2 {
                // Tape hubs behind the window.
                for sx: Float in [-1, 1] {
                    m.add(Prim.cylinder(radius: 0.011, height: 0.0016, bevel: 0.0004, segments: seg[l] / 2, bevelSegments: 1, material: "plastic.matte:E8E4DA"),
                          Xform(translation: V3(sx * 0.030, yBase + 0.118, dz + 0.0058), rotation: flat))
                }
            }
            for i in 0..<6 {
                let x = (Float(i) - 2.5) * 0.0235
                let col = i == 2 ? "metal.painted:C9202A" : "plastic.matte:2B2B30"
                m.add(Prim.roundedBox(V3(0.0205, 0.026, 0.012), radius: 0.0025, bevelSegments: 1, material: MaterialKey(col)),
                      Xform(translation: V3(x, yBase + 0.044, dz + 0.0045)))
                m.add(Prim.roundedBox(V3(0.0140, 0.0016, 0.0010), radius: 0.0004, bevelSegments: 1, material: trim),
                      Xform(translation: V3(x, yBase + 0.048, dz + 0.0108)))
            }
            for sx: Float in [-1, 1] {
                let kn: [V2] = [V2(0, 0), V2(0.0098, 0), V2(0.0100, 0.0020), V2(0.0092, 0.0090), V2(0.0078, 0.0112), V2(0.0050, 0.0120), V2(0, 0.0121)]
                m.add(Prim.lathe(Profile.smooth(kn, per: sm[l]), segments: seg[l] / 2 + 8, seamTile: 0.04, material: trim),
                      Xform(translation: V3(sx * 0.0715, yBase + 0.178, dz + 0.0025), rotation: flat))
            }
            // Handle: arched bar over the top, rubber grip across the middle.
            let top = foot + H
            let hp = catmull([V3(-0.185, top - 0.012, 0), V3(-0.185, top + 0.020, 0), V3(-0.150, top + 0.052, 0), V3(-0.080, top + 0.060, 0),
                              V3(0.080, top + 0.060, 0), V3(0.150, top + 0.052, 0), V3(0.185, top + 0.020, 0), V3(0.185, top - 0.012, 0)], per: l == 0 ? 8 : 4)
            m.add(Prim.sweep(Shape2D.roundedRect(0.016, 0.012, radius: 0.005, segments: 3), along: hp, up: V3(0, 0, 1), caps: true, material: trim))
            let gp = hp.filter { abs($0.x) < 0.095 && $0.y > top + 0.05 }
            if gp.count >= 2 {
                m.add(Prim.sweep(Shape2D.roundedRect(0.021, 0.016, radius: 0.007, segments: 3), along: [V3(-0.095, gp[0].y, 0)] + gp + [V3(0.095, gp[0].y, 0)], up: V3(0, 0, 1), caps: true, material: rubber))
            }
            // Telescoping antenna: five stepped sections from a hinge ball at the rear right corner.
            let a0 = V3(0.212, top + 0.002, -0.050)
            let dir = simd_normalize(V3(0.28, 0.95, -0.12))
            m.add(Prim.cylinder(radius: 0.0065, height: 0.008, bevel: 0.002, segments: seg[l] / 2, bevelSegments: bev[l], material: rubber), Xform(translation: a0 - V3(0, 0.004, 0)))
            var p = a0 + dir * 0.006
            let radii: [Float] = [0.0040, 0.0033, 0.0027, 0.0021, 0.0016], lens: [Float] = [0.055, 0.055, 0.055, 0.050, 0.045]
            for i in 0..<5 {
                let q = p + dir * lens[i]
                m.add(Prim.tube([p, q], radii: [radii[i], radii[i]], sides: [14, 10, 6][l], seamTile: 0.05, material: trim))
                m.add(Prim.tube([q - dir * 0.0, q + dir * 0.004], radii: [radii[i] + 0.0006, radii[i] + 0.0006], sides: [14, 10, 6][l], seamTile: 0.05, material: trim))
                p = q
            }
            // Tip ball.
            var ball: [V2] = []
            for k in 0...(l == 0 ? 12 : 6) {
                let a = -Float.pi / 2 + Float.pi * Float(k) / Float(l == 0 ? 12 : 6)
                ball.append(V2(max(0, cos(a)) * 0.0042, 0.0042 + sin(a) * 0.0042))
            }
            let ax = simd_normalize(simd_cross(V3(0, 1, 0), dir))
            let ang = acos(max(-1, min(1, simd_dot(V3(0, 1, 0), dir))))
            m.add(Prim.lathe(ball, segments: seg[l] / 2, seamTile: 0.04, material: trim), Xform(translation: p + dir * 0.004, rotation: simd_quatf(angle: ang, axis: ax)))
            groundAO(&m, height: 0.02, floor: 0.65)
            let b = m.bounds
            m = m.transformed(Xform(translation: V3(0, -b.min.y, 0)))
            levels.append(m)
        }
        return LODModel(levels: levels, switchDistances: [1.2, 4.0])
    }
}
