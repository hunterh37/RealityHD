import simd
import Foundation

/// Party blower (horn), 21 cm long unrolled and about 3 cm tall at the curl. Standing as held: the mouthpiece lip is at the
/// origin and the tube runs forward along +Z, curling up toward +Y at the tip; centered on X, y = 0 at the lowest point.
/// Glossy mouthpiece with a flared lip, a foil joint band, and a tapered striped paper tube that relaxes into a
/// clothoid curl at the end, closed with a rounded tip.
public struct PartyBlower: RealAsset {
    public static let id = "party-blower"
    public static let summary = "Party blower, 21 cm long: glossy mouthpiece, foil joint band and a tapered red and cream striped paper tube curling at the tip."
    public static let tags = ["prop", "paper", "plastic", "handheld", "decor"]
    public static let budget = 12_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 40, elevation: 22, distance: 1.35, studio: true)

    /// Stripe colors.
    public var stripeA: UInt32 = 0xD8283A
    public var stripeB: UInt32 = 0xF4EEDC
    /// Mouthpiece color.
    public var mouthpiece: UInt32 = 0xF2B21E
    /// Paper tube length (m) and where the curl begins (fraction of the length).
    public var tubeLength: Float = 0.17
    public var curlStart: Float = 0.38
    public init() {}

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        let sides = [28, 16, 10], perStripe = [4, 2, 1], mouthSeg = [40, 24, 14]
        let mouthLen: Float = 0.036
        let curl = rng.vary(1, 0.06)
        var levels: [Model] = []
        for l in 0..<3 {
            var m = Model(name: Self.id)
            // Mouthpiece: flared lip at z = 0, narrowing to the paper joint (lathe built along +Y, laid onto +Z).
            var prof: [V2] = [V2(0, 0)]
            for k in 0...6 {
                let t = Float(k) / 6
                prof.append(V2(0.0058 + 0.0017 * pow(1 - t, 3), 0.0004 + 0.011 * t))
            }
            prof.append(V2(0.0062, mouthLen))
            prof.append(V2(0.0045, mouthLen))
            prof.append(V2(0.0045, 0.0012))   // inner wall
            prof.append(V2(0.0047, 0.0003))
            prof.append(V2(0.0, 0.0001))
            let lip = Prim.lathe(Array(prof.dropLast(2)) + [V2(0.0058, 0.0001)], segments: mouthSeg[l], seamTile: 0.05, material: "plastic.gloss:" + String(mouthpiece, radix: 16, uppercase: true))
            m.add(lip, Xform(rotation: simd_quatf(angle: .pi / 2, axis: V3(1, 0, 0))))
            // Foil band over the joint.
            m.add(Prim.cylinder(radius: 0.0074, height: 0.0065, bevel: 0.0007, segments: mouthSeg[l], bevelSegments: 2, material: "metal.aluminum-brushed"),
                  Xform(translation: V3(0, 0, mouthLen - 0.002), rotation: simd_quatf(angle: .pi / 2, axis: V3(1, 0, 0))))
            // Clothoid centerline: straight, then curvature ramps with arc length.
            let L = tubeLength, s0 = L * curlStart
            let kRamp = 2 * 6.6 * curl / ((L - s0) * (L - s0))
            let stripeLen: Float = 0.0065
            let n = Int(L / stripeLen)
            var pos = V3(0, 0, mouthLen + 0.0035)
            var s: Float = 0
            let ds = stripeLen / Float(perStripe[l])
            func heading(_ s: Float) -> Float { s > s0 ? 0.5 * kRamp * (s - s0) * (s - s0) : 0 }
            func radius(_ s: Float) -> Float { 0.0075 - 0.0038 * (s / L) }
            for i in 0..<n {
                var path = [pos], radii = [radius(s)]
                for _ in 0..<perStripe[l] {
                    let ph = heading(s + ds / 2)
                    pos += V3(0, sin(ph), cos(ph)) * ds
                    s += ds
                    path.append(pos); radii.append(radius(s))
                }
                // Stripes overlap the next by a hair so no gap opens on the outside of the curl.
                let ph = heading(s)
                path.append(pos + V3(0, sin(ph), cos(ph)) * 0.0003); radii.append(radius(s + 0.0003))
                let col = String(i % 2 == 0 ? stripeA : stripeB, radix: 16, uppercase: true)
                m.add(Prim.tube(path, radii: radii, sides: sides[l], seamTile: 0.04, material: "paper.sheet:" + col, capEnd: i == n - 1))
            }
            // Rounded tip bead.
            let hd = heading(s)
            m.add(Prim.superellipsoid(V3(1, 1, 1) * (radius(s) * 2.05), exponent: 2, subdivisions: l == 0 ? 8 : 4, material: "paper.sheet:" + String(stripeA, radix: 16, uppercase: true)),
                  Xform(translation: pos + V3(0, sin(hd), cos(hd)) * 0.0005))
            let b = m.bounds
            m = m.transformed(Xform(translation: V3(-(b.min.x + b.max.x) / 2, -b.min.y, 0)))
            levels.append(m)
        }
        return LODModel(levels: levels, switchDistances: [0.6, 1.8])
    }
}
