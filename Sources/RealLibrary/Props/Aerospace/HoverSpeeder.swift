import simd
import Foundation

/// Hover speeder, 3.2 m bike-style craft: lofted gunmetal fuselage (64 stations, 48 radial) with a chrome nose cone, glass canopy,
/// carbon seat and tail cowl, twin ducted fans with eight-blade rotors, a glowing underbelly ring over a carbon emitter bowl,
/// canted rear fins and emissive neon flank strips. Origin at the centre of mass, nose +Z, up +Y, port = +X.
/// Joints: `fans` 0...1 (both rotors turn 1080 degrees), `tilt` -1...1 (whole craft rolls 38 degrees, +1 tips the roof toward -X),
/// `glow` 0...1 (strips, belly ring, exhaust discs and the underbelly point light switch on at 0.5) and `fins` 0...1 (fins flare outward 22 degrees).
/// Knob `neon` selects the emissive key for the glow part (library emissive keys carry no hex tint).
public struct HoverSpeeder: RealArticulated {
    public static let id = "hover-speeder"
    public static let summary = "Hover speeder, 3.2 m: gunmetal and chrome hover bike with glass canopy, twin ducted fans, glowing belly ring, neon strips, flaring fins and joints fans, tilt, glow, fins."
    public static let tags = ["prop", "vehicle", "aerospace", "scifi", "outdoor", "articulated"]
    public static let budget = 14_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 35, elevation: 12, distance: 1.0, studio: true)

    /// Fuselage paint (gunmetal).
    public var hull: MaterialKey = "metal.painted:14202E"
    /// Nose cone and trim.
    public var chrome: MaterialKey = "metal.chrome"
    /// Seat, tail cowl and emitter bowl.
    public var carbon: MaterialKey = "composite.carbon"
    /// Canopy glass.
    public var glass: MaterialKey = "glass.cabin"
    /// Fan ducts and pylon.
    public var duct: MaterialKey = "metal.titanium"
    /// Fan rotors and hubs.
    public var rotor: MaterialKey = "metal.anodized-black"
    /// Fin paint.
    public var fin: MaterialKey = "metal.painted:3A4A5E"
    /// Neon strips, belly ring and exhaust discs when `glow` is 0.5 or more.
    public var neon: MaterialKey = "emissive.thruster-cyan"
    /// Neon parts at rest.
    public var neonOff: MaterialKey = "glass.signal-off"
    /// Headlamps.
    public var headlamp: MaterialKey = "emissive.lamp-white"
    /// Tail light bar.
    public var taillight: MaterialKey = "emissive.signal-red"
    public init() {}

    // MARK: Profile
    private static let zTail: Float = -1.55, zNose: Float = 1.60
    private static let ductX: Float = 0.66, ductZ: Float = -0.2, ductLen: Float = 1.3
    private static let fanZ: Float = -0.75
    private static let bankDeg: Float = 38

    private func env(_ u: Float) -> Float {
        let tail = 0.55 + 0.45 * smoothstep(0, 0.3, u)
        let nose: Float = u < 0.58 ? 1 : pow(max(0, 1 - pow((u - 0.58) / 0.42, 2.0)), 0.5)
        return tail * nose
    }
    private func halfW(_ u: Float) -> Float { max(0.012, 0.31 * env(u)) }
    private func halfH(_ u: Float) -> Float { max(0.010, 0.22 * env(u)) }
    private func centerY(_ u: Float) -> Float { 0.04 + 0.03 * (1 - smoothstep(0, 0.3, u)) - 0.15 * smoothstep(0.6, 1, u) }
    private func zAt(_ u: Float) -> Float { Self.zTail + u * (Self.zNose - Self.zTail) }

    private func fuseRing(_ u: Float, n: Int) -> [V3] {
        Shape2D.superellipse(2 * halfW(u), 2 * halfH(u), exponent: 2.6, segments: n).map { V3($0.x, $0.y + centerY(u), zAt(u)) }
    }

    /// Orients rings so the area normal follows the loft direction, then skins.
    private func skin(_ rings: [[V3]], capStart: Bool = false, capEnd: Bool = false, _ m: MaterialKey) -> Surface {
        func area(_ r: [V3]) -> V3 { var a = V3(0, 0, 0); for i in 0..<r.count { a += simd_cross(r[i], r[(i + 1) % r.count]) }; return a }
        func centroid(_ r: [V3]) -> V3 { r.reduce(V3(0, 0, 0), +) / Float(r.count) }
        let dir = centroid(rings[rings.count - 1]) - centroid(rings[0])
        let fixed = simd_dot(area(rings[rings.count / 2]), dir) >= 0 ? rings : rings.map { Array($0.reversed()) }
        return Prim.loft(fixed, capStart: capStart, capEnd: capEnd, material: m)
    }

    /// One rotor blade along +X in the XY plane of the fan frame (axis +Z), pitched and tapered.
    private func blade(sides: Int) -> Surface {
        let radii: [Float] = [0.05, 0.12, 0.20, 0.27]
        let rings: [[V3]] = radii.map { r in
            let t = (r - 0.05) / 0.22
            let a = (0.62 - 0.34 * t)
            let cd = V3(0, cos(a), sin(a)), td = V3(0, -sin(a), cos(a))
            let chord: Float = 0.11 - 0.05 * t
            return Shape2D.superellipse(chord, 0.014 * (1 - 0.4 * t), exponent: 2, segments: sides).map { V3(r, 0, 0) + cd * $0.x + td * $0.y }
        }
        return skin(rings, capEnd: true, rotor)
    }

    // MARK: Rig
    public func rig(seed: UInt64) -> Rig {
        _ = seed
        var rig = Rig(name: Self.id, lods: 2, switchDistances: [30])
        let X = V3(1, 0, 0), Z = V3(0, 0, 1)
        let nStations = [64, 34], radial = [48, 24], ductSegs = [36, 18], bladeSides = [8, 6]
        let rotNeg = simd_quatf(degrees: -90, axis: X)   // lathe +Y -> -Z
        let sides: [Float] = [1, -1]

        // Drivers first so mimics resolve.
        _ = rig.part("fans", pivot: .zero, joint: .hinge(axis: X, 0...1, duration: 1.0))
        _ = rig.part("tilt", pivot: .zero, joint: .hinge(axis: X, -1...1, duration: 0.8))
        _ = rig.part("glow", pivot: .zero, joint: .hinge(axis: X, 0...1, duration: 0.4))
        _ = rig.part("fins", pivot: .zero, joint: .hinge(axis: X, 0...1, duration: 0.6))

        _ = rig.part("bank", pivot: .zero, joint: Joint(.revolute, axis: Z, range: -50...50, mimic: .init("tilt", ratio: Self.bankDeg)))
        _ = rig.part("glowParts", parent: "bank", pivot: .zero, joint: .fixed, options: 2)
        rig.optionLinks = [RigOptionLink(part: "glowParts", joint: "glow", thresholds: [0.5])]
        for (s, nm) in [(Float(1), "L"), (-1, "R")] {
            _ = rig.part("fan\(nm)", parent: "bank", pivot: V3(s * Self.ductX, 0.02, Self.fanZ),
                         joint: Joint(.revolute, axis: Z, range: -1100...1100, mimic: .init("fans", ratio: 1080 * s)))
            _ = rig.part("fin\(nm)", parent: "bank", pivot: V3(s * 0.25, 0.14, -1.30),
                         joint: Joint(.revolute, axis: Z, range: -40...40, mimic: .init("fins", ratio: -22 * s)))
        }

        for l in 0..<2 {
            let ns = nStations[l], n = radial[l]
            // Fuselage: gunmetal body, chrome nose cone from u = 0.9.
            let us: [Float] = (0..<ns).map { i in 1 - pow(1 - Float(i) / Float(ns - 1), 1.2) }
            let split = us.firstIndex { $0 >= 0.9 }!
            rig.add(skin((0...split).map { fuseRing(us[$0], n: n) }, capStart: true, hull), to: "bank", lods: l...l)
            rig.add(skin((split..<ns).map { fuseRing(us[$0], n: n) }, capEnd: true, chrome), to: "bank", lods: l...l)

            // Canopy glass over a carbon seat and tail cowl.
            rig.add(Prim.superellipsoid(V3(0.46, 0.26, 1.0), exponent: 2, subdivisions: [8, 5][l], material: glass), Xform(translation: V3(0, 0.27, 0.40)), to: "bank", lods: l...l)
            rig.add(Prim.superellipsoid(V3(0.32, 0.10, 0.55), exponent: 3, subdivisions: [4, 3][l], material: carbon), Xform(translation: V3(0, 0.24, -0.35)), to: "bank", lods: l...l)
            rig.add(Prim.superellipsoid(V3(0.34, 0.22, 0.80), exponent: 2.4, subdivisions: [5, 3][l], material: carbon), Xform(translation: V3(0, 0.22, -0.92)), to: "bank", lods: l...l)

            // Pylon between the ducts.
            rig.add(Prim.superellipsoid(V3(1.5, 0.08, 0.5), exponent: 3, subdivisions: [5, 3][l], material: duct), Xform(translation: V3(0, 0.03, -0.55)), to: "bank", lods: l...l)

            // Headlamps and tail bar.
            for s in sides {
                rig.add(Prim.superellipsoid(V3(0.14, 0.05, 0.10), exponent: 2, subdivisions: [3, 2][l], material: headlamp), Xform(translation: V3(s * 0.12, centerY(0.82) + 0.02, zAt(0.82) + 0.02)), to: "bank", lods: l...l)
            }
            rig.add(Prim.superellipsoid(V3(0.40, 0.03, 0.03), exponent: 2, subdivisions: [3, 2][l], material: taillight), Xform(translation: V3(0, 0.12, Self.zTail + 0.01)), to: "bank", lods: l...l)

            // Ducts, fans and exhaust discs.
            let dp: [V2] = [V2(0.26, 1.3), V2(0.30, 1.3), V2(0.33, 1.0), V2(0.35, 0.5), V2(0.36, 0.12), V2(0.35, 0.02), V2(0.325, 0.0),
                            V2(0.295, 0.03), V2(0.283, 0.12), V2(0.28, 0.5), V2(0.27, 1.0)]
            for s in sides {
                let c = V3(s * Self.ductX, 0.02, Self.ductZ)
                rig.add(Prim.lathe(dp, segments: ductSegs[l], seamTile: 0.5, material: duct), Xform(translation: c, rotation: rotNeg), to: "bank", lods: l...l)
                let disc = Prim.lathe([V2(0, 0), V2(0.25, 0)], segments: ductSegs[l], seamTile: 0.5, material: neon)
                let off = Prim.lathe([V2(0, 0), V2(0.25, 0)], segments: ductSegs[l], seamTile: 0.5, material: neonOff)
                let dx = Xform(translation: V3(s * Self.ductX, 0.02, Self.ductZ - 1.2), rotation: rotNeg)
                rig.add(off, dx, to: "glowParts", option: 0, lods: l...l)
                rig.add(disc, dx, to: "glowParts", option: 1, lods: l...l)
            }
            for (s, nm) in [(Float(1), "L"), (-1, "R")] {
                let part = "fan\(nm)"
                let c = V3(s * Self.ductX, 0.02, Self.fanZ)
                let hub: [V2] = [V2(0, -0.10), V2(0.045, -0.08), V2(0.07, 0.0), V2(0.055, 0.08), V2(0, 0.13)]
                rig.add(Prim.lathe(hub, segments: [16, 10][l], seamTile: 0.5, material: rotor), Xform(translation: c + V3(0, 0, 0.03), rotation: rotNeg), to: part, lods: l...l)
                let b = blade(sides: bladeSides[l])
                for k in 0..<8 {
                    let q = simd_quatf(degrees: Float(k) * 45, axis: Z)
                    rig.add(b, Xform(translation: c, rotation: q), to: part, lods: l...l)
                }
            }

            // Fins: thin swept plates, base at the rear of the fuselage, tip 0.55 m up.
            for (s, nm) in [(Float(1), "L"), (-1, "R")] {
                let rings: [[V3]] = (0..<5).map { i in
                    let h = Float(i) / 4 * 0.55
                    let t = h / 0.55
                    let chord = 0.62 - 0.30 * t
                    let zc: Float = -1.30 - 0.22 * t
                    return Shape2D.superellipse(chord, 0.022 * (1 - 0.5 * t), exponent: 2, segments: [16, 8][l]).map {
                        V3(s * (0.25 + 0.06 * t) + $0.y, 0.14 + h, zc + $0.x)
                    }
                }
                rig.add(skin(rings, capEnd: true, fin), to: "fin\(nm)", lods: l...l)
            }

            // Belly emitter bowl (carbon) with the glowing ring above its rim.
            let bowl: [V2] = [V2(0, -0.30), V2(0.36, -0.285), V2(0.46, -0.23), V2(0.42, -0.17)]
            rig.add(Prim.lathe(bowl, segments: [40, 20][l], seamTile: 0.5, material: carbon), Xform(translation: V3(0, 0, 0.05)), to: "bank", lods: l...l)
            let ringXf = Xform(translation: V3(0, -0.25, 0.05))
            rig.add(Prim.torus(major: 0.43, minor: 0.032, segments: [48, 24][l], sides: [10, 6][l], material: neonOff), ringXf, to: "glowParts", option: 0, lods: l...l)
            rig.add(Prim.torus(major: 0.43, minor: 0.032, segments: [48, 24][l], sides: [10, 6][l], material: neon), ringXf, to: "glowParts", option: 1, lods: l...l)

            // Neon flank strips following the hull at stations u 0.14...0.80.
            for s in sides {
                let cnt = [24, 12][l]
                let path: [V3] = (0..<cnt).map { i in
                    let u = 0.14 + 0.66 * Float(i) / Float(cnt - 1)
                    return V3(s * halfW(u) * 1.0, centerY(u) + 0.03, zAt(u))
                }
                let radii = [Float](repeating: 0.014, count: cnt)
                rig.add(Prim.tube(path, radii: radii, sides: [6, 4][l], seamTile: 0.1, material: neonOff), to: "glowParts", option: 0, lods: l...l)
                rig.add(Prim.tube(path, radii: radii, sides: [6, 4][l], seamTile: 0.1, material: neon), to: "glowParts", option: 1, lods: l...l)
            }

            if l == 0 {
                rig.lights.append(RigLight(name: "belly", part: "glowParts", option: 1, position: V3(0, -0.45, 0.05),
                                           direction: V3(0, -1, 0), color: V3(0.1, 0.7, 1.0), intensity: 900, attenuationRadius: 6))
            }
        }

        rig.states = [
            RigState("rest"),
            RigState("cruise", ["glow": 1, "fans": 0.5]),
            RigState("bank-right", ["glow": 1, "tilt": 1]),
            RigState("bank-left", ["glow": 1, "tilt": -1]),
            RigState("boost", ["glow": 1, "fins": 1, "fans": 1]),
            RigState("flare", ["fins": 1]),
        ]
        rig.defaultState = "cruise"
        return rig
    }
}
