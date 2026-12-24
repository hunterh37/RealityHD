import simd
import Foundation

/// Moon wolf, 30 m giant wolf with a silver-grey coat, charcoal saddle, tufted fur strips, long muzzle with a hinged jaw, ears,
/// bushy tail and amber eyes. Standing height at the shoulder 21 m, head tip 32 m when howling. Facing +Z, up +Y, origin on the
/// ground under the chest.
/// Joints: `howl` 0...1 (head and neck rise 66 degrees, jaw opens 36 degrees), `walk` 0...1 (gait phase: legs sweep back through
/// the stance, diagonal pairs half a cycle apart, wrap to 0 resets the swing), `eye` 0...1 (dark below 0.15, ember to 0.5,
/// bright amber with a point light each above) and `tail` -1...1 (tail sways about the vertical axis, tip follows further).
public struct MoonWolf: RealArticulated {
    public static let id = "moon-wolf"
    public static let summary = "30 m moon wolf with silver-grey tufted fur, charcoal saddle, long muzzle with hinged jaw, bushy tail, amber eyes and joints howl, walk, eye, tail."
    public static let tags = ["prop", "animal", "creature", "wolf", "monster", "night", "outdoor", "articulated", "centered-origin"]
    public static let budget = 14_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 55, elevation: 8, distance: 1.2, studio: true)

    /// Body, neck and head skin.
    public var coat: MaterialKey = "fauna.fur:7E858F"
    /// Leg skin.
    public var legs: MaterialKey = "fauna.fur:5E636B"
    /// Tail skin.
    public var tailSkin: MaterialKey = "fauna.fur:6A7079"
    /// Pale fur tufts on flanks, belly, chest, legs.
    public var tuftSilver: MaterialKey = "fauna.fur:B7BDC6"
    /// Charcoal tufts on the back, mane and tail, and the ears.
    public var tuftCharcoal: MaterialKey = "fauna.fur:30343B"
    /// Nose pad.
    public var nose: MaterialKey = "leather.black"
    /// Fangs and teeth.
    public var tooth: MaterialKey = "quartz"
    /// Eyeball at rest.
    public var eyeDark: MaterialKey = "plastic.gloss:1B1208"
    /// Eyes when `eye` is 0.15 or more.
    public var eyeEmber: MaterialKey = "emissive.ember"
    /// Eyes when `eye` is 0.5 or more.
    public var eyeGlow: MaterialKey = "emissive.amber"
    public init() {}

    private struct Rng {
        var s: UInt64
        mutating func f() -> Float {
            s = s &* 6364136223846793005 &+ 1442695040888963407
            return Float((s >> 40) & 0xFFFFFF) / Float(0x1000000)
        }
    }

    // MARK: Curves (x, y, z, radius), Catmull-Rom

    private static func cr(_ k: [V4], _ u: Float) -> V4 {
        let n = k.count - 1
        let f = min(max(u, 0), 1) * Float(n)
        let i = min(Int(f), n - 1)
        let t = f - Float(i)
        let p0 = k[max(0, i - 1)], p1 = k[i], p2 = k[i + 1], p3 = k[min(n, i + 2)]
        let t2 = t * t, t3 = t2 * t
        var out = V4()
        for axis in 0..<4 {
            let a = 2 * p1[axis]
            let b = (p2[axis] - p0[axis]) * t
            let c = (2 * p0[axis] - 5 * p1[axis] + 4 * p2[axis] - p3[axis]) * t2
            let d = (3 * p1[axis] - p0[axis] - 3 * p2[axis] + p3[axis]) * t3
            out[axis] = (a + b + c + d) * 0.5
        }
        return out
    }

    private static func xyz(_ v: V4) -> V3 { V3(v.x, v.y, v.z) }

    private static func tangent(_ k: [V4], _ u: Float) -> V3 {
        (xyz(cr(k, min(1, u + 0.01))) - xyz(cr(k, max(0, u - 0.01)))).normalized
    }

    private static func samples(_ k: [V4], _ n: Int, _ u0: Float = 0, _ u1: Float = 1) -> (path: [V3], radii: [Float]) {
        var p: [V3] = [], r: [Float] = []
        for i in 0..<n {
            let c = cr(k, u0 + (u1 - u0) * Float(i) / Float(n - 1))
            p.append(xyz(c)); r.append(max(0.05, c.w))
        }
        return (p, r)
    }

    /// Torso from rump to chest, cross-section scaled to bodyWidth in X.
    private static let bodyKeys: [V4] = [
        V4(0, 15.9, -12.8, 0.8), V4(0, 16.4, -10.5, 3.2), V4(0, 16.3, -7.5, 4.7), V4(0, 15.6, -4.0, 4.3),
        V4(0, 15.2, -1.0, 3.9), V4(0, 15.6, 2.0, 4.9), V4(0, 15.9, 5.0, 5.6), V4(0, 15.0, 8.0, 5.0),
        V4(0, 14.3, 9.6, 3.4), V4(0, 13.8, 10.6, 1.0),
    ]
    private static let bodyWidth: Float = 0.74

    /// Neck and head from the neck base to the nose.
    private static let neckKeys: [V4] = [
        V4(0, 17.2, 5.5, 3.4), V4(0, 19.8, 9.0, 3.0), V4(0, 22.2, 12.2, 2.8), V4(0, 22.9, 15.0, 2.6),
        V4(0, 22.2, 17.5, 1.5), V4(0, 21.6, 20.0, 1.15), V4(0, 21.3, 21.8, 0.85),
    ]
    private static let headWidth: Float = 0.85
    private static let neckPivot = V3(0, 17.2, 5.5)
    private static let jawPivot = V3(0, 21.4, 14.2)
    private static let jawKeys: [V4] = [V4(0, 21.3, 14.2, 0.75), V4(0, 20.6, 17.5, 0.85), V4(0, 20.4, 20.8, 0.5)]

    /// Tail from root to tip, split at u 0.5.
    private static let tailKeys: [V4] = [
        V4(0, 16.5, -11.5, 1.4), V4(0, 15.2, -15.5, 2.1), V4(0, 12.5, -19.0, 2.5), V4(0, 9.0, -21.5, 2.3), V4(0, 5.5, -22.5, 0.9),
    ]
    private static let tailPivot = V3(0, 16.5, -11.5)
    private static var tailMid: V3 { xyz(cr(tailKeys, 0.5)) }

    private struct Leg {
        var name: String
        var hip: V3
        var knee: V3
        var upper: [V4]
        var lower: [V4]
        var phaseA: Bool
    }

    private static func leg(front: Bool, side s: Float) -> Leg {
        if front {
            let up = [V4(s * 2.6, 14.6, 5.0, 1.7), V4(s * 2.7, 11.0, 5.2, 1.6), V4(s * 2.7, 7.6, 5.0, 1.2)]
            let lo = [V4(s * 2.7, 7.6, 5.0, 1.2), V4(s * 2.75, 4.0, 5.3, 0.95), V4(s * 2.75, 1.4, 5.6, 0.85), V4(s * 2.75, 0.8, 6.9, 0.8)]
            // Front-left and hind-right swing together.
            return Leg(name: s > 0 ? "FL" : "FR", hip: V3(s * 2.6, 13.5, 5.0), knee: V3(s * 2.7, 7.6, 5.0), upper: up, lower: lo, phaseA: s > 0)
        }
        let up = [V4(s * 2.9, 14.2, -8.0, 1.9), V4(s * 3.0, 11.0, -7.6, 2.0), V4(s * 3.0, 8.0, -6.6, 1.3)]
        let lo = [V4(s * 3.0, 8.0, -6.6, 1.3), V4(s * 3.0, 4.5, -8.8, 0.95), V4(s * 3.0, 1.6, -8.3, 0.85), V4(s * 3.0, 0.8, -7.2, 0.8)]
        return Leg(name: s > 0 ? "HL" : "HR", hip: V3(s * 2.9, 13.5, -8.0), knee: V3(s * 3.0, 8.0, -6.6), upper: up, lower: lo, phaseA: s < 0)
    }

    // MARK: Fur

    /// Tapered fur tufts (two quads and a tip, 3 triangles) scattered on a tube. `lean` is +1 to lie along the curve direction,
    /// -1 against it. Top-facing tufts go charcoal, the rest silver.
    private static func tufts(_ silver: inout Surface, _ dark: inout Surface, curve: [V4], xs: Float, u0: Float, u1: Float,
                              count: Int, length: Float, lean: Float, darkAbove: Float, rng: inout Rng) {
        for _ in 0..<count {
            let u = u0 + (u1 - u0) * rng.f()
            let a = rng.f() * 2 * .pi
            let c = cr(curve, u)
            let t = tangent(curve, u)
            var n1 = simd_cross(t, V3(1, 0, 0))
            if simd_length(n1) < 0.2 { n1 = simd_cross(t, V3(0, 1, 0)) }
            n1 = n1.normalized
            let n2 = simd_cross(t, n1)
            let radial = n1 * cos(a) + n2 * sin(a)
            let outward = V3(radial.x / xs, radial.y, radial.z).normalized
            let base = xyz(c) + V3(radial.x * xs, radial.y, radial.z) * c.w - outward * 0.15
            let dir = (outward * 0.5 + t * lean * 0.9 + V3(0, -0.12, 0)).normalized
            let len = length * (0.7 + 0.6 * rng.f())
            let wid = len * 0.24
            let side = simd_cross(dir, outward).normalized
            let bend = side * (rng.f() - 0.5) * len * 0.25
            let mid = base + dir * len * 0.5 + outward * len * 0.06 + bend * 0.5
            let tip = base + dir * len + V3(0, -0.16 * len, 0) + bend
            if outward.y > darkAbove {
                addTuft(&dark, base, side, wid, mid, tip, outward)
            } else {
                addTuft(&silver, base, side, wid, mid, tip, outward)
            }
        }
    }

    private static func addTuft(_ s: inout Surface, _ base: V3, _ side: V3, _ wid: Float, _ mid: V3, _ tip: V3, _ n: V3) {
        let i0 = s.add(base - side * wid * 0.5, n, V2(0, 0), extra: V2(0, 0))
        let i1 = s.add(base + side * wid * 0.5, n, V2(1, 0), extra: V2(0, 0))
        let i2 = s.add(mid - side * wid * 0.4, n, V2(0, 0.5), extra: V2(0.5, 0))
        let i3 = s.add(mid + side * wid * 0.4, n, V2(1, 0.5), extra: V2(0.5, 0))
        let i4 = s.add(tip, n, V2(0.5, 1), extra: V2(1, 0))
        s.tri(i0, i1, i3); s.tri(i0, i3, i2); s.tri(i2, i3, i4)
    }

    private static func finish(_ s: inout Surface) { if !s.isEmpty { s.computeTangents() } }

    private static func sphere(_ r: Float, segments: Int, rings: Int, material: MaterialKey) -> Surface {
        var profile: [V2] = []
        for j in 0...rings {
            let phi = Float(j) / Float(rings) * .pi
            profile.append(V2(max(0.001, r * sin(phi)), -r * cos(phi)))
        }
        return Prim.lathe(profile, segments: segments, seamTile: 0.5, material: material)
    }

    // MARK: Rig

    public func rig(seed: UInt64) -> Rig {
        var rig = Rig(name: Self.id, lods: 2, switchDistances: [140])
        let X = V3(1, 0, 0), Y = V3(0, 1, 0)
        var rng = Rng(s: seed &* 2654435761 &+ 61)

        // Drivers first so mimics resolve.
        _ = rig.part("howl", pivot: .zero, joint: .hinge(axis: X, 0...1, duration: 1.8))
        _ = rig.part("walk", pivot: .zero, joint: .hinge(axis: X, 0...1, duration: 1.1))
        _ = rig.part("eye", pivot: .zero, joint: .hinge(axis: X, 0...1, duration: 0.5))
        _ = rig.part("tail", pivot: .zero, joint: .hinge(axis: X, -1...1, duration: 1.6))

        _ = rig.part("body", pivot: .zero, joint: .fixed)

        let legs = [Self.leg(front: true, side: 1), Self.leg(front: true, side: -1), Self.leg(front: false, side: 1), Self.leg(front: false, side: -1)]
        for g in legs {
            let ratio: Float = g.phaseA ? -56 : 56
            let off: Float = g.phaseA ? 28 : -28
            _ = rig.part("hip\(g.name)", parent: "body", pivot: g.hip, joint: Joint(.revolute, axis: X, range: -30...30, mimic: .init("walk", ratio: ratio, offset: off)))
            _ = rig.part("knee\(g.name)", parent: "hip\(g.name)", pivot: g.knee,
                         joint: Joint(.revolute, axis: X, range: 0...40, mimic: .init("walk", ratio: g.phaseA ? 35 : -35, offset: g.phaseA ? 0 : 35)))
        }

        _ = rig.part("head", parent: "body", pivot: Self.neckPivot, joint: Joint(.revolute, axis: X, range: -70...0, mimic: .init("howl", ratio: -66)))
        _ = rig.part("jaw", parent: "head", pivot: Self.jawPivot, joint: Joint(.revolute, axis: X, range: 0...40, mimic: .init("howl", ratio: 36)))
        _ = rig.part("eyes", parent: "head", pivot: .zero, joint: .fixed, options: 3)
        rig.optionLinks = [RigOptionLink(part: "eyes", joint: "eye", thresholds: [0.15, 0.5])]

        _ = rig.part("tailA", parent: "body", pivot: Self.tailPivot, joint: Joint(.revolute, axis: Y, range: -40...40, mimic: .init("tail", ratio: 28)))
        _ = rig.part("tailB", parent: "tailA", pivot: Self.tailMid, joint: Joint(.revolute, axis: Y, range: -40...40, mimic: .init("tail", ratio: 22)))

        for l in 0..<2 {
            let hi = l == 0
            let bodyN = hi ? 64 : 32, bodySides = hi ? 48 : 24
            let neckN = hi ? 24 : 12, neckSides = hi ? 32 : 16
            let legSides = hi ? 20 : 12
            let tailN = hi ? 8 : 5, tailSides = hi ? 20 : 12
            let fur: Float = hi ? 1 : 0.3
            let furLen: Float = hi ? 1 : 1.5

            // Torso.
            let b = Self.samples(Self.bodyKeys, bodyN)
            rig.add(Prim.tube(b.path, radii: b.radii, sides: bodySides, seamTile: 2.0, material: coat, capEnd: true),
                    Xform(scale: V3(Self.bodyWidth, 1, 1)), to: "body", lods: l...l)
            var sBody = Surface(material: tuftSilver), dBody = Surface(material: tuftCharcoal)
            Self.tufts(&sBody, &dBody, curve: Self.bodyKeys, xs: Self.bodyWidth, u0: 0.03, u1: 0.97, count: Int(330 * fur),
                       length: 1.7 * furLen, lean: -1, darkAbove: 0.3, rng: &rng)
            Self.finish(&sBody); Self.finish(&dBody)
            rig.add(sBody, to: "body", lods: l...l); rig.add(dBody, to: "body", lods: l...l)

            // Legs: upper in hip part, lower in knee part, with a few tufts each.
            for g in legs {
                let up = Self.samples(g.upper, hi ? 7 : 4), lo = Self.samples(g.lower, hi ? 8 : 5)
                rig.add(Prim.tube(up.path, radii: up.radii, sides: legSides, seamTile: 1.0, material: self.legs, capEnd: false), to: "hip\(g.name)", lods: l...l)
                rig.add(Prim.tube(lo.path, radii: lo.radii, sides: legSides, seamTile: 1.0, material: self.legs, capEnd: true), to: "knee\(g.name)", lods: l...l)
                var s1 = Surface(material: tuftSilver), d1 = Surface(material: tuftCharcoal)
                Self.tufts(&s1, &d1, curve: g.upper, xs: 1, u0: 0.1, u1: 0.95, count: Int(10 * fur), length: 1.2 * furLen, lean: 1, darkAbove: 0.9, rng: &rng)
                Self.finish(&s1)
                rig.add(s1, to: "hip\(g.name)", lods: l...l)
                var s2 = Surface(material: tuftSilver), d2 = Surface(material: tuftCharcoal)
                Self.tufts(&s2, &d2, curve: g.lower, xs: 1, u0: 0.0, u1: 0.7, count: Int(6 * fur), length: 0.9 * furLen, lean: 1, darkAbove: 0.9, rng: &rng)
                Self.finish(&s2)
                rig.add(s2, to: "knee\(g.name)", lods: l...l)
            }

            // Neck and head, muzzle tapering to the nose.
            let n = Self.samples(Self.neckKeys, neckN)
            rig.add(Prim.tube(n.path, radii: n.radii, sides: neckSides, seamTile: 1.5, material: coat, capEnd: true),
                    Xform(scale: V3(Self.headWidth, 1, 1)), to: "head", lods: l...l)
            var sHead = Surface(material: tuftSilver), dHead = Surface(material: tuftCharcoal)
            Self.tufts(&sHead, &dHead, curve: Self.neckKeys, xs: Self.headWidth, u0: 0.02, u1: 0.38, count: Int(70 * fur),
                       length: 2.0 * furLen, lean: -1, darkAbove: 0.1, rng: &rng)
            Self.tufts(&sHead, &dHead, curve: Self.neckKeys, xs: Self.headWidth, u0: 0.38, u1: 0.8, count: Int(24 * fur),
                       length: 0.7 * furLen, lean: -1, darkAbove: 0.3, rng: &rng)
            Self.finish(&sHead); Self.finish(&dHead)
            rig.add(sHead, to: "head", lods: l...l); rig.add(dHead, to: "head", lods: l...l)

            // Nose pad.
            let nosePt = Self.cr(Self.neckKeys, 1)
            rig.add(Self.sphere(0.8, segments: hi ? 24 : 12, rings: hi ? 8 : 4, material: nose),
                    Xform(translation: Self.xyz(nosePt) + V3(0, 0.05, -0.1), scale: V3(0.85, 0.7, 0.8)), to: "head", lods: l...l)

            // Ears: flattened cones, charcoal.
            for side: Float in [1, -1] {
                let cone = Prim.lathe([V2(0.95, 0), V2(0.7, 1.4), V2(0.3, 2.7), V2(0, 3.4)], segments: hi ? 16 : 8, seamTile: 0.5, material: tuftCharcoal)
                let dirE = V3(side * 0.28, 0.93, -0.25).normalized
                rig.add(cone, Xform(translation: V3(side * 1.45, 24.2, 12.6), rotation: simd_quatf(from: Y, to: dirE), scale: V3(0.45, 1, 1)), to: "head", lods: l...l)
            }

            // Upper fangs and teeth along the muzzle sides.
            var teeth = Surface(material: tooth)
            for (i, z) in [Float(17.9), 18.7, 19.5, 20.3].enumerated() {
                let r = Self.cr(Self.neckKeys, 0.74 + Float(i) * 0.07)
                let big = i == 0
                let h: Float = big ? 1.4 : 0.55
                let cone = Prim.lathe([V2(big ? 0.28 : 0.16, 0), V2(0, h)], segments: hi ? 8 : 5, seamTile: 0.2, material: tooth)
                for side: Float in [1, -1] {
                    teeth.append(cone, Xform(translation: V3(side * r.w * Self.headWidth * 0.7, r.y - r.w * 0.8, z), rotation: simd_quatf(angle: .pi, axis: X)))
                }
            }
            rig.add(teeth, to: "head", lods: l...l)

            // Jaw with lower fangs.
            let jw = Self.samples(Self.jawKeys, hi ? 10 : 5)
            rig.add(Prim.tube(jw.path, radii: jw.radii, sides: hi ? 20 : 10, seamTile: 1.0, material: coat, capEnd: true),
                    Xform(scale: V3(Self.headWidth, 1, 1)), to: "jaw", lods: l...l)
            var jt = Surface(material: tooth)
            for (i, u) in [Float(0.55), 0.75, 0.95].enumerated() {
                let r = Self.cr(Self.jawKeys, u)
                let big = i == 2
                let cone = Prim.lathe([V2(big ? 0.26 : 0.15, 0), V2(0, big ? 1.2 : 0.5)], segments: hi ? 8 : 5, seamTile: 0.2, material: tooth)
                for side: Float in [1, -1] {
                    jt.append(cone, Xform(translation: V3(side * r.w * Self.headWidth * 0.65, r.y + r.w * 0.7, r.z)))
                }
            }
            rig.add(jt, to: "jaw", lods: l...l)

            // Eyes: dark, ember, amber, same shapes. Lights on the lit options.
            let ec = Self.cr(Self.neckKeys, 0.66)
            let a: Float = 60 * .pi / 180
            for side: Float in [1, -1] {
                let pos = V3(side * ec.w * Self.headWidth * sin(a), ec.y + ec.w * cos(a), ec.z)
                let out = V3(side * sin(a), cos(a) * 0.6, 0.55).normalized
                let ball = Self.sphere(0.52, segments: hi ? 16 : 8, rings: hi ? 8 : 4, material: eyeDark)
                let xf = Xform(translation: pos + out * 0.05, scale: V3(0.7, 0.85, 1.1))
                rig.add(ball, xf, to: "eyes", option: 0, lods: l...l)
                rig.add(Self.sphere(0.52, segments: hi ? 16 : 8, rings: hi ? 8 : 4, material: eyeEmber), xf, to: "eyes", option: 1, lods: l...l)
                rig.add(Self.sphere(0.52, segments: hi ? 16 : 8, rings: hi ? 8 : 4, material: eyeGlow), xf, to: "eyes", option: 2, lods: l...l)
                if hi {
                    let nm = side > 0 ? "L" : "R"
                    rig.lights.append(RigLight(name: "eyeEmber\(nm)", part: "eyes", option: 1, position: pos + out * 1.2, direction: out,
                                               color: V3(1, 0.35, 0.08), intensity: 120, attenuationRadius: 18))
                    rig.lights.append(RigLight(name: "eyeGlow\(nm)", part: "eyes", option: 2, position: pos + out * 1.2, direction: out,
                                               color: V3(1, 0.62, 0.2), intensity: 1000, attenuationRadius: 40))
                }
            }

            // Tail in two segments, bushy with long tufts.
            let t1 = Self.samples(Self.tailKeys, tailN, 0, 0.5), t2 = Self.samples(Self.tailKeys, tailN, 0.5, 1)
            rig.add(Prim.tube(t1.path, radii: t1.radii, sides: tailSides, seamTile: 1.5, material: tailSkin, capEnd: false), to: "tailA", lods: l...l)
            rig.add(Prim.tube(t2.path, radii: t2.radii, sides: tailSides, seamTile: 1.5, material: tailSkin, capEnd: true), to: "tailB", lods: l...l)
            for (part, u0, u1) in [("tailA", Float(0.02), Float(0.5)), ("tailB", Float(0.5), Float(0.99))] {
                var st = Surface(material: tuftSilver), dt = Surface(material: tuftCharcoal)
                Self.tufts(&st, &dt, curve: Self.tailKeys, xs: 1, u0: u0, u1: u1, count: Int(40 * fur), length: 2.4 * furLen, lean: 1, darkAbove: 0.2, rng: &rng)
                Self.finish(&st); Self.finish(&dt)
                rig.add(st, to: part, lods: l...l); rig.add(dt, to: part, lods: l...l)
            }
        }

        rig.states = [
            RigState("rest"),
            RigState("stride", ["walk": 0.5]),
            RigState("alert", ["eye": 0.3], options: ["eyes": 1]),
            RigState("howl", ["howl": 1, "eye": 1, "tail": 0.3], options: ["eyes": 2]),
            RigState("tail-left", ["tail": -1]),
            RigState("tail-right", ["tail": 1]),
        ]
        rig.defaultState = "rest"
        return rig
    }
}
