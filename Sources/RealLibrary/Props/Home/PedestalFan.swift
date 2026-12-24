import simd
import Foundation

/// Oscillating pedestal fan, 1.2 m tall: weighted round base with speed buttons, two-stage telescoping pole with a
/// collar knob, yoke with tilt knobs, motor housing, 40 cm chrome wire cage (front and back grills with concentric
/// rings and radial ribs) and five twisted, cambered blades on a spinner hub. Cage faces +Z, base on y = 0, centered on X/Z.
/// Joints: `tilt` (head, degrees about X, negative tips the cage up) and `spin` (blades, degrees about the Z axis).
public struct PedestalFan: RealArticulated {
    public static let id = "pedestal-fan"
    public static let summary = "Pedestal fan, 1.2 m: wire cage with rings and ribs, 5 curved blades, motor, telescoping pole, round base; spin and tilt joints."
    public static let tags = ["prop", "appliance"]
    public static let budget = 15_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 32, elevation: 8, distance: 1.5, studio: true)

    /// Housing, base and pole plastic.
    public var body: MaterialKey = "plastic.gloss:ECEBE6"
    /// Cage wire, collar and pole upper stage.
    public var wire: MaterialKey = "metal.chrome"
    /// Blade plastic.
    public var blade: MaterialKey = "plastic.gloss:9CC8E6"
    /// Buttons and knobs.
    public var knob: MaterialKey = "plastic.matte:26262A"
    /// Cage radius (m).
    public var cageRadius: Float = 0.20
    public init() {}

    public func rig(seed: UInt64) -> Rig {
        var rng = SeededRNG(seed: seed)
        _ = rng.float()
        var rig = Rig(name: Self.id, lods: 3, switchDistances: [2.5, 7.0])
        let R = cageRadius, hy: Float = 1.0
        let flat = simd_quatf(degrees: 90, axis: V3(1, 0, 0))
        let seg = [48, 32, 20], rs = [4, 3, 3], ribs = [12, 10, 8], tubeSides = [24, 16, 10]
        rig.part("tilt", pivot: V3(0, hy, -0.10), joint: .hinge(axis: V3(1, 0, 0), -25...10, duration: 0.8))
        rig.part("spin", parent: "tilt", pivot: V3(0, hy, 0), joint: .hinge(axis: V3(0, 0, 1), -360...360, duration: 1.2))
        func zf(_ r: Float) -> Float { 0.030 + 0.060 * (1 - (r / R) * (r / R)) }
        func zb(_ r: Float) -> Float { -0.030 - 0.045 * (1 - (r / R) * (r / R)) }
        for l in 0..<3 {
            let n = seg[l]
            let bp: [V2] = [V2(0, 0.0), V2(0.185, 0.0), V2(0.200, 0.004), V2(0.204, 0.014), V2(0.198, 0.026), V2(0.170, 0.034), V2(0.100, 0.042),
                            V2(0.052, 0.058), V2(0.034, 0.090), V2(0.030, 0.110)]
            rig.base[l].add(Prim.lathe(Profile.smooth(bp, per: l == 0 ? 2 : 1), segments: n * 2 / 3, seamTile: 0.2, material: body), Xform.identity)
            for i in 0..<3 {
                rig.base[l].add(Prim.roundedBox(V3(0.034, 0.010, 0.020), radius: 0.004, bevelSegments: 2, material: knob),
                                Xform(translation: V3((Float(i) - 1) * 0.045, 0.040, 0.128), rotation: simd_quatf(degrees: -14, axis: V3(1, 0, 0))))
            }
            rig.base[l].add(Prim.tube([V3(0, 0.10, 0), V3(0, 0.62, 0)], radii: [0.0185, 0.0185], sides: tubeSides[l], seamTile: 0.1, material: body))
            rig.base[l].add(Prim.tube([V3(0, 0.60, 0), V3(0, 0.935, 0)], radii: [0.0135, 0.0135], sides: tubeSides[l], seamTile: 0.1, material: wire))
            rig.base[l].add(Prim.lathe(Profile.smooth([V2(0.0185, 0.58), V2(0.0245, 0.585), V2(0.0255, 0.605), V2(0.0245, 0.640), V2(0.0215, 0.648), V2(0.0185, 0.650)], per: 1),
                                       segments: n * 2 / 3, seamTile: 0.1, material: knob), Xform.identity)
            rig.base[l].add(Prim.lathe(Profile.smooth([V2(0, 0), V2(0.020, 0), V2(0.026, 0.010), V2(0.026, 0.040), V2(0.020, 0.052), V2(0, 0.054)], per: 1),
                                       segments: n * 2 / 3, seamTile: 0.1, material: body), Xform(translation: V3(0, 0.915, 0)))
            rig.base[l].add(Prim.roundedBox(V3(0.150, 0.016, 0.040), radius: 0.006, bevelSegments: 2, material: body), Xform(translation: V3(0, 0.918, -0.10)))
            for sx: Float in [-1, 1] {
                rig.base[l].add(Prim.roundedBox(V3(0.014, 0.080, 0.040), radius: 0.006, bevelSegments: 2, material: body), Xform(translation: V3(sx * 0.070, hy - 0.035, -0.10)))
                // Tilt knob: lathed along +Y, laid onto +X (right) or -X (left).
                rig.base[l].add(Prim.lathe(Profile.smooth([V2(0, 0), V2(0.016, 0), V2(0.018, 0.004), V2(0.018, 0.016), V2(0.014, 0.022), V2(0, 0.023)], per: 1),
                                           segments: n / 2, seamTile: 0.1, material: knob),
                                Xform(translation: V3(sx * 0.077, hy, -0.10), rotation: simd_quatf(degrees: sx > 0 ? -90 : 90, axis: V3(0, 0, 1))))
            }
            // Head (tilt): motor housing (lathed along local +Y, laid onto Z), cage rings and ribs, clip band.
            let H = V3(0, hy, 0)
            let mp: [V2] = [V2(0, -0.205), V2(0.030, -0.203), V2(0.048, -0.190), V2(0.058, -0.165), V2(0.062, -0.120), V2(0.060, -0.070), V2(0.052, -0.040), V2(0.040, -0.030), V2(0, -0.028)]
            rig.add(Prim.lathe(Profile.smooth(mp, per: l == 0 ? 2 : 1), segments: n * 2 / 3, seamTile: 0.2, material: body), Xform(translation: H, rotation: flat), to: "tilt", lods: l...l)
            rig.add(Prim.superellipsoid(V3(0.050, 0.070, 0.050), exponent: 2.6, subdivisions: [10, 6, 4][l], material: knob), Xform(translation: H + V3(0, 0.060, -0.080)), to: "tilt", lods: l...l)
            rig.add(Prim.torus(major: R, minor: 0.0040, segments: n, sides: rs[l] + 3, minorY: 0.016, material: wire), Xform(translation: H, rotation: flat), to: "tilt", lods: l...l)
            let fr: [Float] = [0.055, 0.105, 0.150, 0.192], br: [Float] = [0.110, 0.155, 0.192]
            for r in fr { rig.add(Prim.torus(major: r, minor: 0.0026, segments: n, sides: rs[l], material: wire), Xform(translation: H + V3(0, 0, zf(r)), rotation: flat), to: "tilt", lods: l...l) }
            for r in br { rig.add(Prim.torus(major: r, minor: 0.0026, segments: n, sides: rs[l], material: wire), Xform(translation: H + V3(0, 0, zb(r)), rotation: flat), to: "tilt", lods: l...l) }
            for k in 0..<ribs[l] {
                let a = Float(k) / Float(ribs[l]) * 2 * .pi, ca = cos(a), sa = sin(a)
                let rf = stride(from: Float(0.030), through: R, by: (R - 0.030) / 7).map { r in H + V3(ca * r, sa * r, zf(r)) }
                rig.add(Prim.tube(rf, radii: rf.map { _ in 0.0024 }, sides: rs[l], seamTile: 0.05, material: wire), to: "tilt", lods: l...l)
                let rb = stride(from: Float(0.060), through: R, by: (R - 0.060) / 5).map { r in H + V3(ca * r, sa * r, zb(r)) }
                rig.add(Prim.tube(rb, radii: rb.map { _ in 0.0024 }, sides: rs[l], seamTile: 0.05, material: wire), to: "tilt", lods: l...l)
            }
            rig.add(Prim.lathe(Profile.smooth([V2(0.0, 0.0), V2(0.026, 0.0), V2(0.030, 0.006), V2(0.026, 0.014), V2(0.0, 0.016)], per: 1), segments: n / 2, seamTile: 0.1, material: wire),
                    Xform(translation: H + V3(0, 0, zf(0.0) - 0.010), rotation: flat), to: "tilt", lods: l...l)
            // Spinner hub and five blades (spin about Z through the head center).
            let hub: [V2] = [V2(0, -0.040), V2(0.020, -0.038), V2(0.030, -0.028), V2(0.034, -0.005), V2(0.032, 0.018), V2(0.024, 0.036), V2(0.012, 0.046), V2(0, 0.049)]
            rig.add(Prim.lathe(Profile.smooth(hub, per: l == 0 ? 2 : 1), segments: n * 2 / 3, seamTile: 0.1, material: knob), Xform(translation: H, rotation: flat), to: "spin", lods: l...l)
            let nb = 8 - 1 * l, ring = [12, 10, 8][l]
            var bladeRings: [[V3]] = []
            let r0: Float = 0.030, r1: Float = R - 0.018
            for i in 0..<nb {
                let t = Float(i) / Float(nb - 1)
                let r = r0 + (r1 - r0) * t
                let chord = (0.034 + 0.050 * sin(min(1, t * 1.15) * .pi * 0.55)) * (t > 0.88 ? max(0.12, sqrt(max(0, 1 - pow((t - 0.88) / 0.12, 2)))) : 1)
                let thick: Float = 0.0035
                let tw = (38 - 22 * t) * Float.pi / 180
                let sweepX = 0.022 * t * t
                var pts: [V3] = []
                for j in 0..<ring {
                    let p = Float(j) / Float(ring) * 2 * .pi
                    let cx = chord / 2 * cos(p), cz = thick / 2 * sin(p) + 0.006 * (1 - pow(2 * cx / max(chord, 0.001), 2)) * chord / 0.08
                    let x = cx + sweepX
                    pts.append(V3(x * cos(tw) - cz * sin(tw), r, x * sin(tw) + cz * cos(tw)))
                }
                bladeRings.append(pts)
            }
            let bs = Prim.loft(bladeRings, capStart: true, capEnd: true, material: blade)
            for k in 0..<5 { rig.add(bs, Xform(translation: H, rotation: simd_quatf(angle: Float(k) * 2 * .pi / 5, axis: V3(0, 0, 1))), to: "spin", lods: l...l) }
        }
        rig.states = [RigState("rest"), RigState("tilt-up", ["tilt": -20]), RigState("tilt-down", ["tilt": 8]), RigState("spin", ["spin": 36])]
        groundAO(&rig, height: 0.05, floor: 0.7)
        return rig
    }
}
