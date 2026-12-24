import simd
import Foundation

/// Head of the Charles octuple sculling shell, 17 m long: glossy clearcoated team-color hull with a carbon
/// interior, rail and decks, eight sliding seats on carbon tracks, eight rowers (torso, arms, legs), carbon
/// riggers with steel pins, sixteen 3.7 m carbon sculls with painted blades, and a coxswain in the stern.
/// Bow toward +Z, port = +X, base of the hull at y = 0 (waterline about y = 0.07).
///
/// Articulation: the rest pose is the catch. Drive joints `stroke` (0 catch ... 1 finish) and `recover`
/// (0 drive, 1 recovery: blades feather) move every oar swing, seat slide, torso lean, arm and leg of the
/// crew in sync. States: catch, drive, finish, recovery. `ScullingShell.strokePose(_:)` maps a cycle phase
/// to the two joint values.
public struct ScullingShell: RealArticulated {
    public static let id = "sculling-shell"
    public static let summary = "17 m eight-rower sculling shell with 16 sculls, sliding seats, articulated rowers and a coxswain."
    public static let tags = ["prop", "vehicle", "boat", "river", "sports", "articulated"]
    public static let budget = 14000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 38, elevation: 24, distance: 0.8)

    /// Hull length (m), bow toward +Z.
    public var length: Float = 17.0
    /// Hull beam at the gunwale (m).
    public var beam: Float = 0.60
    /// Hull, blade and suit color (sRGB hex).
    public var teamColor: UInt32 = 0xA51C30
    /// Blade tip band color (sRGB hex).
    public var bladeTip: UInt32 = 0xF2F0EA
    /// Distance between seats (m).
    public var seatPitch: Float = 0.943
    public init() {}

    /// Joint values for a stroke cycle phase 0...1: drive (stroke 0 to 1) takes the first 40 %, recovery the rest.
    public static func strokePose(_ phase: Float) -> [String: Float] {
        let p = phase - floor(phase)
        func ease(_ x: Float) -> Float { let c = min(max(x, 0), 1); return c * c * (3 - 2 * c) }
        if p < 0.4 { return ["stroke": ease(p / 0.4), "recover": 0] }
        let q = (p - 0.4) / 0.6
        return ["stroke": 1 - ease(q), "recover": ease(min(1, q * 6)) * (1 - ease(max(0, (q - 0.9) * 10)))]
    }

    // MARK: Layout

    static let seats = 8
    static let hipY: Float = 0.255
    static let torsoLen: Float = 0.52
    static let slide: Float = 0.58
    static let leanCatch: Float = -30, leanFinish: Float = 22
    static let thigh: Float = 0.44, shin: Float = 0.45, upper: Float = 0.29, fore: Float = 0.28
    static let pinX: Float = 0.80, pinY: Float = 0.37
    static let thetaCatch: Float = 60, thetaFinish: Float = -30
    static let tilt: Float = 5
    static let inboard: Float = 0.9, outboard: Float = 2.8, grip: Float = 0.78
    static let coxZ: Float = -5.4

    func seatZ(_ i: Int) -> Float { 5.3 - Float(i) * seatPitch }
    func hex(_ c: UInt32) -> String { String(format: "%06X", c) }

    // Hull shape, t = z / (length / 2).
    func halfBeam(_ t: Float) -> Float { max(0.003, beam / 2 * pow(max(0, 1 - pow(abs(t), 3.2)), 0.5)) }
    func keel(_ t: Float) -> Float { 0.05 * pow(max(0, (abs(t) - 0.8) / 0.2), 2) }
    func top(_ t: Float) -> Float { 0.26 + 0.05 * pow(abs(t), 3) }
    func hullPoint(_ t: Float, _ phi: Float, inset: Float = 0) -> V3 {
        let b = max(0.002, halfBeam(t) - inset), k = keel(t), h = top(t) - k
        let y = k + inset + (h - inset) * (1 - pow(abs(cos(phi)), 0.5))
        return V3(b * sin(phi), y, t * length / 2)
    }

    func ang(_ dy: Float, _ dz: Float) -> Float { atan2(dz, dy) }
    func deg(_ r: Float) -> Float { r * 180 / .pi }
    func rad(_ d: Float) -> Float { d * .pi / 180 }

    /// Two-bone IK in the (y, z) plane. Returns the middle joint for the given bend side.
    func ik(_ s: V2, _ t: V2, _ a: Float, _ b: Float, _ sign: Float) -> V2 {
        let d0 = t - s
        let d = min(max(simd_length(d0), 0.05), a + b - 0.002)
        let c = min(1, max(-1, (a * a + d * d - b * b) / (2 * a * d)))
        let ang = atan2(d0.y, d0.x) + sign * acos(c)
        return s + V2(cos(ang), sin(ang)) * a
    }

    /// Outward direction of a scull of side s (+1 port) at swing angle theta (degrees forward of abeam).
    func oarDir(_ s: Float, _ theta: Float) -> V3 {
        let t = rad(theta), k = rad(Self.tilt)
        return V3(s * cos(t) * cos(k), -sin(k), sin(t) * cos(k))
    }

    func sphere(_ r: Float, seg: Int, rings: Int, mat: MaterialKey, from: Float = -90) -> Surface {
        var p: [V2] = []
        for i in 0...rings {
            let a = rad(from + (90 - from) * Float(i) / Float(rings))
            p.append(V2(max(r * cos(a), 0.0004), r * sin(a)))
        }
        var s = Prim.lathe(p, segments: seg, seamTile: 1.5, material: mat)
        if r == 1 { s.uvs = s.uvs.map { $0 * 0.1 }; s.computeTangents() }   // unit sphere later scaled to about 0.1 m
        return s
    }

    func oriented(_ s: Surface, _ center: (V3) -> V3) -> Surface {
        var o = s
        WoodParts.orientOutward(&o, center: center)
        o.recomputeNormals(weldSeams: true)
        o.computeTangents()
        return o
    }

    // MARK: Rig

    public func rig(seed: UInt64) -> Rig {
        var rng = SeededRNG(seed: seed)
        var rig = Rig(name: Self.id, lods: 2, switchDistances: [14])
        let hull = "plastic.gloss:" + hex(teamColor)
        let tip = "plastic.gloss:" + hex(bladeTip)
        let suit = "fabric.nylon:" + hex(teamColor)
        let carbon: MaterialKey = "composite.carbon", black: MaterialKey = "plastic.black"
        let alu: MaterialKey = "metal.aluminum-brushed", steel: MaterialKey = "metal.steel"
        let tones: [UInt32] = [0xD9A88A, 0xB98260, 0x8A5A3C, 0xEBC3A5, 0x6B4430, 0xC99573, 0xA06F4D, 0xE2B697]
        let hairs: [UInt32] = [0x2A1C14, 0x5A3A1E, 0x151210, 0xA8793A, 0x3A2A1C, 0x6A4A28, 0x1E1612, 0x8A6030]
        let X = V3(1, 0, 0), Y = V3(0, 1, 0)
        let L2 = length / 2
        let skinMats = (0..<Self.seats).map { _ in rng.pick(tones) }
        _ = skinMats

        // Drivers first so mimics resolve.
        _ = rig.part("stroke", pivot: .zero, joint: .hinge(axis: X, 0...1, duration: 1.4))
        _ = rig.part("recover", pivot: .zero, joint: .hinge(axis: X, 0...1, duration: 0.6))

        // Sagittal helper: (y, z) + x -> V3.
        func v3(_ x: Float, _ p: V2) -> V3 { V3(x, p.x, p.y) }

        var armSolve: [(S: V2, E: V2, G: V2, ra: Float, rf: Float)] = []
        _ = armSolve.count; armSolve = []

        for i in 0..<Self.seats {
            let z0 = seatZ(i), n = "r\(i + 1)."
            var r2 = rng.fork(i)
            let skin = "plastic.matte:" + hex(tones[i % tones.count])
            let hair = "plastic.matte:" + hex(hairs[(i * 3 + 1) % hairs.count])
            let hip = V3(0, Self.hipY, z0)
            let lean0 = rad(Self.leanCatch), lean1 = rad(Self.leanFinish)
            let trTorso = deg(lean1 - lean0)

            // Kinematics in the sagittal plane (y, z) at catch (k = 0) and finish (k = 1).
            func shoulder(_ k: Float) -> V2 {
                let l = k == 0 ? lean0 : lean1
                return V2(Self.hipY + Self.torsoLen * cos(l), z0 + Self.slide * k + Self.torsoLen * sin(l))
            }
            func gripAt(_ k: Float) -> V2 {
                let th = k == 0 ? Self.thetaCatch : Self.thetaFinish
                let u = oarDir(1, th)
                return V2(Self.pinY - Self.grip * u.y, z0 - Self.grip * u.z)
            }
            // Arms: bend side chosen so the elbow trails the hand at the finish.
            let eP = ik(shoulder(1), gripAt(1), Self.upper, Self.fore, 1), eM = ik(shoulder(1), gripAt(1), Self.upper, Self.fore, -1)
            let aSign: Float = eP.y > eM.y ? 1 : -1
            let S0 = shoulder(0), E0 = ik(S0, gripAt(0), Self.upper, Self.fore, aSign), G0 = gripAt(0)
            let S1 = shoulder(1), E1 = ik(S1, gripAt(1), Self.upper, Self.fore, aSign), G1 = gripAt(1)
            let al0 = ang(E0.x - S0.x, E0.y - S0.y), al1 = ang(E1.x - S1.x, E1.y - S1.y)
            let de0 = ang(G0.x - E0.x, G0.y - E0.y), de1 = ang(G1.x - E1.x, G1.y - E1.y)
            let rUpper = deg(al1 - al0) - trTorso, rFore = deg(de1 - de0) - deg(al1 - al0)
            // Legs: ankle fixed on the stretcher, knee up.
            let ankle = V2(0.16, z0 - 0.26)
            let hipAt = { (k: Float) in V2(Self.hipY, z0 + Self.slide * k) }
            let kA = ik(hipAt(0), ankle, Self.thigh, Self.shin, 1), kB = ik(hipAt(0), ankle, Self.thigh, Self.shin, -1)
            let lSign: Float = kA.x > kB.x ? 1 : -1
            let K0 = ik(hipAt(0), ankle, Self.thigh, Self.shin, lSign), K1 = ik(hipAt(1), ankle, Self.thigh, Self.shin, lSign)
            let be0 = ang(K0.x - hipAt(0).x, K0.y - hipAt(0).y), be1 = ang(K1.x - hipAt(1).x, K1.y - hipAt(1).y)
            let ga0 = ang(ankle.x - K0.x, ankle.y - K0.y), ga1 = ang(ankle.x - K1.x, ankle.y - K1.y)
            let rThigh = deg(be1 - be0), rShin = deg(ga1 - ga0) - deg(be1 - be0)

            // Parts.
            _ = rig.part(n + "seat", pivot: hip, joint: Joint(.prismatic, axis: V3(0, 0, 1), range: 0...(Self.slide * 1.2), mimic: .init("stroke", ratio: Self.slide)))
            _ = rig.part(n + "torso", parent: n + "seat", pivot: hip, joint: Joint(.revolute, axis: X, range: -10...80, mimic: .init("stroke", ratio: trTorso)))
            let sh0 = v3(0.19, S0)
            _ = rig.part(n + "uarms", parent: n + "torso", pivot: sh0, joint: Joint(.revolute, axis: X, range: -120...120, mimic: .init("stroke", ratio: rUpper)))
            _ = rig.part(n + "farms", parent: n + "uarms", pivot: v3(0.23, E0), joint: Joint(.revolute, axis: X, range: -150...150, mimic: .init("stroke", ratio: rFore)))
            _ = rig.part(n + "thighs", parent: n + "seat", pivot: v3(0, hipAt(0)), joint: Joint(.revolute, axis: X, range: -120...120, mimic: .init("stroke", ratio: rThigh)))
            _ = rig.part(n + "shins", parent: n + "thighs", pivot: v3(0, K0), joint: Joint(.revolute, axis: X, range: -150...150, mimic: .init("stroke", ratio: rShin)))
            for (side, tag) in [(Float(1), "P"), (Float(-1), "S")] {
                let u0 = oarDir(side, Self.thetaCatch)
                let pin = V3(side * Self.pinX, Self.pinY, z0)
                _ = rig.part(n + "swing" + tag, pivot: pin, joint: Joint(.revolute, axis: Y, range: -110...110, mimic: .init("stroke", ratio: side * 90)))
                _ = rig.part(n + "oar" + tag, parent: n + "swing" + tag, pivot: pin, joint: Joint(.revolute, axis: u0, range: -100...100, mimic: .init("recover", ratio: 90)))
            }

            for l in 0..<2 {
                let hi = l == 0
                let sides = hi ? 5 : 4
                func add(_ s: Surface, _ x: Xform = .identity, _ part: String) { rig.add(s, x, to: n + part, lods: l...l) }

                // Seat pad and carriage.
                add(sphere(1, seg: hi ? 8 : 6, rings: 4, mat: black), Xform(translation: V3(0, 0.178, z0), scale: V3(0.13, 0.03, 0.16)), "seat")

                // Torso, neck, head, cap.
                let ringSpec: [(Float, Float, Float, Float)] = [(-0.05, 0.150, 0.110, 0), (0.18, 0.140, 0.100, -0.004),
                                                              (0.30, 0.150, 0.105, -0.01), (0.41, 0.182, 0.118, -0.014), (0.49, 0.190, 0.110, -0.01), (0.55, 0.120, 0.078, -0.004)]
                let np = hi ? 8 : 6
                let rings: [[V3]] = ringSpec.map { sp in (0..<np).map { k in let a = 2 * Float.pi * Float(k) / Float(np); return V3(sp.1 * cos(a), sp.0, sp.3 + sp.2 * sin(a)) } }
                let torso = oriented(Prim.loft(rings, capStart: true, capEnd: true, material: suit)) { p in V3(0, p.y, 0) }
                let tx = Xform(translation: hip, rotation: simd_quatf(angle: lean0, axis: X))
                add(torso, tx, "torso")
                add(Prim.tube([V3(0, 0.52, 0), V3(0, 0.64, -0.018)].map { tx.point($0 - V3(0, 0, 0) ) }, radii: [0.056, 0.05], sides: hi ? 10 : 6, seamTile: 0.1, material: skin, capEnd: false), .identity, "torso")
                let headC = tx.point(V3(0, 0.745, -0.03))
                let headX = Xform(translation: headC, rotation: simd_quatf(angle: lean0 * 0.4, axis: X), scale: V3(0.092, 0.120, 0.104))
                add(sphere(1, seg: hi ? 8 : 6, rings: hi ? 4 : 3, mat: skin), headX, "torso")
                add(sphere(1, seg: hi ? 10 : 7, rings: 2, mat: hair, from: -5), Xform(translation: headC + V3(0, 0.004, 0.006), rotation: headX.rotation, scale: V3(0.097, 0.125, 0.109)), "torso")

                // Arms (both sides mirrored; hands grip the sculls).
                for s: Float in [1, -1] {
                    add(Prim.tube([v3(s * 0.19, S0), v3(s * 0.23, E0)], radii: [0.052, 0.042], sides: sides, seamTile: 0.1, material: suit, capEnd: true), .identity, "uarms")
                    add(sphere(0.056, seg: hi ? 6 : 5, rings: 3, mat: suit), Xform(translation: v3(s * 0.19, S0)), "uarms")
                    add(Prim.tube([v3(s * 0.23, E0), v3(s * 0.27, G0)], radii: [0.040, 0.030], sides: sides, seamTile: 0.1, material: skin, capEnd: true), .identity, "farms")
                    add(sphere(0.042, seg: hi ? 6 : 5, rings: 3, mat: skin), Xform(translation: v3(s * 0.23, E0)), "farms")
                    add(sphere(0.038, seg: hi ? 6 : 5, rings: 3, mat: skin), Xform(translation: v3(s * 0.27, G0), scale: V3(1, 0.9, 1.1)), "farms")
                }
                // Legs.
                for s: Float in [1, -1] {
                    let hp = v3(s * 0.10, hipAt(0)), kn = v3(s * 0.10, K0), an = v3(s * 0.10, ankle)
                    add(Prim.tube([hp, kn], radii: [0.088, 0.060], sides: sides + 1, seamTile: 0.1, material: suit, capEnd: true), .identity, "thighs")
                    add(sphere(0.062, seg: hi ? 6 : 5, rings: 3, mat: skin), Xform(translation: kn), "shins")
                    add(Prim.tube([kn, an], radii: [0.058, 0.040], sides: sides, seamTile: 0.1, material: skin, capEnd: true), .identity, "shins")
                }

                // Sculls.
                for (side, tag) in [(Float(1), "P"), (Float(-1), "S")] {
                    let u = oarDir(side, Self.thetaCatch)
                    let pin = V3(side * Self.pinX, Self.pinY, z0)
                    func at(_ t: Float) -> V3 { pin + u * t }
                    let axisC: (V3) -> V3 = { p in pin + u * simd_dot(p - pin, u) }
                    // Sleeve and button on the swing part.
                    let q = simd_quatf(from: Y, to: u)
                    add(Prim.tube([at(-0.02), at(0.22)], radii: [0.028, 0.034], sides: hi ? 8 : 5, seamTile: 0.1, material: black, capEnd: true), .identity, "swing" + tag)
                    // Shaft, handle.
                    let ts: [Float] = [-0.78, 0.3, 1.4, 2.35]
                    let rs: [Float] = [0.0165, 0.0245, 0.0215, 0.0185]
                    add(Prim.tube(ts.map(at), radii: rs, sides: hi ? 6 : 5, seamTile: 0.05, material: carbon, capEnd: false), .identity, "oar" + tag)
                    add(Prim.tube([at(-0.60), at(-0.76), at(-0.90)], radii: [0.0195, 0.0195, 0.0185], sides: hi ? 6 : 5, seamTile: 0.05, material: black, capEnd: true), .identity, "oar" + tag)
                    // Blade: hatchet spoon, painted team color with a white tip band.
                    let nrm = simd_normalize(simd_cross(Y, u)), wd = simd_normalize(simd_cross(u, nrm))
                    func ring(_ tau: Float) -> [V3] {
                        let t = 2.30 + 0.50 * tau
                        let w = (0.060 + 0.135 * smoothstep(0, 0.4, tau)) * (1 - 0.5 * pow(max(0, (tau - 0.82) / 0.18), 2))
                        let c = at(t), m = hi ? 3 : 2
                        var pts: [V3] = []
                        for j in 0...m { let v = -1 + 2 * Float(j) / Float(m); pts.append(c + wd * (v * w / 2) + nrm * (0.0045 + 0.020 * v * v * smoothstep(0, 0.4, tau))) }
                        for j in 0...m { let v = 1 - 2 * Float(j) / Float(m); pts.append(c + wd * (v * w / 2) + nrm * (-0.0045 + 0.020 * v * v * smoothstep(0, 0.4, tau))) }
                        return pts
                    }
                    let taus: [Float] = hi ? [0, 0.3, 0.6, 0.80] : [0, 0.4, 0.8]
                    let tipT: [Float] = hi ? [0.80, 1.0] : [0.8, 1.0]
                    add(oriented(Prim.loft(taus.map(ring), capStart: true, capEnd: false, material: hull), axisC), .identity, "oar" + tag)
                    add(oriented(Prim.loft(tipT.map(ring), capStart: false, capEnd: true, material: tip), axisC), .identity, "oar" + tag)
                }
                _ = r2.float()
            }
        }

        // Fixed geometry: hull, decks, rail, tracks, stretchers, riggers, pins, coxswain.
        for l in 0..<2 {
            let hi = l == 0
            var m = Model(name: Self.id)
            let nx = hi ? 26 : 14, np = hi ? 8 : 6
            var outer: [[V3]] = [], inner: [[V3]] = [], uvs: [[V2]] = []
            for i in 0...nx {
                let t = -cos(Float(i) / Float(nx) * .pi)
                var ro: [V3] = [], ri: [V3] = [], uv: [V2] = []
                for j in 0...np {
                    let phi = (Float(j) / Float(np) * 2 - 1) * .pi / 2
                    ro.append(hullPoint(t, phi)); ri.append(hullPoint(t, phi, inset: 0.004)); uv.append(V2(t * L2, phi * 0.3))
                }
                outer.append(ro); inner.append(ri); uvs.append(uv)
            }
            let ctr: (V3) -> V3 = { p in V3(0, self.keel(p.z / L2) + (self.top(p.z / L2) - self.keel(p.z / L2)) * 0.7, p.z) }
            var o = WoodParts.grid(outer, uvs: uvs, material: hull)
            WoodParts.orientOutward(&o, center: ctr); o.recomputeNormals(weldSeams: false); o.computeTangents()
            var inn = WoodParts.grid(inner, uvs: uvs, material: carbon)
            WoodParts.orientOutward(&inn, center: ctr)
            for k in stride(from: 0, to: inn.indices.count, by: 3) { inn.indices.swapAt(k + 1, k + 2) }
            inn.recomputeNormals(weldSeams: false); inn.computeTangents()
            m.add(o); m.add(inn)
            // Decks, bow and stern.
            for sg: Float in [1, -1] {
                let t0: Float = sg > 0 ? 0.70 : 0.74
                let steps = hi ? 6 : 4, cols = hi ? 6 : 4
                var rows: [[V3]] = [], duv: [[V2]] = []
                for k in 0...steps {
                    let t = sg * (t0 + (0.9985 - t0) * Float(k) / Float(steps))
                    let b = halfBeam(t) - 0.001
                    var r: [V3] = [], u: [V2] = []
                    for c in 0...cols {
                        let x = -b + 2 * b * Float(c) / Float(cols)
                        r.append(V3(x, top(t) + 0.035 * (1 - pow(x / b, 2)) * (1 - abs(t) * 0.4), t * L2)); u.append(V2(t * L2, x))
                    }
                    rows.append(r); duv.append(u)
                }
                var d = WoodParts.grid(rows, uvs: duv, material: hull)
                WoodParts.orientOutward(&d) { p in V3(p.x, p.y - 1, p.z) }
                d.recomputeNormals(weldSeams: false); d.computeTangents()
                m.add(d)
            }
            // Carbon coaming along the open gunwale.
            for sd: Float in [-1, 1] {
                var path: [V3] = []
                let cn = hi ? 24 : 8
                for k in 0...cn {
                    let t = -0.74 + 1.44 * Float(k) / Float(cn)
                    path.append(hullPoint(t, sd * .pi / 2, inset: 0.002) + V3(0, 0.004, 0))
                }
                m.add(Prim.tube(path, radii: path.map { _ in 0.0085 }, sides: hi ? 8 : 5, seamTile: 0.06, material: carbon, capEnd: true))
            }
            // Bow ball.
            m.add(sphere(1, seg: hi ? 14 : 8, rings: hi ? 8 : 4, mat: "plastic.gloss:F2F0EA"),
                  Xform(translation: V3(0, top(0.997) - 0.04, L2 - 0.012), scale: V3(0.03, 0.03, 0.03)))

            for i in 0..<Self.seats {
                let z0 = seatZ(i)
                // Seat tracks and supports.
                for sx: Float in [-1, 1] {
                    m.add(Prim.tube([V3(sx * 0.12, 0.125, z0 - 0.13), V3(sx * 0.12, 0.125, z0 + 0.73)], radii: [0.013, 0.013], sides: 6, seamTile: 0.05, material: carbon, capEnd: true))
                    // Footplate and shoe.
                    let zf = z0 - 0.26
                    m.add(sphere(1, seg: hi ? 8 : 6, rings: 4, mat: black), Xform(translation: V3(sx * 0.10, 0.13, zf - 0.07), rotation: simd_quatf(angle: rad(-25), axis: X), scale: V3(0.05, 0.04, 0.14)))
                }
                // Riggers and pins.
                for s: Float in [1, -1] {
                    let apex = V3(s * Self.pinX, Self.pinY - 0.04, z0)
                    let g = s * (halfBeam(z0 / L2) - 0.012)
                    for (a, rr) in [(V3(g, top(z0 / L2) - 0.01, z0 + 0.32), Float(0.011)), (V3(g, top(z0 / L2) - 0.01, z0 - 0.30), 0.011), (V3(s * 0.265, 0.10, z0 + 0.02), 0.012)] {
                        m.add(Prim.tube([a, apex], radii: [rr, rr * 0.8], sides: 5, seamTile: 0.05, material: carbon, capEnd: true))
                    }
                    m.add(Prim.tube([V3(s * Self.pinX, Self.pinY - 0.03, z0), V3(s * Self.pinX, Self.pinY + 0.06, z0)], radii: [0.009, 0.009], sides: 6, seamTile: 0.05, material: steel, capEnd: true))
                }
            }

            if hi || true {
                // Coxswain, facing the bow, seated in the stern.
                let skin = "plastic.matte:D9A88A", suitC = "fabric.nylon:" + hex(teamColor)
                let zc = Self.coxZ, hipC = V3(0, 0.245, zc)
                let flip = simd_quatf(angle: .pi, axis: Y)
                let tx = Xform(translation: hipC, rotation: flip * simd_quatf(angle: rad(10), axis: X), scale: V3(0.88, 0.88, 0.88))
                let np = hi ? 8 : 6
                let spec: [(Float, Float, Float)] = [(-0.05, 0.150, 0.110), (0.05, 0.158, 0.108), (0.18, 0.140, 0.100), (0.30, 0.150, 0.105), (0.41, 0.182, 0.118), (0.49, 0.190, 0.110), (0.55, 0.120, 0.078)]
                let rings: [[V3]] = spec.map { sp in (0..<np).map { k in let a = 2 * Float.pi * Float(k) / Float(np); return V3(sp.1 * cos(a), sp.0, sp.2 * sin(a)) } }
                m.add(oriented(Prim.loft(rings, capStart: true, capEnd: true, material: suitC)) { p in V3(0, p.y, 0) }, tx)
                m.add(Prim.tube([V3(0, 0.52, 0), V3(0, 0.64, -0.018)], radii: [0.056, 0.05], sides: 8, seamTile: 0.1, material: skin, capEnd: false), tx)
                let hc = V3(0, 0.745, -0.03)
                let hx = Xform(translation: tx.point(hc), rotation: tx.rotation, scale: V3(0.092, 0.120, 0.104) * 0.88)
                m.add(sphere(1, seg: hi ? 14 : 8, rings: hi ? 9 : 5, mat: skin), hx)
                m.add(sphere(1, seg: hi ? 14 : 8, rings: hi ? 6 : 3, mat: "fabric.nylon:101418", from: -5), Xform(translation: tx.point(hc + V3(0, 0.005, 0.006)), rotation: tx.rotation, scale: V3(0.097, 0.125, 0.109) * 0.88))
                for s: Float in [1, -1] {
                    let sh = tx.point(V3(s * 0.19, 0.50, 0))
                    let el = V3(s * 0.22, 0.28, zc + 0.14), hd = V3(s * 0.20, 0.34, zc + 0.46)
                    m.add(Prim.tube([sh, el], radii: [0.050, 0.040], sides: 6, seamTile: 0.1, material: suitC, capEnd: true))
                    m.add(Prim.tube([el, hd], radii: [0.038, 0.029], sides: 6, seamTile: 0.1, material: skin, capEnd: true))
                    m.add(sphere(0.036, seg: 8, rings: 5, mat: skin), Xform(translation: hd))
                    m.add(sphere(0.052, seg: 8, rings: 5, mat: suitC), Xform(translation: sh))
                    let hp = V3(s * 0.10, 0.26, zc), kn = V3(s * 0.10, 0.32, zc + 0.40), an = V3(s * 0.10, 0.17, zc + 0.78)
                    m.add(Prim.tube([hp, kn], radii: [0.082, 0.058], sides: 6, seamTile: 0.1, material: suitC, capEnd: true))
                    m.add(sphere(0.06, seg: 8, rings: 5, mat: skin), Xform(translation: kn))
                    m.add(Prim.tube([kn, an], radii: [0.056, 0.040], sides: 6, seamTile: 0.1, material: skin, capEnd: true))
                    m.add(sphere(1, seg: 8, rings: 4, mat: black), Xform(translation: V3(s * 0.10, 0.12, zc + 0.90), scale: V3(0.05, 0.04, 0.14)))
                }
                m.add(sphere(1, seg: 8, rings: 4, mat: black), Xform(translation: V3(0, 0.185, zc), scale: V3(0.16, 0.03, 0.16)))
            }
            rig.base[l] = m
        }

        rig.states = [
            RigState("catch", ["stroke": 0, "recover": 0]),
            RigState("drive", ["stroke": 0.5, "recover": 0]),
            RigState("finish", ["stroke": 1, "recover": 0]),
            RigState("recovery", ["stroke": 0.5, "recover": 1]),
        ]
        groundAO(&rig, height: 0.15, floor: 0.6)
        return rig
    }
}
