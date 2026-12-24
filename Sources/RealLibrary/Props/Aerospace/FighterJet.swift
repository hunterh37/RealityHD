import simd
import Foundation

/// 14 m twin-tail delta-wing fighter: smooth lofted fuselage (64 stations, 48 radial) with a grey radome, bubble canopy, side intakes,
/// swept delta wings with real airfoil sections, canted twin fins, stabilators, twin nozzles with petals and an emissive afterburner plume.
/// Origin at the centre of the fuselage floor (y = 0 under the belly), nose +Z, up +Y, port = +X.
/// Joints: `afterburner` 0...1 (nozzle petals open; the `plume` part slides 3.4 m out of the engine bay along -Z, so at 0 it hides inside
/// the hull), `flap` -1...1 (ailerons and stabilators deflect, +1 trailing edge down, 25 and 28 degrees).
/// Knob `livery` recolours the body (default 0B2A6B).
public struct FighterJet: RealArticulated {
    public static let id = "fighter-jet"
    public static let summary = "Fighter jet, 14 m: blue and gold twin-tail delta-wing fighter, glass canopy, intakes, afterburner nozzles and plume, deflecting flaps."
    public static let tags = ["prop", "vehicle", "aerospace", "outdoor", "articulated"]
    public static let budget = 14_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 40, elevation: 14, distance: 1.0, studio: true)

    /// Body paint (livery blue).
    public var livery: MaterialKey = "metal.painted:0B2A6B"
    /// Gold trim.
    public var trim: MaterialKey = "metal.painted:C9A227"
    /// Radome and pitot.
    public var radome: MaterialKey = "metal.painted:9AA0A6"
    /// Canopy glass.
    public var glass: MaterialKey = "glass.cabin"
    /// Nozzles.
    public var nozzle: MaterialKey = "metal.titanium"
    /// Intake and burner-can black.
    public var dark: MaterialKey = "metal.anodized-black"
    /// Afterburner plume.
    public var flame: MaterialKey = "emissive.flame"
    /// Plume white-hot core.
    public var core: MaterialKey = "emissive.lamp-white"
    public init() {}

    // MARK: profile
    static let zTail: Float = -6.7, zNose: Float = 6.4
    private func env(_ u: Float) -> Float {
        u < 0.55 ? 1 : pow(max(0, 1 - pow((u - 0.55) / 0.45, 2.2)), 0.55)
    }
    private func halfW(_ u: Float) -> Float { max(0.014, 0.9 * (0.95 + 0.05 * smoothstep(0, 0.4, u)) * env(u)) }
    private func halfH(_ u: Float) -> Float { max(0.012, (0.5 + 0.22 * smoothstep(0, 0.35, u)) * env(u)) }
    private func centerY(_ u: Float) -> Float { 0.72 - 0.10 * smoothstep(0.6, 1.0, u) }
    private func zAt(_ u: Float) -> Float { Self.zTail + u * (Self.zNose - Self.zTail) }

    private func fuseRing(_ u: Float, n: Int, grow: Float = 0) -> [V3] {
        let o = Shape2D.superellipse(2 * (halfW(u) + grow), 2 * (halfH(u) + grow), exponent: 2.8, segments: n)
        return o.map { V3($0.x, $0.y + centerY(u), zAt(u)) }
    }

    /// Orients rings so the area normal follows the loft direction, then skins.
    private func skin(_ rings: [[V3]], capStart: Bool = false, capEnd: Bool = false, _ m: MaterialKey) -> Surface {
        func area(_ r: [V3]) -> V3 { var a = V3(0, 0, 0); for i in 0..<r.count { a += simd_cross(r[i], r[(i + 1) % r.count]) }; return a }
        func centroid(_ r: [V3]) -> V3 { r.reduce(V3(0, 0, 0), +) / Float(r.count) }
        let dir = centroid(rings[rings.count - 1]) - centroid(rings[0])
        let fixed = simd_dot(area(rings[rings.count / 2]), dir) >= 0 ? rings : rings.map { Array($0.reversed()) }
        return Prim.loft(fixed, capStart: capStart, capEnd: capEnd, material: m)
    }

    // MARK: airfoil
    private func nacaHalf(_ c: Float, _ tr: Float, _ chord: Float) -> Float {
        5 * tr * (0.2969 * sqrt(c) - 0.1260 * c - 0.3516 * c * c + 0.2843 * c * c * c - 0.1015 * c * c * c * c) * chord + 0.004
    }
    /// Airfoil ring at leading-edge point `le`; chord toward `dc`, thickness toward `dt`, chord fraction cmin...cmax.
    private func foil(_ le: V3, chord: Float, tr: Float, dc: V3, dt: V3, cmin: Float = 0, cmax: Float = 1, m: Int) -> [V3] {
        func c(_ j: Int) -> Float { cmin + (cmax - cmin) * 0.5 * (1 - cos(Float.pi * Float(j) / Float(m))) }
        var pts: [V3] = []
        for j in 0...m { let cc = c(j); pts.append(le + dc * (cc * chord) + dt * nacaHalf(cc, tr, chord)) }
        for j in stride(from: m, through: cmin == 0 ? 1 : 0, by: -1) { let cc = c(j); pts.append(le + dc * (cc * chord) - dt * nacaHalf(cc, tr, chord)) }
        return pts
    }

    // wing planform (half span 4.0)
    private func wChord(_ s: Float) -> Float { 7.0 - 5.5 * s / 4 }
    private func wLE(_ s: Float) -> Float { 2.0 - 5.4 * s / 4 }
    private func wY(_ s: Float) -> Float { 0.62 - 0.03 * s }
    private func wTR(_ s: Float) -> Float { (0.055 - 0.015 * s / 4) * (s > 3.8 ? 0.55 : 1) }

    public func rig(seed: UInt64) -> Rig {
        _ = seed
        var rig = Rig(name: Self.id, lods: 2, switchDistances: [40])
        let nStations = [64, 34], radial = [48, 24], m = [12, 8], fm = [8, 6]
        let rotNeg = simd_quatf(degrees: -90, axis: V3(1, 0, 0))   // lathe +Y -> -Z
        let noz: [(Float)] = [1, -1]
        let nzC = V3(0, 0.72, -6.55)

        // Joints and parts.
        _ = rig.part("flap", pivot: V3(0, 0.7, -5), joint: .hinge(axis: V3(1, 0, 0), -1...1, duration: 0.8))
        _ = rig.part("afterburner", pivot: V3(0, 0.72, -6.7), joint: .hinge(axis: V3(0, 0, 1), 0...1, duration: 1.0))
        let hingeZ: (Float) -> Float = { s in wLE(s) - 0.72 * wChord(s) }
        for (side, nm) in [(Float(1), "aileronP"), (-1, "aileronS")] {
            let sm: Float = 3.0
            _ = rig.part(nm, pivot: V3(side * sm, wY(sm), hingeZ(sm)),
                         joint: Joint(.revolute, axis: simd_normalize(V3(side * 2.05, 0, -0.74)), range: -90...90, mimic: .init("flap", ratio: -25 * side)))
        }
        for (side, nm) in [(Float(1), "stabP"), (-1, "stabS")] {
            _ = rig.part(nm, pivot: V3(side * 1.8, 0.72, -5.0), joint: Joint(.revolute, axis: V3(1, 0, 0), range: -90...90, mimic: .init("flap", ratio: -28)))
        }
        var petals: [(String, V3, simd_quatf)] = []
        for (ni, sx) in noz.enumerated() {
            for k in 0..<8 {
                let th = (Float(k) + 0.5) / 8 * 2 * .pi
                let rh = V3(cos(th), sin(th), 0), tg = V3(-sin(th), cos(th), 0)
                let basis = simd_quatf(simd_float3x3(columns: (rh, tg, V3(0, 0, 1))))
                let center = nzC + V3(sx * 0.44, 0, 0)
                let p = center + rh * 0.36
                let nm = "petal\(ni)_\(k)"
                _ = rig.part(nm, pivot: p, frame: basis, joint: Joint(.revolute, axis: V3(0, 1, 0), range: -360...360, mimic: .init("afterburner", ratio: -18)))
                petals.append((nm, p, basis))
            }
        }
        _ = rig.part("plume", pivot: V3(0, 0.72, -6.55), joint: Joint(.prismatic, axis: V3(0, 0, -1), range: 0...3.4, mimic: .init("afterburner", ratio: 3.4)))

        for l in 0..<2 {
            let ns = nStations[l], n = radial[l]
            // Fuselage and radome.
            let us: [Float] = (0..<ns).map { i in 1 - pow(1 - Float(i) / Float(ns - 1), 1.35) }
            let split = us.firstIndex { $0 >= 0.86 }!
            rig.base[l].add(skin((0...split).map { fuseRing(us[$0], n: n) }, capStart: true, livery))
            rig.base[l].add(skin((split..<ns).map { fuseRing(us[$0], n: n) }, capEnd: true, radome))
            // Gold band behind the canopy.
            let bu = (0..<4).map { 0.36 + 0.018 * Float($0) }
            rig.base[l].add(skin(bu.map { fuseRing($0, n: n, grow: 0.004) }, trim))
            // Pitot boom.
            rig.base[l].add(Prim.tube([V3(0, centerY(1), 6.3), V3(0, centerY(1), 7.0)], radii: [0.022, 0.008], sides: [10, 6][l], seamTile: 0.1, material: radome))
            // Canopy.
            rig.base[l].add(Prim.superellipsoid(V3(0.82, 0.70, 3.0), exponent: 2, subdivisions: [8, 5][l], material: glass), Xform(translation: V3(0, 1.36, 2.0)))
            // Intakes.
            for sx in noz {
                let rings: [[V3]] = (0..<6).map { i in
                    let z = 0.3 + 3.1 * Float(i) / 5
                    let w = 0.50 + 0.07 * Float(i) / 5
                    return Shape2D.superellipse(w, 0.92, exponent: 3.5, segments: [24, 12][l]).map { V3($0.x + sx * 1.0, $0.y + 0.56, z) }
                }
                rig.base[l].add(skin(rings, capStart: true, livery))
                let d: [[V3]] = [3.3, 3.15].map { z in Shape2D.superellipse(0.42, 0.80, exponent: 3.5, segments: [24, 12][l]).map { V3($0.x + sx * 1.0, $0.y + 0.56, z) } }
                rig.base[l].add(skin(d, capEnd: true, dark))
            }
            // Wings: main (full chord inboard, 72 % outboard).
            for sx in noz {
                let st: [(Float, Float)] = [(0.4, 1), (1.0, 1), (1.5, 1), (1.85, 1), (1.9, 0.72), (2.5, 0.72), (3.1, 0.72), (3.6, 0.72), (3.85, 0.72), (4.0, 0.72)]
                let rings = st.map { (s, cm) in foil(V3(sx * s, wY(s), wLE(s)), chord: wChord(s), tr: wTR(s), dc: V3(0, 0, -1), dt: V3(0, 1, 0), cmax: cm, m: m[l]) }
                rig.base[l].add(skin(rings, capEnd: true, livery))
                // Gold wingtip cap strip.
                let tip = [3.9, 4.0].map { s in foil(V3(sx * s, wY(s), wLE(s)), chord: wChord(s), tr: wTR(s) * 0.97, dc: V3(0, 0, -1), dt: V3(0, 1, 0), cmax: 0.72, m: m[l]) }
                _ = tip
                // Aileron.
                let ai = [1.9, 2.4, 2.9, 3.4, 3.95].map { s in foil(V3(sx * s, wY(s), wLE(s)), chord: wChord(s), tr: wTR(s), dc: V3(0, 0, -1), dt: V3(0, 1, 0), cmin: 0.72, cmax: 1, m: fm[l]) }
                rig.add(skin(ai, capEnd: true, livery), to: sx > 0 ? "aileronP" : "aileronS")
                // Stabilator.
                let ss: [Float] = [0.7, 1.4, 2.0, 2.5, 2.95]
                let stab = ss.map { s -> [V3] in
                    let t = (s - 0.7) / 2.25
                    return foil(V3(sx * s, 0.72, -3.6 - 1.7 * t), chord: 2.9 - 1.9 * t, tr: 0.045, dc: V3(0, 0, -1), dt: V3(0, 1, 0), m: m[l])
                }
                rig.add(skin(stab, capEnd: true, livery), to: sx > 0 ? "stabP" : "stabS")
                // Twin canted fin.
                let cant: Float = 12 * .pi / 180
                let up = V3(sx * sin(cant), cos(cant), 0)
                let dt = V3(cos(cant), -sx * sin(cant), 0) * (sx > 0 ? 1 : -1)
                let base = V3(sx * 0.78, 0.9, 0)
                func finRing(_ h: Float, _ cmin: Float = 0) -> [V3] {
                    let t = h / 2.7
                    return foil(base + up * h + V3(0, 0, -2.8 - 1.7 * t), chord: 3.2 - 1.7 * t, tr: 0.05, dc: V3(0, 0, -1), dt: dt, m: m[l])
                }
                rig.base[l].add(skin([0, 0.7, 1.4, 2.0, 2.4].map { finRing($0) }, livery))
                rig.base[l].add(skin([2.4, 2.55, 2.7].map { finRing($0) }, capEnd: true, trim))
            }
            // Nozzles (fixed shroud, burner can) and petals.
            for sx in noz {
                let c = nzC + V3(sx * 0.44, 0, 0)
                let shroud: [V2] = [V2(0.40, 0.55), V2(0.42, 0.45), V2(0.42, 0.05), V2(0.37, 0.0), V2(0.37, 0.45)]
                rig.base[l].add(Prim.lathe(shroud, segments: [28, 14][l], seamTile: 0.5, material: nozzle), Xform(translation: c + V3(0, 0, 0.25), rotation: rotNeg))
                let can: [V2] = [V2(0, 0), V2(0.36, 0)]
                rig.base[l].add(Prim.lathe(can, segments: [28, 14][l], seamTile: 0.5, material: dark), Xform(translation: c + V3(0, 0, 0.05), rotation: rotNeg))
            }
            for (ni, sx) in noz.enumerated() {
                for k in 0..<8 {
                    let (nm, p, basis) = petals[ni * 8 + k]
                    let rings: [[V3]] = [(0.0, 0.31), (-0.22, 0.27), (-0.45, 0.20)].map { (z, w) in
                        Shape2D.superellipse(0.018, w, exponent: 5, segments: [8, 6][l]).map { V3($0.x, $0.y, z) }
                    }
                    let tilt = simd_quatf(degrees: 10, axis: V3(0, 1, 0))
                    rig.add(skin(rings, capEnd: true, nozzle), Xform(translation: p, rotation: basis * tilt), to: nm)
                }
                _ = sx
            }
            // Plume (rest pose hidden in the engine bay; start at z -3.15).
            for sx in noz {
                let prof: [V2] = [V2(0.08, 0), V2(0.28, 0.10), V2(0.33, 0.55), V2(0.29, 1.0), V2(0.31, 1.45), V2(0.22, 2.0), V2(0.10, 2.55), V2(0, 3.0)]
                let t = V3(sx * 0.44, 0.72, -6.55 + 3.4)
                rig.add(Prim.lathe(Profile.smooth(prof, per: 1), segments: [16, 10][l], seamTile: 0.5, material: flame), Xform(translation: t, rotation: rotNeg), to: "plume")
                let inner: [V2] = [V2(0.04, 0), V2(0.16, 0.12), V2(0.14, 0.7), V2(0.06, 1.3), V2(0, 1.7)]
                rig.add(Prim.lathe(Profile.smooth(inner, per: 1), segments: [16, 8][l], seamTile: 0.5, material: core), Xform(translation: t, rotation: rotNeg), to: "plume")
            }
        }
        rig.states = [RigState("rest"), RigState("afterburner", ["afterburner": 1]), RigState("flapDown", ["flap": 1]), RigState("flapUp", ["flap": -1])]
        groundAO(&rig, height: 0.6)
        return rig
    }
}
