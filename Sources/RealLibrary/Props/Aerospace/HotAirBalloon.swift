import simd
import Foundation

/// 25.4 m sport hot air balloon. The envelope is a pear-shaped loft (64 stations, 48 radial points) split into 24 gores that
/// alternate `colorA` and `colorB`, each panel billowing 2 percent between vertical seam tapes, with a dark crown cap, a dark
/// skirt around the mouth, a pale inner liner, a square wicker basket (1.6 m) with a leather rim, a four-post stainless burner
/// frame with coil burner, two propane tanks with hoses and four rope bundles to the skirt. Origin at the basket floor centre,
/// up +Y, basket front +Z. Skirt bottom at y = 3.4, mouth at y = 5.2, crown top at y = 25.4.
/// Joints: `burner` (0...1) turns the blast valve lever 35 degrees, `sway` (-1...1) swings the basket group (basket, frame, tanks,
/// ropes) 6 degrees about Z through (0, 4.6, 0). The `flame` part (emissive cone, nozzle at y = 2.4, tip at y = 4.0) is fixed:
/// scale it 0...1 about (0, 2.4, 0) for the burner pulse.
public struct HotAirBalloon: RealArticulated {
    public static let id = "hot-air-balloon"
    public static let summary = "Hot air balloon, 25 m: 24-gore pear envelope with seam tapes, crown and skirt, wicker basket, burner frame with flame, tanks and ropes."
    public static let tags = ["prop", "vehicle", "aerospace", "outdoor", "articulated"]
    public static let budget = 14_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 35, elevation: 8, distance: 1.0, studio: true)

    /// Even gores (ripstop nylon).
    public var colorA: MaterialKey = "fabric.nylon:C8102E"
    /// Odd gores.
    public var colorB: MaterialKey = "fabric.nylon:F2F0EA"
    /// Crown cap and skirt (scorch-dark nylon).
    public var trim: MaterialKey = "fabric.nylon:2B2A2D"
    /// Seam tapes.
    public var tape: MaterialKey = "fabric.nylon:1F1E21"
    /// Inner liner.
    public var liner: MaterialKey = "fabric.nylon:E6D9BD"
    /// Basket weave.
    public var wicker: MaterialKey = "wicker.willow"
    /// Basket rim wrap.
    public var leather: MaterialKey = "leather.tan"
    /// Frame and burner.
    public var steel: MaterialKey = "metal.stainless"
    /// Propane tanks.
    public var tank: MaterialKey = "metal.painted:C9C7BF"
    /// Rope.
    public var rope: MaterialKey = "fabric.webbing"
    /// Flame.
    public var flame: MaterialKey = "emissive.flame"
    public init() {}

    private let gores = 24, y0: Float = 5.2, envH: Float = 19.8, tEnd: Float = 0.975, pivotY: Float = 4.6

    /// Envelope radius at t in 0...1 from the mouth up.
    private func radius(_ t: Float) -> Float {
        let tp = pow(t, 1.6)
        return 8 * pow(max(0, sin(.pi * tp)), 0.8) + 1.5 * pow(max(0, 1 - t / 0.25), 2)
    }

    private func smooth(_ x: Float) -> Float { let t = max(0, min(1, x)); return t * t * (3 - 2 * t) }

    private func skirtRadius(_ y: Float) -> Float { 0.95 + 0.55 * smooth((y - 3.4) / 1.8) }

    private func stations(_ n: Int, _ t1: Float) -> [Float] {
        (0..<n).map { i in t1 * (1 - cos(Float(i) / Float(n - 1) * .pi)) / 2 }
    }

    public func rig(seed: UInt64) -> Rig {
        _ = seed
        var rig = Rig(name: Self.id, lods: 2, switchDistances: [40])
        rig.part("burner", pivot: V3(0, 2.2, 0), joint: .hinge(axis: V3(1, 0, 0), 0...1, duration: 0.3))
        rig.part("sway", pivot: V3(0, pivotY, 0), joint: .hinge(axis: V3(0, 0, 1), -1...1, duration: 2.0))
        rig.part("basket", pivot: V3(0, pivotY, 0), joint: Joint(.revolute, axis: V3(0, 0, 1), range: -6...6, mimic: .init("sway", ratio: 6)))
        rig.part("valve", parent: "basket", pivot: V3(0, 2.2, 0.06), joint: Joint(.revolute, axis: V3(1, 0, 0), range: 0...35, mimic: .init("burner", ratio: 35)))
        rig.part("flame", parent: "basket", pivot: V3(0, 2.4, 0), joint: .fixed)

        let nSt = [64, 32], radial = [48, 24], gs = [2, 1], tapeStride = [3, 0], innerSt = [16, 10], innerSeg = [24, 12]
        let sides = [8, 6], segs = [20, 12]
        for l in 0..<2 {
            // Envelope gores.
            let ts = stations(nSt[l], tEnd)
            let N = radial[l], per = gs[l]
            let rings: [[V3]] = ts.map { t in
                let y = y0 + envH * t, r = radius(t)
                let base = Shape2D.superellipse(2 * r, 2 * r, exponent: 2, segments: N)
                let shaped = base.enumerated().map { (k, p) -> V2 in
                    per == 2 ? p * (1 + 0.02 * Float(k % 2)) : p
                }
                return Prim.ring(shaped, y: y)
            }
            var vAcc: [Float] = [0]
            for i in 1..<rings.count { vAcc.append(vAcc[i - 1] + simd_distance(rings[i][0], rings[i - 1][0])) }
            for g in 0..<gores {
                var s = Surface(material: g % 2 == 0 ? colorA : colorB)
                for (i, ring) in rings.enumerated() {
                    var u: Float = 0
                    for j in 0...per {
                        let k = g * per + j
                        if j > 0 { u += simd_distance(ring[k % N], ring[(k - 1) % N]) }
                        s.add(ring[k % N], .up, V2(u, vAcc[i]))
                    }
                }
                let row = UInt32(per + 1)
                for i in 0..<(rings.count - 1) { for j in 0..<per {
                    let a = UInt32(i) * row + UInt32(j)
                    s.quad(a, a + 1, a + row + 1, a + row)
                }}
                s.recomputeNormals(weldSeams: true)
                s.computeTangents()
                rig.base[l].add(s)
            }
            // Seam tapes, a flat strip on every seam (LOD0 only).
            if tapeStride[l] > 0 {
                var tp = Surface(material: tape)
                var idx: [Int] = Array(stride(from: 0, to: rings.count, by: tapeStride[l]))
                if idx.last != rings.count - 1 { idx.append(rings.count - 1) }
                for g in 0..<gores {
                    let k = (g * per) % N
                    let first = UInt32(tp.positions.count)
                    for i in idx {
                        let ring = rings[i]
                        let p = ring[k]
                        let t = simd_normalize(ring[(k + 1) % N] - ring[(k + N - 1) % N])
                        let out = simd_normalize(V3(p.x, 0, p.z)) * 0.012
                        tp.add(p - t * 0.035 + out, .up, V2(0, vAcc[i]))
                        tp.add(p + t * 0.035 + out, .up, V2(0.07, vAcc[i]))
                    }
                    for i in 0..<(idx.count - 1) {
                        let a = first + UInt32(i) * 2
                        tp.quad(a, a + 1, a + 3, a + 2)
                    }
                }
                tp.recomputeNormals(weldSeams: true)
                tp.computeTangents()
                rig.base[l].add(tp)
            }
            // Inner liner so the mouth looks into a lit fabric cavity.
            let inner: [[V3]] = stations(innerSt[l], tEnd).map { t in
                let r = radius(t) * 1.02 - 0.03
                return Prim.ring(Shape2D.superellipse(2 * r, 2 * r, exponent: 2, segments: innerSeg[l]), y: y0 + envH * t)
            }
            rig.base[l].add(Prim.loft(inner, capEnd: true, material: liner).flipped())
            // Crown cap dome.
            let yEnd = y0 + envH * tEnd, rc = radius(tEnd) * 1.02, hc: Float = 0.9
            let dome: [V2] = (0...8).map { i in
                let a = Float(i) / 8 * .pi / 2
                return V2(max(0.001, rc * cos(a)), yEnd - 0.02 + hc * sin(a))
            }
            rig.base[l].add(Prim.lathe(dome, segments: N, seamTile: 0.5, material: trim))
            // Skirt, double wall.
            let ys = (0..<6).map { 3.4 + 1.8 * Float($0) / 5 }
            let skirt: [V2] = ys.map { V2(skirtRadius($0) + 0.006, $0) } + ys.reversed().map { V2(skirtRadius($0) - 0.006, $0) }
            rig.base[l].add(Prim.lathe(skirt, segments: [32, 16][l], seamTile: 0.5, material: trim))

            // Basket (swings).
            let bw: [Float] = [1.36, 1.48, 1.58, 1.62, 1.60, 1.58], by: [Float] = [0.0, 0.15, 0.4, 0.7, 0.95, 1.05]
            let bn = [48, 24][l]
            let outer = zip(bw, by).map { (w, y) in Prim.ring(Shape2D.superellipse(w, w * 0.75, exponent: 4, segments: bn), y: y) }
            rig.add(Prim.loft(outer, capStart: true, material: wicker), to: "basket", lods: l...l)
            let inr = [(1.0, 1.48), (0.6, 1.54), (0.12, 1.44)].map { (y, w) in
                Prim.ring(Shape2D.superellipse(Float(w), Float(w) * 0.75, exponent: 4, segments: bn), y: Float(y))
            }
            rig.add(Prim.loft(inr, capEnd: true, material: wicker).flipped(), to: "basket", lods: l...l)
            let rimPath = Prim.ring(Shape2D.superellipse(1.60, 1.20, exponent: 4, segments: [32, 16][l]), y: 1.06)
            rig.add(Prim.sweep(Shape2D.circle(0.03, segments: sides[l]), along: rimPath, up: V3(0, 1, 0), closedPath: true, material: leather), to: "basket", lods: l...l)

            // Burner frame: four posts, top square, cross bar.
            let cs: [(Float, Float)] = [(0.7, 0.52), (-0.7, 0.52), (-0.7, -0.52), (0.7, -0.52)]
            let ts12 = [12, 8][l]
            for (x, z) in cs {
                rig.add(Prim.tube([V3(x, 1.0, z), V3(x, 2.1, z)], radii: [0.02, 0.02], sides: ts12, seamTile: 0.25, material: steel), to: "basket", lods: l...l)
            }
            for i in 0..<4 {
                let a = cs[i], b = cs[(i + 1) % 4]
                rig.add(Prim.tube([V3(a.0, 2.1, a.1), V3(b.0, 2.1, b.1)], radii: [0.02, 0.02], sides: ts12, seamTile: 0.25, material: steel), to: "basket", lods: l...l)
            }
            rig.add(Prim.tube([V3(-0.7, 2.1, 0), V3(0.7, 2.1, 0)], radii: [0.018, 0.018], sides: ts12, seamTile: 0.25, material: steel), to: "basket", lods: l...l)
            // Burner body, coil and nozzle ring.
            rig.add(Prim.cylinder(radius: 0.07, height: 0.24, bevel: 0.008, segments: [24, 12][l], material: steel), Xform(translation: V3(0, 2.12, 0)), to: "basket", lods: l...l)
            rig.add(Prim.torus(major: 0.105, minor: 0.017, segments: segs[l], sides: sides[l], material: steel), Xform(translation: V3(0, 2.34, 0)), to: "basket", lods: l...l)
            rig.add(Prim.cylinder(radius: 0.045, height: 0.05, bevel: 0.006, segments: [24, 12][l], material: steel), Xform(translation: V3(0, 2.36, 0)), to: "basket", lods: l...l)
            // Valve lever (part valve).
            rig.add(Prim.tube([V3(0, 2.22, 0.07), V3(0, 2.24, 0.2)], radii: [0.011, 0.011], sides: 8, seamTile: 0.25, material: "metal.brass"), to: "valve", lods: l...l)
            rig.add(Prim.superellipsoid(V3(0.03, 0.03, 0.03), exponent: 2, subdivisions: [4, 2][l], material: "plastic.black"), Xform(translation: V3(0, 2.24, 0.21)), to: "valve", lods: l...l)
            // Tanks and hoses.
            let prof: [V2] = [V2(0.001, 0), V2(0.13, 0.005), V2(0.185, 0.04), V2(0.19, 0.07), V2(0.19, 0.62), V2(0.185, 0.66), V2(0.13, 0.705), V2(0.06, 0.72), V2(0.001, 0.722)]
            for s: Float in [-1, 1] {
                rig.add(Prim.lathe(prof, segments: segs[l], seamTile: 0.5, material: tank), Xform(translation: V3(s * 0.5, 0.12, -0.1)), to: "basket", lods: l...l)
                rig.add(Prim.cylinder(radius: 0.025, height: 0.07, bevel: 0.004, segments: 12, material: "metal.brass"), Xform(translation: V3(s * 0.5, 0.84, -0.1)), to: "basket", lods: l...l)
                let a = V3(s * 0.05, 2.14, 0), b = V3(s * 0.5, 0.91, -0.1), c = V3(s * 0.35, 1.2, 0.25)
                let hose: [V3] = (0..<8).map { i in
                    let t = Float(i) / 7
                    return (1 - t) * (1 - t) * a + 2 * (1 - t) * t * c + t * t * b
                }
                rig.add(Prim.tube(hose, radii: Array(repeating: 0.013, count: 8), sides: sides[l], seamTile: 0.25, material: "plastic.black"), to: "basket", lods: l...l)
            }
            // Rope bundles, three strands per corner up to the skirt.
            for (x, z) in cs {
                let d = simd_normalize(V3(x, 0, z))
                for k in 0..<3 {
                    let off = V3(-d.z, 0, d.x) * (Float(k) - 1) * 0.022
                    let top = V3(d.x * 1.42, 4.6, d.z * 1.42) + off * 0.5
                    rig.add(Prim.tube([V3(x, 2.1, z) + off, top], radii: [0.011, 0.011], sides: sides[l], seamTile: 0.25, material: rope), to: "basket", lods: l...l)
                }
            }
            // Flame, outer cone and hot core.
            let fo: [V2] = [V2(0.09, 2.40), V2(0.14, 2.55), V2(0.16, 2.75), V2(0.14, 3.05), V2(0.10, 3.40), V2(0.05, 3.75), V2(0.001, 4.0)]
            rig.add(Prim.lathe(fo, segments: segs[l], seamTile: 0.5, material: flame), to: "flame", lods: l...l)
            let fc: [V2] = [V2(0.05, 2.40), V2(0.075, 2.50), V2(0.07, 2.75), V2(0.04, 3.0), V2(0.001, 3.25)]
            rig.add(Prim.lathe(fc, segments: segs[l], seamTile: 0.5, material: "emissive.signal-white"), to: "flame", lods: l...l)
        }
        rig.states = [RigState("rest"), RigState("sway-left", ["sway": -1]), RigState("sway-right", ["sway": 1]), RigState("burn", ["burner": 1])]
        groundAO(&rig, height: 0.1)
        return rig
    }
}
