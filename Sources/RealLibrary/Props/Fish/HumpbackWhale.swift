import simd
import Foundation

/// Adult humpback whale, 14 m: smooth lofted body (64 stations, 48 radial points) in dark slate wet skin with clearcoat, a
/// dorsal hump and small falcate fin, white throat pleats (longitudinal grooves) running from the jaw to the navel, head and
/// jaw tubercles, barnacle patches on the chin, cheek and flippers, 4.2 m white pectoral flippers with a scalloped leading
/// edge, and a 4.5 m fluke with a serrated trailing edge. Head toward +Z, up +Y (dorsal), origin at the centre of mass.
/// Joints: `tail` -1...1 (spine bend through peduncle and fluke, positive lifts the fluke), `flipper` -1...1 (both pectorals
/// sweep, positive forward) and `jaw` 0...1 (lower jaw opens 28 degrees).
public struct HumpbackWhale: RealArticulated {
    public static let id = "humpback-whale"
    public static let summary = "14 m humpback whale with slate wet skin, white throat pleats, tubercles, barnacles, scalloped flippers, serrated fluke and joints tail, flipper, jaw."
    public static let tags = ["prop", "animal", "marine", "outdoor", "articulated", "centered-origin"]
    public static let budget = 14_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 50, elevation: 12, distance: 1.0, studio: true)

    /// Back and flank skin (wet slate, clearcoat).
    public var skin: MaterialKey = "plastic.gloss:2B343B"
    /// Throat pleats and belly.
    public var belly: MaterialKey = "plastic.gloss:E4E2DA"
    /// Pectoral flippers.
    public var flipperSkin: MaterialKey = "plastic.gloss:E9E8E1"
    /// Mouth lining.
    public var mouth: MaterialKey = "fish.mouth"
    /// Barnacle crust.
    public var barnacle: MaterialKey = "stone.limestone"
    /// Eyeball.
    public var eye: MaterialKey = "fish.eye-dark"
    public init() {}

    // MARK: Profile (z, half width, half height, centre y), tail to snout.

    private static let tz: [Float] = [-6.1, -5.5, -4.2, -2.4, -0.5, 1.4, 3.2, 4.6, 5.6, 6.2, 6.5]
    private static let tw: [Float] = [0.17, 0.22, 0.55, 1.10, 1.45, 1.55, 1.42, 1.15, 0.88, 0.45, 0.05]
    private static let th: [Float] = [0.10, 0.34, 0.76, 1.18, 1.50, 1.55, 1.25, 0.80, 0.48, 0.24, 0.06]
    private static let tc: [Float] = [0.17, 0.17, 0.12, 0.06, 0.0, -0.02, -0.05, -0.12, -0.20, -0.25, -0.28]

    private static func hermite(_ xs: [Float], _ ys: [Float], _ x0: Float) -> Float {
        let x = min(max(x0, xs[0]), xs[xs.count - 1])
        var i = 0
        while i < xs.count - 2 && x > xs[i + 1] { i += 1 }
        func tan(_ j: Int) -> Float {
            let a = max(0, j - 1), b = min(xs.count - 1, j + 1)
            return (ys[b] - ys[a]) / (xs[b] - xs[a])
        }
        let h = xs[i + 1] - xs[i], u = (x - xs[i]) / h
        let u2 = u * u, u3 = u2 * u
        return (2 * u3 - 3 * u2 + 1) * ys[i] + (u3 - 2 * u2 + u) * h * tan(i) + (-2 * u3 + 3 * u2) * ys[i + 1] + (u3 - u2) * h * tan(i + 1)
    }
    private static func lin(_ xs: [Float], _ ys: [Float], _ x: Float) -> Float {
        if x <= xs[0] { return ys[0] }
        for i in 1..<xs.count where x <= xs[i] {
            let u = (x - xs[i - 1]) / (xs[i] - xs[i - 1])
            return ys[i - 1] + (ys[i] - ys[i - 1]) * u
        }
        return ys[ys.count - 1]
    }
    private static func ss(_ a: Float, _ b: Float, _ x: Float) -> Float {
        let t = min(max((x - a) / (b - a), 0), 1)
        return t * t * (3 - 2 * t)
    }
    private static func prof(_ z: Float) -> (w: Float, h: Float, c: Float) {
        (hermite(tz, tw, z), hermite(tz, th, z), hermite(tz, tc, z))
    }

    // MARK: Cross-sections

    /// Ring angles in degrees: ventral band (215...325, `nv` points, even points are pleat ridges) then the rest.
    private static func angles(_ l: Int) -> (deg: [Float], nv: Int) {
        let nv = [26, 14][l], nd = [22, 12][l]
        var a: [Float] = []
        for j in 0..<nv { a.append(215 + 110 * Float(j) / Float(nv)) }
        for i in 0..<nd { a.append(325 + 250 * Float(i) / Float(nd)) }
        return (a, nv)
    }

    /// Point on the skin at height z and angle phi (radians). `groove` 0...1 scales the pleat relief on ventral odd points.
    private static func sec(_ z: Float, _ phi: Float, k: Int = -1, nv: Int = 0, groove: Float = 0, scale: Float = 1, jaw: Bool = false) -> V3 {
        let p = prof(z)
        let n: Float = 2.5
        let cs = cos(phi), sn = sin(phi)
        var wS: Float = scale, hS: Float = scale, shift: Float = 0
        if jaw { wS *= 1.012; hS *= 0.56; shift = -0.44 * p.h * scale }
        var x = p.w * wS * (cs < 0 ? -1 : 1) * pow(abs(cs), 2 / n)
        var y = p.h * hS * (sn < 0 ? -1 : 1) * pow(abs(sn), 2 / n)
        if !jaw && sn > 0 { y += 0.36 * exp(-pow((z + 2.0) / 0.9, 2)) * pow(sn, 5) }
        if k >= 0 && k < nv && groove > 0 {
            let f: Float = k % 2 == 1 ? 1 - 0.05 * groove : 1 + 0.012 * groove
            x *= f; y *= f
        }
        return V3(x, y + p.c + shift, z)
    }

    private struct Rng {
        var s: UInt64
        mutating func f() -> Float {
            s = s &* 6364136223846793005 &+ 1442695040888963407
            return Float((s >> 40) & 0xFFFFFF) / Float(0x1000000)
        }
    }

    /// Skins `rings` (equal point counts, closed loops) into one Surface per material, picking the material per cell.
    private static func skinGrid(_ rings: [[V3]], mats: [MaterialKey], capFirst: Bool, capLast: Bool, cell: (Int, Int) -> Int) -> [Surface] {
        let n = rings[0].count, R = rings.count
        var u: [[Float]] = [], v: [Float] = [0]
        for r in 0..<R {
            var row: [Float] = [0]
            for k in 1...n { row.append(row[k - 1] + simd_distance(rings[r][k % n], rings[r][(k - 1) % n])) }
            u.append(row)
            if r > 0 {
                let ca = rings[r].reduce(V3.zero, +) / Float(n), cb = rings[r - 1].reduce(V3.zero, +) / Float(n)
                v.append(v[r - 1] + simd_distance(ca, cb))
            }
        }
        // Orientation: ring winding normal must follow the loft direction.
        let mid = rings[R / 2]
        let mc = mid.reduce(V3.zero, +) / Float(n)
        var nrm = V3.zero
        for i in 0..<n { nrm += simd_cross(mid[i] - mc, mid[(i + 1) % n] - mc) }
        let c0 = rings[0].reduce(V3.zero, +) / Float(n), c1 = rings[R - 1].reduce(V3.zero, +) / Float(n)
        let flip = simd_dot(nrm, c1 - c0) < 0

        var surfs = mats.map { Surface(material: $0) }
        var maps = [[Int: UInt32]](repeating: [:], count: mats.count)
        func vtx(_ m: Int, _ r: Int, _ k: Int) -> UInt32 {
            let key = r * (n + 1) + k
            if let id = maps[m][key] { return id }
            let id = surfs[m].add(rings[r][k % n], .up, V2(u[r][k], v[r]))
            maps[m][key] = id
            return id
        }
        for r in 0..<(R - 1) {
            for k in 0..<n {
                let m = cell(r, k)
                let a = vtx(m, r, k), b = vtx(m, r, k + 1), c = vtx(m, r + 1, k + 1), d = vtx(m, r + 1, k)
                if flip { surfs[m].quad(a, d, c, b) } else { surfs[m].quad(a, b, c, d) }
            }
        }
        for (on, r, atStart) in [(capFirst, 0, true), (capLast, R - 1, false)] where on {
            let c = rings[r].reduce(V3.zero, +) / Float(n)
            let ci = surfs[0].add(c, .up, V2(0, v[r]))
            for k in 0..<n {
                let a = vtx(0, r, k), b = vtx(0, r, k + 1)
                // Same orientation rule as Prim.loft: start cap (b, a), end cap (a, b); flipped when the loft is flipped.
                let startSide = atStart != flip
                if startSide { surfs[0].tri(b, a, ci) } else { surfs[0].tri(a, b, ci) }
            }
        }
        return surfs.filter { !$0.indices.isEmpty }.map { s in
            var o = s
            o.recomputeNormals(weldSeams: true)
            o.computeTangents()
            return o
        }
    }

    // MARK: Flipper

    private static let flL: Float = 4.2
    private static let flRoot = V3(1.20, -0.88, 2.5)

    /// World-space rings and leading-edge points of one pectoral flipper. side +1 port (+X), -1 starboard.
    private static func flipper(side: Float, l: Int) -> (rings: [[V3]], leading: [V3]) {
        let ns = [28, 16][l], m = [20, 12][l]
        let q = simd_quatf(degrees: 50, axis: V3(0, 1, 0)) * simd_quatf(degrees: -9, axis: V3(0, 0, 1))
        let tcs: [Float] = [0, 0.15, 0.35, 0.6, 0.85, 1]
        let chs: [Float] = [0.50, 0.72, 0.80, 0.62, 0.38, 0.12]
        var rings: [[V3]] = [], leading: [V3] = []
        func world(_ p: V3) -> V3 {
            let a = flRoot + q.act(p)
            return V3(side * a.x, a.y, a.z)
        }
        for i in 0..<ns {
            let t = Float(i) / Float(ns - 1)
            let s = t * flL
            let ch = lin(tcs, chs, t)
            let sc = ss(0.18, 0.32, t) * (1 - ss(0.88, 0.97, t))
            let bump = 0.05 * (0.5 - 0.5 * cos(2 * .pi * 7 * (t - 0.18) / 0.79)) * sc
            let zc = -0.18 * s
            let zle = zc + 0.42 * ch + bump, zte = zc - 0.58 * ch
            let th = 0.15 * ch + 0.5 * bump
            var ring: [V3] = []
            for j in 0..<m {
                let a = 2 * Float.pi * Float(j) / Float(m)
                let px = 0.5 + 0.5 * cos(a)
                ring.append(world(V3(s, 0.5 * th * sin(a), zte + (zle - zte) * px)))
            }
            rings.append(ring)
            leading.append(world(V3(s, 0, zle)))
        }
        return (rings, leading)
    }

    // MARK: Fluke

    private static func flukeOutline() -> [V2] {
        let half: Float = 2.25
        func le(_ u: Float) -> Float { 0.08 + 0.6 * pow(u, 1.6) - 0.5 * pow(max(0, 1 - u / 0.25), 2) }
        func te(_ u: Float) -> Float {
            var y = 1.45 - 0.57 * pow(u, 1.3) - 0.12 * exp(-pow(u / 0.07, 2))
            if u > 0.08 && u < 0.97 {
                let ph = u * 8 / 0.97
                let f = ph - floor(ph)                   // sawtooth, rounded peak
                y += 0.075 * (f < 0.8 ? f / 0.8 : (1 - f) / 0.2) - 0.075
            }
            return y
        }
        // Right half from centre trailing edge out to the tip, then the leading edge back in.
        var right: [V2] = []
        for i in 0...56 { let u = Float(i) / 56; right.append(V2(u * half, te(u))) }
        var lead: [V2] = []
        for i in stride(from: 16, through: 0, by: -1) { let u = Float(i) / 16; lead.append(V2(u * half, le(u))) }
        let rightHalf = right + lead
        let leftHalf = rightHalf.reversed().map { V2(-$0.x, $0.y) }
        // Outline is y toward the tail; walk centre-trailing -> right tip -> leading edge -> left tip -> back.
        return Shape2D.deduped(rightHalf + leftHalf.dropFirst().dropLast())
    }

    // MARK: Rig

    public func rig(seed: UInt64) -> Rig {
        var rig = Rig(name: Self.id, lods: 2, switchDistances: [25])
        let X = V3(1, 0, 0), Y = V3(0, 1, 0)
        let mats = [skin, belly, mouth]
        var rng = Rng(s: seed &* 2654435761 &+ 17)

        // Drivers first so mimics resolve.
        _ = rig.part("tail", pivot: .zero, joint: .hinge(axis: X, -1...1, duration: 1.2))
        _ = rig.part("flipper", pivot: .zero, joint: .hinge(axis: Y, -1...1, duration: 1.0))
        _ = rig.part("jaw", pivot: .zero, joint: .hinge(axis: X, 0...1, duration: 0.8))
        _ = rig.part("tail1", pivot: V3(0, 0.10, -3.4), joint: Joint(.revolute, axis: X, range: -60...60, mimic: .init("tail", ratio: 8)))
        _ = rig.part("tail2", parent: "tail1", pivot: V3(0, 0.15, -5.0), joint: Joint(.revolute, axis: X, range: -60...60, mimic: .init("tail", ratio: 14)))
        _ = rig.part("fluke", parent: "tail2", pivot: V3(0, 0.17, -6.1), joint: Joint(.revolute, axis: X, range: -60...60, mimic: .init("tail", ratio: 10)))
        _ = rig.part("jawLower", pivot: V3(0, -0.75, 2.6), joint: Joint(.revolute, axis: X, range: 0...40, mimic: .init("jaw", ratio: 28)))
        let flPivot = V3(Self.flRoot.x, Self.flRoot.y, Self.flRoot.z)
        _ = rig.part("flipperL", pivot: flPivot, joint: Joint(.revolute, axis: Y, range: -60...60, mimic: .init("flipper", ratio: -35)))
        _ = rig.part("flipperR", pivot: V3(-flPivot.x, flPivot.y, flPivot.z), joint: Joint(.revolute, axis: Y, range: -60...60, mimic: .init("flipper", ratio: 35)))

        func linspace(_ a: Float, _ b: Float, _ n: Int) -> [Float] { (0..<n).map { a + (b - a) * Float($0) / Float(n - 1) } }

        for l in 0..<2 {
            let (deg, nv) = Self.angles(l)
            let phis = deg.map { $0 * .pi / 180 }
            func belt(_ i: Int, _ j: Int) -> Float { // angular distance of the cell centre from straight down, degrees
                let a = (deg[i] + deg[j]) / 2
                return abs(a - 270)
            }
            func rings(_ zs: [Float], scale: Float = 1, jaw: Bool = false, gz: (Float) -> Float) -> [[V3]] {
                zs.map { z in phis.enumerated().map { k, p in Self.sec(z, p, k: k, nv: nv, groove: gz(z), scale: scale, jaw: jaw) } }
            }
            let bodyG: (Float) -> Float = { Self.ss(-1.9, -0.8, $0) }
            let n = phis.count

            // Body (head to hump), with a stub inside the tail1 start ring.
            let zb = linspace(6.5, -3.4, [38, 20][l])
            var rb = rings(zb, gz: bodyG)
            rb += rings([-3.42, -3.75], scale: 0.96, gz: bodyG)
            let bodyCell: (Int, Int) -> Int = { r, k in
                if r >= zb.count - 1 { return 0 }
                let z = (zb[r] + zb[r + 1]) / 2
                guard k < nv else { return 0 }
                let d = belt(k, k + 1 < n ? k + 1 : k)
                if z > 2.6 { return d < 45 ? 2 : 0 }
                return d <= 55 * Self.ss(-1.9, -0.7, z) ? 1 : 0
            }
            for s in Self.skinGrid(rb, mats: mats, capFirst: true, capLast: true, cell: bodyCell) { rig.base[l].add(s) }

            // Tail1 and tail2 segments.
            let z1 = linspace(-3.4, -5.0, [13, 7][l])
            var r1 = rings(z1, gz: { _ in 0 }); r1 += rings([-5.02, -5.35], scale: 0.96, gz: { _ in 0 })
            for s in Self.skinGrid(r1, mats: [skin], capFirst: false, capLast: true, cell: { _, _ in 0 }) { rig.add(s, to: "tail1", lods: l...l) }
            let z2 = linspace(-5.0, -6.1, [12, 6][l])
            let r2 = rings(z2, gz: { _ in 0 })
            for s in Self.skinGrid(r2, mats: [skin], capFirst: false, capLast: true, cell: { _, _ in 0 }) { rig.add(s, to: "tail2", lods: l...l) }

            // Lower jaw (closed superellipse hugging the lower head).
            let zj = linspace(2.6, 6.35, [14, 8][l])
            let jawG: (Float) -> Float = { 1 - Self.ss(4.3, 5.3, $0) }
            let rj = rings(zj, jaw: true, gz: jawG)
            let jawCell: (Int, Int) -> Int = { r, k in
                let a = (deg[k] + deg[(k + 1) % n] + (k + 1 == n ? 360 : 0)) / 2
                let sn = sin(a * .pi / 180)
                if sn > 0.25 { return 2 }
                let z = (zj[r] + zj[r + 1]) / 2
                return (k < nv && abs(a - 270) < 54 && z < 4.9) ? 1 : 0
            }
            for s in Self.skinGrid(rj, mats: mats, capFirst: true, capLast: true, cell: jawCell) { rig.add(s, to: "jawLower", lods: l...l) }

            // Flippers.
            for side: Float in [1, -1] {
                let f = Self.flipper(side: side, l: l)
                let part = side > 0 ? "flipperL" : "flipperR"
                for s in Self.skinGrid(f.rings, mats: [flipperSkin], capFirst: true, capLast: true, cell: { _, _ in 0 }) { rig.add(s, to: part, lods: l...l) }
                let cnt = [4, 2][l]
                for i in 0..<cnt {
                    let idx = Int(Float(f.leading.count - 1) * (0.34 + 0.4 * Float(i) / Float(max(1, cnt - 1))))
                    for _ in 0..<[3, 1][l] {
                        let p = f.leading[idx] + V3(rng.f() - 0.5, rng.f() * 0.04, rng.f() - 0.3) * 0.12
                        let sz = 0.05 + 0.05 * rng.f()
                        rig.add(Prim.superellipsoid(V3(sz, sz * 0.7, sz), exponent: 2, subdivisions: 1, material: barnacle), Xform(translation: p), to: part, lods: l...l)
                    }
                }
            }

            // Fluke: flat serrated planform, rotated so outline y runs toward the tail (-Z).
            let fl = Prim.extrude(Self.flukeOutline(), depth: 0.14, bevel: 0.05, bevelSegments: 1, material: skin)
            rig.add(fl, Xform(translation: V3(0, 0.17, -6.1), rotation: simd_quatf(degrees: -90, axis: X)), to: "fluke", lods: l...l)

            // Dorsal fin on the hump.
            let finTop = Self.sec(-2.0, .pi / 2).y
            let fin = Prim.extrude(Shape2D.rounded([V2(0, 0), V2(0.7, 0), V2(0.24, 0.34), V2(0.03, 0.40)], radius: 0.06), depth: 0.08, bevel: 0.02, bevelSegments: 1, material: skin)
            rig.base[l].add(fin, Xform(translation: V3(0, finTop - 0.10, -1.7), rotation: simd_quatf(degrees: 90, axis: Y)))

            // Eyes behind the mouth corners.
            for side: Float in [1, -1] {
                let p = Self.prof(2.9)
                let y = p.c + 0.12 * p.h + 0.12
                let dy = (y - p.c) / p.h
                let x = p.w * pow(max(0.01, 1 - pow(abs(dy), 2.5)), 0.4) * 0.985
                rig.base[l].add(Prim.superellipsoid(V3(0.12, 0.12, 0.12), exponent: 2, subdivisions: [3, 2][l], material: eye), Xform(translation: V3(side * x, y, 2.9)))
            }

            // Tubercles on the rostrum and chin, barnacle patches on the chin and cheeks (LOD0 only).
            if l == 0 {
                var z: Float = 4.4
                while z < 6.2 {
                    for dphi: Float in [0, 24, -24, 46, -46] {
                        if abs(dphi) > 30 && z > 5.7 { continue }
                        let jit = (rng.f() - 0.5) * 0.08
                        let p = Self.sec(z + jit, (90 + dphi) * .pi / 180)
                        let nrm = simd_normalize(V3(p.x, p.y - Self.prof(z).c, 0.2))
                        rig.base[l].add(Prim.superellipsoid(V3(0.14, 0.11, 0.14), exponent: 2, subdivisions: 1, material: skin), Xform(translation: p + nrm * 0.015))
                    }
                    z += 0.34
                }
                var zc: Float = 3.9
                while zc < 6.0 {
                    for dphi: Float in [0, 14, -14] {
                        let p = Self.sec(zc + (rng.f() - 0.5) * 0.1, (270 + dphi) * .pi / 180, jaw: true)
                        rig.add(Prim.superellipsoid(V3(0.13, 0.10, 0.13), exponent: 2, subdivisions: 1, material: skin), Xform(translation: p + V3(0, -0.015, 0)), to: "jawLower", lods: 0...0)
                    }
                    zc += 0.5
                }
                // Chin barnacle patch.
                for _ in 0..<9 {
                    let z = 5.2 + rng.f() * 0.9, ph = (270 + (rng.f() - 0.5) * 36) * Float.pi / 180
                    let p = Self.sec(z, ph, jaw: true)
                    let sz = 0.06 + 0.08 * rng.f()
                    rig.add(Prim.superellipsoid(V3(sz, sz * 0.7, sz), exponent: 2, subdivisions: 1, material: barnacle), Xform(translation: p + V3(0, -0.01, 0)), to: "jawLower", lods: 0...0)
                }
                // Cheek patches.
                for side: Float in [1, -1] {
                    for _ in 0..<7 {
                        let z = 3.1 + rng.f() * 0.9
                        let ph = (side > 0 ? 190 + (rng.f() - 0.5) * 30 : 350 + (rng.f() - 0.5) * 30)
                        let p = Self.sec(z, ph * .pi / 180)
                        let sz = 0.05 + 0.07 * rng.f()
                        rig.base[l].add(Prim.superellipsoid(V3(sz, sz * 0.7, sz), exponent: 2, subdivisions: 1, material: barnacle),
                                        Xform(translation: p))
                    }
                }
            }
        }
        rig.states = [
            RigState("rest"),
            RigState("fluke-up", ["tail": 1]),
            RigState("fluke-down", ["tail": -1]),
            RigState("flippers-fwd", ["flipper": 1]),
            RigState("flippers-back", ["flipper": -1]),
            RigState("open", ["jaw": 1]),
        ]
        return rig
    }
}
