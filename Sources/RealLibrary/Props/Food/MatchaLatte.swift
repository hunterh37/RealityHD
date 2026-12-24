import simd
import Foundation

/// Iced matcha latte in a clear plastic cup with a domed lid and a green straw, about 17 cm to the straw tip.
/// Tapered 12.5 cm cup (6 cm base, 9 cm mouth), green milk with a pale foam cap, four ice cubes at the top and a
/// straw leaning through the lid. 64 radial segments. y = 0 at the cup base, centered on X and Z.
public struct MatchaLatte: RealAsset {
    public static let id = "matcha-latte"
    public static let summary = "Iced matcha latte, 17 cm tall: clear tapered plastic cup with domed lid and green straw, green milk, foam top and ice cubes."
    public static let tags = ["prop", "food", "handheld", "plastic", "glass"]
    public static let budget = 14_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 28, elevation: 14, distance: 1.3, studio: true)

    public var cup: MaterialKey = "plastic.cup-clear"
    public var milk: MaterialKey = "food.matcha-milk"
    public var foam: MaterialKey = "food.matcha-foam"
    public var ice: MaterialKey = "ice.clear"
    public var straw: MaterialKey = "plastic.gloss:9CC78A"
    public init() {}

    static let cupH: Float = 0.125, rBase: Float = 0.030, rTop: Float = 0.046, wall: Float = 0.0013
    static func R(_ y: Float) -> Float { rBase + (rTop - rBase) * y / cupH }

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        let wall = Self.wall
        let sd = UInt32(truncatingIfNeeded: seed)
        let seg = [64, 40, 24], rows = [1, 1, 1]
        let fill: Float = 0.103
        let iceSpots: [(V3, Float, Float)] = [(V3(0.014, 0.102, 0.010), 0.028, 0.5), (V3(-0.016, 0.106, 0.004), 0.027, 1.4),
                                              (V3(0.002, 0.099, -0.020), 0.029, 2.2), (V3(-0.002, 0.104, 0.020), 0.026, 0.9)]
        _ = rows
        var levels: [Model] = []
        for l in 0..<3 {
            var m = Model(name: Self.id)
            // Cup: base, outer wall, rim, inner wall.
            let n = [14, 8, 5][l]
            var prof: [V2] = [V2(0, 0), V2(Self.rBase - 0.004, 0), V2(Self.rBase - 0.0025, 0.0008), V2(Self.R(0.003), 0.003)]
            for k in 1...n { let y = 0.003 + (Self.cupH - 0.003) * Float(k) / Float(n); prof.append(V2(Self.R(y), y)) }
            prof.append(V2(Self.rTop + 0.0004, Self.cupH + 0.0006))
            prof.append(V2(Self.rTop - wall + 0.0004, Self.cupH + 0.0006))
            for k in stride(from: n, through: 0, by: -1) { let y = 0.0045 + (Self.cupH - 0.0045) * Float(k) / Float(n); prof.append(V2(Self.R(y) - wall, y)) }
            prof.append(V2(0, 0.0045))
            m.add(Prim.lathe(prof, segments: seg[l], seamTile: 0.1, material: cup))
            // Milk body.
            let rm: (Float) -> Float = { Self.R($0) - wall - 0.0003 }
            var mp: [V2] = [V2(0, 0.0046), V2(rm(0.0046), 0.0046)]
            let top = fill - 0.009
            for k in 1...n { let y = 0.0046 + (top - 0.0046) * Float(k) / Float(n); mp.append(V2(rm(y), y)) }
            mp.append(V2(rm(top) * 0.5, top)); mp.append(V2(0, top))
            m.add(Prim.lathe(mp, segments: seg[l], seamTile: 0.1, material: milk))
            // Foam cap: wall band and a domed, noisy top.
            var fp: [V2] = [V2(0, top - 0.001), V2(rm(top) , top - 0.001)]
            fp.append(V2(rm(fill - 0.004) + 0.0002, fill - 0.004)); fp.append(V2(rm(fill) , fill))
            let rf = rm(fill)
            for k in 1...(l == 0 ? 12 : 5) { let t = Float(k) / Float(l == 0 ? 12 : 5); fp.append(V2(rf * (1 - t), fill + 0.0035 * sin(t * .pi / 2) + 0.0006 * t)) }
            var foamS = Prim.lathe(fp, segments: seg[l], seamTile: 0.1, material: foam)
            if l == 0 { foamS.displace { p, nn in nn.y > 0.3 ? RecipeMesh.noise(p, 140, seed: sd) * 0.0014 + RecipeMesh.noise(p, 400, seed: sd &+ 3) * 0.0004 : 0 } }
            m.add(foamS)
            // Ice cubes.
            for (pos, sz, rot) in iceSpots {
                let r = simd_quatf(angle: rot, axis: simd_normalize(V3(0.4, 1, 0.3))) * simd_quatf(angle: rot * 0.4, axis: V3(1, 0, 0))
                m.add(Prim.superellipsoid(V3(repeating: sz), exponent: 4.6, subdivisions: [7, 4, 3][l], material: ice), Xform(translation: pos, rotation: r))
            }
            // Lid: rim lip, shoulder and dome with a straw collar.
            let lt = Self.cupH
            var lp: [V2] = [V2(Self.rTop - wall * 3, lt - 0.0045), V2(Self.rTop + 0.0028, lt - 0.0045), V2(Self.rTop + 0.0036, lt - 0.002),
                            V2(Self.rTop + 0.003, lt + 0.0022), V2(Self.rTop - 0.0009, lt + 0.0028), V2(Self.rTop - 0.0035, lt + 0.0014)]
            let dn = [12, 7, 4][l]
            for k in 1...dn { let t = Float(k) / Float(dn); let a = t * .pi / 2
                lp.append(V2((Self.rTop - 0.005) * cos(a) * (1 - 0.1 * t) + 0.0045 * (1 - t), lt + 0.0028 + 0.0195 * sin(a) )) }
            lp.append(V2(0.0, lt + 0.0223))
            m.add(Prim.lathe(lp, segments: seg[l], seamTile: 0.1, material: cup))
            // Straw: slight lean from the cup bottom through the lid.
            let lean = rng.float(0.05...0.09)
            let sp = (0...6).map { k -> V3 in
                let t = Float(k) / 6
                let y = 0.006 + (0.170 - 0.006) * t
                return V3(-0.010 + 0.020 * t + lean * 0.01, y, 0.004 * t - 0.004)
            }
            m.add(Prim.sweep(Shape2D.circle(0.0030, segments: [20, 12, 8][l]), along: sp, up: V3(0, 0, 1), material: straw))
            let b = m.bounds
            m = m.transformed(Xform(translation: V3(0, -b.min.y, 0)))
            levels.append(m)
        }
        return LODModel(levels: levels, switchDistances: [0.7, 2.0])
    }
}
