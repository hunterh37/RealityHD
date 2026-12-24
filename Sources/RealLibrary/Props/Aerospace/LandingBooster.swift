import simd
import Foundation

/// Landing booster, 47 m first stage with a 3.7 m diameter white tank, black interstage, four grid fins, four folding landing legs
/// and nine engine bells on an octaweb. White paint with soot streaks over the lower third, soot-dark engine skirt.
/// Up +Y, origin at the base centre of the engine section (bell exits at y = 0, tank starts at y = 3.5).
/// Joints: `legs` 0...1 (legs swing from folded against the skirt to 55 degrees out), `fins` -1...1 (grid fins roll 45 degrees about
/// their shafts), `engine` 0...1 (bells switch to the hot glowing option at 0.5, with a warm point light) and `gimbal` -1...1
/// (all bells tilt 6 degrees about X). Legs sit at 45, 135, 225 and 315 degrees, fins at 0, 90, 180 and 270 degrees from +X toward +Z.
public struct LandingBooster: RealArticulated {
    public static let id = "landing-booster"
    public static let summary = "47 m landing booster with white tank, black interstage, grid fins, folding legs, 9 engine bells and joints legs, fins, engine, gimbal."
    public static let tags = ["prop", "aerospace", "rocket", "booster", "outdoor", "articulated"]
    public static let budget = 26_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 35, elevation: 10, distance: 1.1, studio: true)

    /// Tank and fairing paint.
    public var tank: MaterialKey = "paint.truck-white"
    /// Interstage and leg hinge paint.
    public var interstage: MaterialKey = "metal.painted:141517"
    /// Engine skirt.
    public var skirt: MaterialKey = "ablative.char"
    /// Soot streaks.
    public var soot: MaterialKey = "ablative.char-heavy"
    /// Landing legs.
    public var leg: MaterialKey = "composite.carbon"
    /// Leg pistons and foot pads.
    public var piston: MaterialKey = "metal.stainless"
    /// Grid fins.
    public var fin: MaterialKey = "metal.titanium"
    /// Engine bells at rest.
    public var bell: MaterialKey = "metal.heat-tint-cold"
    /// Engine bells when lit.
    public var bellHot: MaterialKey = "metal.heat-tint-hot"
    /// Exit plane glow when lit.
    public var glow: MaterialKey = "emissive.flame"
    public init() {}

    private static let radius: Float = 1.85
    private static let height: Float = 47
    private static let skirtTop: Float = 3.5
    private static let tankTop: Float = 41.5
    private static let bellBase: Float = 1.4
    private static let legPivotY: Float = 9
    private static let finY: Float = 40.4

    private struct Rng {
        var s: UInt64
        mutating func f() -> Float {
            s = s &* 6364136223846793005 &+ 1442695040888963407
            return Float((s >> 40) & 0xFFFFFF) / Float(0x1000000)
        }
    }

    private static func dir(_ degrees: Float) -> V3 {
        let a = degrees * .pi / 180
        return V3(cos(a), 0, sin(a))
    }

    /// Rounded box of full size `s` centred at origin.
    private static func box(_ s: V3, material: MaterialKey, sub: Int) -> Surface {
        Prim.superellipsoid(s, exponent: 10, subdivisions: sub, material: material)
    }

    /// Grid fin lattice in a local frame: root at x = 0, tip at +X, height along Y, thin along Z.
    private static func gridFin(material: MaterialKey, sub: Int) -> Surface {
        var s = Surface(material: material)
        let w: Float = 1.7, h: Float = 1.9, t: Float = 0.3, bar: Float = 0.07
        // Frame.
        s.append(box(V3(w, bar * 1.8, t), material: material, sub: sub), Xform(translation: V3(w / 2, h / 2, 0)))
        s.append(box(V3(w, bar * 1.8, t), material: material, sub: sub), Xform(translation: V3(w / 2, -h / 2, 0)))
        s.append(box(V3(bar * 1.8, h, t), material: material, sub: sub), Xform(translation: V3(0.02, 0, 0)))
        s.append(box(V3(bar * 1.8, h, t), material: material, sub: sub), Xform(translation: V3(w, 0, 0)))
        // Lattice: 5 radial bars and 4 vertical bars.
        for k in 1...5 {
            let y = -h / 2 + h * Float(k) / 6
            s.append(box(V3(w, bar, t * 0.92), material: material, sub: sub), Xform(translation: V3(w / 2, y, 0)))
        }
        for k in 1...4 {
            let x = w * Float(k) / 5
            s.append(box(V3(bar, h, t * 0.92), material: material, sub: sub), Xform(translation: V3(x, 0, 0)))
        }
        // Shaft stub into the tank.
        s.append(Prim.superellipsoid(V3(0.7, 0.3, 0.3), exponent: 2, subdivisions: sub, material: material), Xform(translation: V3(-0.1, 0, 0)))
        return s
    }

    /// Engine bell, throat at +y, exit plane at y = 0.
    private static func bellProfile(_ n: Int) -> [V2] {
        var p: [V2] = [V2(0, bellBase)]
        for j in 0..<n {
            let t = Float(j) / Float(n - 1)
            let u = t // 0 at throat, 1 at exit
            let rr = 0.14 + 0.28 * pow(u, 0.55)
            p.append(V2(rr, bellBase * (1 - u)))
        }
        return p
    }

    // MARK: Rig

    public func rig(seed: UInt64) -> Rig {
        var rig = Rig(name: Self.id, lods: 2, switchDistances: [60])
        let X = V3(1, 0, 0), Y = V3(0, 1, 0)
        var rng = Rng(s: seed &* 2654435761 &+ 47)
        let R = Self.radius

        // Drivers first so mimics resolve.
        _ = rig.part("legs", pivot: .zero, joint: .hinge(axis: X, 0...1, duration: 3.0))
        _ = rig.part("fins", pivot: .zero, joint: .hinge(axis: X, -1...1, duration: 0.8))
        _ = rig.part("engine", pivot: .zero, joint: .hinge(axis: X, 0...1, duration: 0.5))
        _ = rig.part("gimbal", pivot: .zero, joint: .hinge(axis: X, -1...1, duration: 0.6))

        _ = rig.part("body", pivot: .zero, joint: .fixed)
        _ = rig.part("gimbalBody", pivot: V3(0, Self.bellBase, 0), joint: Joint(.revolute, axis: X, range: -6...6, mimic: .init("gimbal", ratio: 6)))
        _ = rig.part("bells", parent: "gimbalBody", pivot: .zero, joint: .fixed, options: 2)
        rig.optionLinks = [RigOptionLink(part: "bells", joint: "engine", thresholds: [0.5])]

        let legAz: [Float] = [45, 135, 225, 315]
        let finAz: [Float] = [0, 90, 180, 270]
        for i in 0..<4 {
            let d = Self.dir(legAz[i])
            let pivot = d * (R + 0.35) + V3(0, Self.legPivotY, 0)
            _ = rig.part("leg\(i)", parent: "body", pivot: pivot, joint: Joint(.revolute, axis: simd_cross(d, Y), range: 0...60, mimic: .init("legs", ratio: 55)))
            let fd = Self.dir(finAz[i])
            let fpivot = fd * R + V3(0, Self.finY, 0)
            _ = rig.part("fin\(i)", parent: "body", pivot: fpivot, joint: Joint(.revolute, axis: fd, range: -45...45, mimic: .init("fins", ratio: 45)))
        }

        for l in 0..<2 {
            let seg = [48, 24][l]
            let rows = [6, 3][l]

            // Engine skirt, thermal soot on a dark shell.
            let skirtR = R - 0.04
            let skirtProfile: [V2] = [V2(0, 0.25), V2(skirtR - 0.1, 0.25), V2(skirtR, 0.45), V2(skirtR, Self.skirtTop - 0.1), V2(R + 0.02, Self.skirtTop), V2(0, Self.skirtTop)]
            rig.add(Prim.lathe(skirtProfile, segments: seg, seamTile: 0.5, material: skirt), to: "body", lods: l...l)
            // Octaweb base plate.
            rig.add(Prim.cylinder(radius: skirtR - 0.05, height: 0.12, bevel: 0.03, segments: seg, material: interstage), Xform(translation: V3(0, Self.bellBase, 0)), to: "body", lods: l...l)

            // White tank with grooves at the weld rings.
            var tankProfile: [V2] = [V2(0, Self.skirtTop), V2(R, Self.skirtTop)]
            let rings = [8.0, 15.5, 24.0, 32.5].map { Float($0) }
            for y in rings {
                tankProfile += [V2(R, y - 0.12), V2(R - 0.03, y - 0.05), V2(R - 0.03, y + 0.05), V2(R, y + 0.12)]
            }
            tankProfile += [V2(R, Self.tankTop), V2(0, Self.tankTop)]
            rig.add(Prim.lathe(tankProfile, segments: seg, seamTile: 0.5, material: tank), to: "body", lods: l...l)

            // Black interstage, slight taper to a flat cap.
            let inter: [V2] = [V2(0, Self.tankTop), V2(R + 0.01, Self.tankTop), V2(R + 0.01, Self.tankTop + 0.4), V2(R - 0.02, Self.tankTop + 1.4),
                               V2(R - 0.08, Self.height - 0.3), V2(R - 0.16, Self.height), V2(0, Self.height)]
            rig.add(Prim.lathe(inter, segments: seg, seamTile: 0.5, material: interstage), to: "body", lods: l...l)

            // Raceway conduit down the tank at 20 degrees.
            let rd = Self.dir(20)
            let cp = (0...6).map { k in rd * (R + 0.05) + V3(0, Self.skirtTop + 0.3 + (Self.tankTop - Self.skirtTop - 0.6) * Float(k) / 6, 0) }
            rig.add(Prim.tube(cp, radii: cp.map { _ in 0.09 }, sides: [12, 6][l], seamTile: 0.3, material: interstage, capEnd: true), to: "body", lods: l...l)

            // Soot streaks above the skirt.
            var soots = Surface(material: soot)
            let streaks = [26, 12][l]
            for _ in 0..<streaks {
                let az = rng.f() * 360
                let y0 = Self.skirtTop + 0.1 + rng.f() * 5
                let len = 2.5 + rng.f() * 9
                let w = 0.05 + 0.07 * rng.f()
                let d = Self.dir(az)
                let pts = (0...3).map { k in d * (R + 0.006) + V3(0, y0 + len * Float(k) / 3, 0) }
                let radii: [Float] = [w * 1.5, w * 1.1, w * 0.7, 0.01]
                soots.append(Prim.tube(pts, radii: radii, sides: 6, seamTile: 0.3, material: soot, capEnd: true))
            }
            rig.add(soots, to: "body", lods: l...l)

            // Leg hinge blocks and fin shaft housings on the tank.
            for i in 0..<4 {
                let d = Self.dir(legAz[i])
                let q = simd_quatf(degrees: -legAz[i], axis: Y)
                rig.add(Self.box(V3(0.55, 1.2, 0.8), material: interstage, sub: [3, 2][l]),
                        Xform(translation: d * (R + 0.1) + V3(0, Self.legPivotY, 0), rotation: q), to: "body", lods: l...l)
                // Leg strut and pivot arm in the leg part.
                let pivot = d * (R + 0.35) + V3(0, Self.legPivotY, 0)
                let sleeve = [pivot, pivot + V3(0, -1.5, 0), pivot + V3(0, -3.2, 0), pivot + V3(0, -4.8, 0)]
                rig.add(Prim.tube(sleeve, radii: [0.32, 0.31, 0.30, 0.28], sides: [20, 10][l], seamTile: 0.4, material: leg, capEnd: true), to: "leg\(i)", lods: l...l)
                let ram = [pivot + V3(0, -4.6, 0), pivot + V3(0, -6.6, 0), pivot + V3(0, -8.7, 0)]
                rig.add(Prim.tube(ram, radii: [0.20, 0.20, 0.20], sides: [16, 8][l], seamTile: 0.3, material: piston, capEnd: true), to: "leg\(i)", lods: l...l)
                rig.add(Prim.cylinder(radius: 0.34, height: 0.35, bevel: 0.05, segments: [24, 12][l], material: interstage), Xform(translation: pivot + V3(0, -5.0, 0)), to: "leg\(i)", lods: l...l)
                rig.add(Prim.superellipsoid(V3(1.1, 0.22, 1.1), exponent: 4, subdivisions: [4, 2][l], material: piston), Xform(translation: pivot + V3(0, -8.9, 0)), to: "leg\(i)", lods: l...l)
                // Pivot barrel.
                rig.add(Prim.cylinder(radius: 0.28, height: 0.9, bevel: 0.04, segments: [20, 10][l], material: interstage),
                        Xform(translation: pivot + simd_cross(d, Y) * -0.45, rotation: simd_quatf(from: Y, to: simd_cross(d, Y))), to: "leg\(i)", lods: l...l)

                // Grid fin.
                let fd = Self.dir(finAz[i])
                let fq = simd_quatf(degrees: -finAz[i], axis: Y)
                let fpivot = fd * R + V3(0, Self.finY, 0)
                rig.add(Self.gridFin(material: fin, sub: [2, 1][l]), Xform(translation: fpivot, rotation: fq), to: "fin\(i)", lods: l...l)
            }

            // Nine engine bells: centre and eight around the octaweb.
            var offsets: [V2] = [V2(0, 0)]
            for k in 0..<8 {
                let a = Float(k) * .pi / 4
                offsets.append(V2(cos(a) * 1.15, sin(a) * 1.15))
            }
            let bp = Self.bellProfile([14, 7][l])
            for opt in 0..<2 {
                let shell = opt == 0 ? bell : bellHot
                let disc = opt == 0 ? "metal.heat-tint-cold" : glow
                for o in offsets {
                    let t = Xform(translation: V3(o.x, 0, o.y))
                    rig.add(Prim.lathe(bp, segments: [32, 14][l], seamTile: 0.3, material: shell), t, to: "bells", option: opt, lods: l...l)
                    rig.add(Prim.cylinder(radius: 0.40, height: 0.03, bevel: 0.004, segments: [24, 10][l], material: disc),
                            Xform(translation: V3(o.x, 0.02, o.y)), to: "bells", option: opt, lods: l...l)
                }
            }
            if l == 0 {
                rig.lights.append(RigLight(name: "plume", part: "bells", option: 1, position: V3(0, -2.5, 0), direction: V3(0, -1, 0),
                                           color: V3(1, 0.55, 0.22), intensity: 3000, attenuationRadius: 120))
            }
        }

        rig.states = [
            RigState("stowed"),
            RigState("deployed", ["legs": 1]),
            RigState("landing", ["legs": 1, "engine": 1], options: ["bells": 1]),
            RigState("entry", ["fins": 1, "engine": 1], options: ["bells": 1]),
            RigState("steer-left", ["fins": -1, "gimbal": -1]),
            RigState("steer-right", ["fins": 1, "gimbal": 1]),
        ]
        rig.defaultState = "deployed"
        return rig
    }
}
