import simd
import Foundation

/// Movie-theater popcorn tub, 26 cm tall: a tapered paper tub (13 cm base, 19 cm mouth) printed with 20 red and white
/// stripes, a rolled rim and a folded base, heaped with popcorn. Opening faces +Y, base on y = 0, centered on X/Z.
public struct PopcornBucket: RealAsset {
    public static let id = "popcorn-bucket"
    public static let summary = "Striped paper popcorn tub, 26 cm: tapered 20-stripe wall, rolled rim, heap of popcorn."
    public static let tags = ["prop", "paper", "food", "handheld"]
    public static let budget = 15_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 28, elevation: 24, distance: 0.9, studio: true)

    /// Stripe and body paper colors.
    public var red: MaterialKey = "paper.sheet:D8232A"
    public var white: MaterialKey = "paper.sheet:F6F1E6"
    /// Popcorn flesh and butter-browned kernel hulls.
    public var flesh: MaterialKey = "food.bread-toast:F3E3B4"
    public var toasted: MaterialKey = "food.bread-toast:D9A648"
    /// Tub height, base radius and mouth radius (m).
    public var height: Float = 0.24
    public var baseRadius: Float = 0.062
    public var mouthRadius: Float = 0.098
    public init() {}

    /// Wall radius at height `y`, with a slight belly.
    private func wallR(_ y: Float) -> Float {
        let t = y / height
        return baseRadius + (mouthRadius - baseRadius) * t + 0.004 * sin(t * .pi)
    }

    /// Lumpy kernel: three to five fused lobes with noise displacement.
    private func piece(_ rng: inout SeededRNG, size: Float, sub: Int, burnt: Bool) -> Model {
        var m = Model(name: Self.id)
        let n = 3 + rng.int(0...2)
        for _ in 0..<n {
            let r = size * rng.float(0.28...0.42)
            var s = Prim.superellipsoid(V3(r, r * rng.float(0.8...1.1), r) * 2, exponent: 2.2, subdivisions: sub,
                                        material: burnt ? toasted : flesh)
            let ph = rng.float(0...6.28), f = rng.float(18...30)
            s.displace { p, _ in 0.0014 * sin(p.x * f + ph) * cos(p.y * f * 1.3 + ph) * sin(p.z * f * 0.9) }
            let off = V3(rng.float(-1...1), rng.float(-0.7...0.7), rng.float(-1...1)) * size * 0.3
            m.add(s, Xform(translation: off))
        }
        return m
    }

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        let stripes = 20
        let ringN = [5, 3, 2], rings = [6, 4, 3]
        let subs = [2, 1, 1], count = [150, 100, 70]
        var levels: [Model] = []
        for l in 0..<3 {
            var m = Model(name: Self.id)
            let thick: Float = 0.0011
            let nr = rings[l]
            for i in 0..<stripes {
                let a0 = Float(i) / Float(stripes) * 2 * .pi, a1 = Float(i + 1) / Float(stripes) * 2 * .pi
                var loops: [[V3]] = []
                for k in 0..<nr {
                    let y = 0.006 + (height - 0.006) * Float(k) / Float(nr - 1)
                    let r = wallR(y)
                    var pts: [V2] = []
                    for j in 0...ringN[l] {
                        let a = a0 + (a1 - a0) * Float(j) / Float(ringN[l])
                        pts.append(V2(cos(a) * (r + thick), -sin(a) * (r + thick)))
                    }
                    for j in stride(from: ringN[l], through: 0, by: -1) {
                        let a = a0 + (a1 - a0) * Float(j) / Float(ringN[l])
                        pts.append(V2(cos(a) * (r - thick), -sin(a) * (r - thick)))
                    }
                    loops.append(Prim.ring(pts, y: y))
                }
                m.add(Prim.loft(loops, capStart: true, capEnd: true, material: i % 2 == 0 ? red : white))
            }
            // Folded base disc and rolled rim.
            m.add(Prim.lathe([V2(0, 0), V2(baseRadius - 0.002, 0), V2(baseRadius + 0.0005, 0.002), V2(baseRadius + 0.0005, 0.008), V2(0, 0.008)],
                             segments: 48 - l * 12, material: white))
            let rimY = height
            m.add(Prim.torus(major: wallR(rimY) + 0.0006, minor: 0.0026, segments: 96 - l * 32, sides: 10 - l * 3, material: white),
                  Xform(translation: V3(0, rimY, 0)))
            // Inner liner so the tub reads hollow below the popcorn.
            m.add(Prim.lathe([V2(0, 0.010), V2(baseRadius - 0.003, 0.010), V2(mouthRadius - 0.004, height - 0.001)],
                             segments: 48 - l * 12, material: white).flipped())
            // Popcorn heap: dome of pieces from the mouth up to about 2.5 cm above the rim.
            var prng = rng.fork(l)
            for _ in 0..<count[l] {
                let rr = mouthRadius * 0.93 * sqrt(prng.float())
                let a = prng.float(0...6.28)
                let dome = 0.036 * max(0, 1 - pow(rr / (mouthRadius * 0.93), 2)) + prng.float(0...0.012)
                let y = height - 0.012 + dome
                var pr = prng.fork(7)
                let pc = piece(&pr, size: prng.float(0.026...0.036), sub: subs[l], burnt: prng.chance(0.14))
                let rot = simd_quatf(angle: prng.float(0...6.28), axis: simd_normalize(V3(prng.float(-1...1), prng.float(0.1...1), prng.float(-1...1))))
                m.add(pc, Xform(translation: V3(cos(a) * rr, y, -sin(a) * rr), rotation: rot))
            }
            // Fill below the rim so no gaps show between the heap and the liner.
            let fy0: Float = 0.012, fy1 = height - 0.03
            m.add(Prim.lathe([V2(0, fy0), V2(wallR(fy0) - 0.008, fy0), V2(wallR(fy1) - 0.008, fy1), V2(0, fy1)],
                             segments: 32 - l * 8, material: flesh))
            groundAO(&m, height: 0.012, floor: 0.8)
            let b = m.bounds
            m = m.transformed(Xform(translation: V3(-(b.min.x + b.max.x) / 2, -b.min.y, -(b.min.z + b.max.z) / 2)))
            levels.append(m)
        }
        return LODModel(levels: levels, switchDistances: [0.9, 2.8])
    }
}
