import simd
import Foundation

/// Cream pillar candle, 7.6 cm across and 15 cm tall, partly burned. Smooth poured wax with faint mold seams
/// and surface noise, a raised outer wall with an uneven burn-down on one side, a glossy melt pool around
/// a charred cotton wick that leans slightly, and two cooled drip runs down the outside. Wax is translucent
/// (back-lit glow). Origin at the center of the base; no flame, light sources attach above `wickTop`.
public struct PillarCandle: RealAsset {
    public static let id = "pillar-candle"
    public static let summary = "Cream pillar candle, 7.6 x 15 cm: translucent poured wax, burned-down rim, glossy melt pool, charred wick and cooled drips."
    public static let tags = ["prop", "decor", "light", "handheld"]
    public static let budget = 15_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 28, elevation: 24, distance: 1.25, studio: true)

    public var radius: Float = 0.038
    public var height: Float = 0.15
    /// Melt pool depth below the rim (m).
    public var poolDepth: Float = 0.014
    public var wax: MaterialKey = "wax.pillar"
    public var melt: MaterialKey = "wax.melt"
    public var wickKey: MaterialKey = "plastic.matte:1C1815"
    public init() {}

    /// Wick tip position for attaching a flame or light.
    public var wickTop: V3 { V3(0.002, height - poolDepth + 0.017, 0.001) }

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        let sd = UInt32(truncatingIfNeeded: seed)
        let R = radius, H = height
        let dipAngle = rng.float(0...6.28), phase = rng.float(0...6.28)
        let drip1 = rng.float(0...6.28), drip2 = drip1 + rng.float(2.0...3.4)
        let segs = [112, 64, 36]
        var levels: [Model] = []
        for l in 0..<3 {
            var m = Model(name: Self.id)
            let rimTopR = R - 0.0042
            // Profile (radius, y): base fillet, wall, rounded rim, inner wall sloping to a pool floor.
            var prof: [V2] = [V2(0, 0), V2(R - 0.0025, 0)]
            let fil = l == 0 ? 5 : 2
            for k in 1...fil { let t = Float(k) / Float(fil) * .pi / 2; prof.append(V2(R - 0.0025 + sin(t) * 0.0025, 0.0025 - cos(t) * 0.0025)) }
            let wallN = l == 0 ? 24 : 10
            for k in 1...wallN {
                let t = Float(k) / Float(wallN)
                prof.append(V2(R + 0.0007 * sin(Float(k) * 0.5) * (1 - t), 0.0025 + (H - 0.0055 - 0.0025) * t))
            }
            let rimN = l == 0 ? 8 : 4
            for k in 1...rimN {
                let t = Float(k) / Float(rimN) * .pi
                prof.append(V2(R - 0.0021 + cos(t) * 0.0021, H - 0.0055 + sin(t) * 0.0055))
            }
            let inN = l == 0 ? 12 : 5
            for k in 1...inN {
                let t = Float(k) / Float(inN)
                prof.append(V2(rimTopR * (1 - t) + 0.0125 * t, H - 0.0055 - (poolDepth - 0.0055) * pow(t, 0.6)))
            }
            prof.append(V2(0, H - poolDepth))
            var body = Prim.lathe(prof, segments: segs[l], seamTile: 0.12, material: wax)
            // Burn-down: lower the outer wall rim on one side, wavy rim.
            let dipW: Float = 0.016
            body.deform { p in
                let r = hypot(p.x, p.z)
                guard p.y > H - 0.03 else { return p }
                let a = atan2(-p.z, p.x)
                var d = angDiff(a, dipAngle)
                d = exp(-pow(d / 0.75, 2))
                let w = smooth((p.y - (H - 0.03)) / 0.03) * smooth(min(1, (r - 0.0125) / 0.01))
                let lower = (dipW * d + 0.0014 * sin(3 * a + phase) + 0.0008 * sin(7 * a + phase * 2)) * w
                return V3(p.x, p.y - lower, p.z)
            }
            if l == 0 {
                body.displace { p, n in
                    abs(n.y) < 0.5 ? RecipeMesh.noise(p, 55, seed: sd &+ 3) * 0.00022 + RecipeMesh.noise(p, 14, seed: sd &+ 4) * 0.0004 : 0
                }
            }
            m.add(body)
            // Melt pool: glossy translucent lens inside the bowl.
            let poolR = R - 0.0145
            var pool = Prim.lathe([V2(0, H - poolDepth + 0.0055), V2(poolR * 0.5, H - poolDepth + 0.0054), V2(poolR * 0.86, H - poolDepth + 0.0063),
                                   V2(poolR, H - poolDepth + 0.0078), V2(poolR - 0.0004, H - poolDepth + 0.0066), V2(0, H - poolDepth + 0.0045)],
                                  segments: segs[l], seamTile: 0.12, material: melt)
            pool.deform { p in
                let a = atan2(-p.z, p.x), r = hypot(p.x, p.z)
                let lev = 0.0006 * sin(2 * a + phase) * min(1, r / poolR)
                return V3(p.x, p.y + lev - (r > poolR * 0.9 ? 0.0006 * max(0, sin(a - dipAngle)) : 0), p.z)
            }
            m.add(pool)
            // Wick: slightly bent, charred tip.
            let wickBase = V3(0, H - poolDepth + 0.004, 0)
            let wp: [V3] = (0...8).map { i in
                let t = Float(i) / 8
                return wickBase + V3(0.0026 * t * t, 0.0135 * t, 0.0012 * t * t)
            }
            m.add(Prim.sweep(Shape2D.circle(0.0012, segments: l == 0 ? 12 : 6), along: wp, up: V3(0, 0, 1),
                             scales: (0...8).map { 1 - 0.35 * Float($0) / 8 }, material: wickKey))
            // Cooled drip runs from the rim down the outside.
            for (di, ang) in [drip1, drip2].enumerated() {
                let len: Float = di == 0 ? 0.075 : 0.042
                let top = H - 0.012 - (angDiff(ang, dipAngle) < 0.8 ? 0.006 : 0)
                let n = l == 0 ? 20 : 10
                let rr = R - 0.0009
                let path: [V3] = (0..<n).map { i in
                    let t = Float(i) / Float(n - 1)
                    let y = top - len * t
                    let bump = 1 + 0.0 * t
                    return V3(cos(ang) * rr * bump + cos(ang) * 0.0018 * (1 - t) * 0.3, y, -sin(ang) * rr * bump)
                }
                let sc: [Float] = (0..<n).map { i in
                    let t = Float(i) / Float(n - 1)
                    let bead = exp(-pow((t - 0.93) / 0.07, 2)) * 0.8
                    return (0.62 + 0.25 * sin(t * 6 + Float(di)) * 0.4 + bead) * min(1, (1 - t) * 14 + 0.35)
                }
                m.add(Prim.sweep(Shape2D.circle(0.0046, ry: 0.0021, segments: l == 0 ? 20 : 10), along: path, up: V3(-sin(ang), 0, -cos(ang)), scales: sc, material: melt))
            }
            groundAO(&m, height: 0.012, floor: 0.7)
            levels.append(m)
        }
        return LODModel(levels: levels, switchDistances: [1.2, 3.5])
    }

    func angDiff(_ a: Float, _ b: Float) -> Float {
        var d = (a - b).truncatingRemainder(dividingBy: 2 * .pi)
        if d > .pi { d -= 2 * .pi } else if d < -.pi { d += 2 * .pi }
        return d
    }
    func smooth(_ t: Float) -> Float { let x = max(0, min(1, t)); return x * x * (3 - 2 * x) }
}
