import simd
import Foundation

/// Flying saucer, 46 m hull disc with a glass cockpit dome, 24 underside port lights, a tractor emitter lens, a rotating collar with 12 pods and an antenna spire.
/// Brushed titanium hull, gunmetal collar, tinted glass. Origin at the centre of the disc, up +Y.
/// Joints: `spin` 0...1 (collar one full turn), `beam` 0...1 (emitter lens off, dim at 0.33, full at 0.66, with a light each),
/// `tilt` -1...1 (disc roll about Z, 20 degrees) and `pods` 0...1 (pods extend 3 m outward).
public struct FlyingSaucer: RealArticulated {
    public static let id = "flying-saucer"
    public static let summary = "46 m flying saucer with glass dome, 24 port lights, emissive tractor lens, rotating 12 pod collar, spire and joints spin, beam, tilt, pods."
    public static let tags = ["prop", "aerospace", "ufo", "alien", "vehicle", "articulated", "centered-origin"]
    public static let budget = 25_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 30, elevation: 18, distance: 1.1, studio: true)

    /// Hull plating.
    public var hull: MaterialKey = "metal.titanium"
    /// Collar, pods and emitter housing.
    public var collar: MaterialKey = "metal.anodized-gunmetal"
    /// Cockpit dome.
    public var glass: MaterialKey = "glass.window-tint"
    /// Underside port lights.
    public var port: MaterialKey = "emissive.lamp-white"
    /// Emitter lens when `beam` is below 0.33.
    public var lensOff: MaterialKey = "metal.anodized-gunmetal"
    /// Emitter lens when `beam` is 0.33 or more.
    public var lensDim: MaterialKey = "emissive.lamp-white"
    /// Emitter lens when `beam` is 0.66 or more.
    public var lensFull: MaterialKey = "emissive.thruster-cyan"
    /// Pod tip lights.
    public var podLight: MaterialKey = "emissive.led-green"
    /// Spire beacon.
    public var beacon: MaterialKey = "emissive.led-red"
    public init() {}

    private static let radius: Float = 23
    private static let podCount = 12
    private static let portCount = 24
    private static let podTravel: Float = 3

    /// Hull half-profile, (radius, y) from the bottom pole to the top pole, rim at y 0.
    private static func hullY(_ r: Float) -> Float {
        let s = pow(min(1, r / radius), 1 / 0.45)
        let c = sqrt(max(0, 1 - s * s))
        return -c * 2.0   // bottom
    }

    private static func hullProfile(_ n: Int) -> [V2] {
        var p: [V2] = []
        for j in 0..<n {
            let th = Float.pi * Float(j) / Float(n - 1)
            let r = radius * pow(max(0, sin(th)), 0.45)
            let c = cos(th)
            let y = -c * (c < 0 ? 3.4 : 2.0)
            p.append(V2(j == 0 || j == n - 1 ? 0 : max(r, 0.02), y))
        }
        return p
    }

    public func rig(seed: UInt64) -> Rig {
        var rig = Rig(name: Self.id, lods: 2, switchDistances: [80])
        let X = V3(1, 0, 0), Y = V3(0, 1, 0), Z = V3(0, 0, 1)

        // Drivers first so mimics resolve.
        _ = rig.part("spin", pivot: .zero, joint: .hinge(axis: X, 0...1, duration: 6.0))
        _ = rig.part("beam", pivot: .zero, joint: .hinge(axis: X, 0...1, duration: 0.8))
        _ = rig.part("tilt", pivot: .zero, joint: .hinge(axis: X, -1...1, duration: 2.0))
        _ = rig.part("pods", pivot: .zero, joint: .hinge(axis: X, 0...1, duration: 1.6))

        _ = rig.part("body", pivot: .zero, joint: Joint(.revolute, axis: Z, range: -20...20, mimic: .init("tilt", ratio: 20)))
        _ = rig.part("collar", parent: "body", pivot: .zero, joint: Joint(.revolute, axis: Y, range: 0...360, mimic: .init("spin", ratio: 360)))
        _ = rig.part("lens", parent: "body", pivot: .zero, joint: .fixed, options: 3)
        rig.optionLinks = [RigOptionLink(part: "lens", joint: "beam", thresholds: [0.33, 0.66])]
        for i in 0..<Self.podCount {
            let a = Float(i) * 2 * .pi / Float(Self.podCount)
            let d = V3(sin(a), 0, cos(a))
            _ = rig.part("pod\(i)", parent: "collar", pivot: d * 21.4, joint: Joint(.prismatic, axis: d, range: 0...Self.podTravel, mimic: .init("pods", ratio: Self.podTravel)))
        }

        for l in 0..<2 {
            let stations = [64, 32][l], radial = [48, 32][l]

            // Hull lens-shaped disc.
            rig.add(Prim.lathe(Self.hullProfile(stations), segments: radial, seamTile: 0.5, material: hull), to: "body", lods: l...l)

            // Cockpit dome: glass ellipsoid cap on the upper hull plus a metal base ring.
            let dn = [20, 10][l]
            var dome: [V2] = []
            for j in 0..<dn {
                let t = Float(j) / Float(dn - 1) * .pi / 2
                dome.append(V2(j == dn - 1 ? 0 : 7.0 * cos(t), 3.2 + 5.2 * sin(t)))
            }
            rig.add(Prim.lathe(dome, segments: radial, seamTile: 0.5, material: glass), to: "body", lods: l...l)
            rig.add(Prim.torus(major: 7.0, minor: 0.35, segments: radial, sides: [14, 8][l], material: collar), Xform(translation: V3(0, 3.25, 0)), to: "body", lods: l...l)

            // Spire on the dome.
            var path: [V3] = [], radii: [Float] = []
            for k in 0...6 {
                let u = Float(k) / 6
                path.append(V3(0, 8.3 + 8 * u, 0))
                radii.append(0.3 * (1 - u) + 0.05)
            }
            rig.add(Prim.tube(path, radii: radii, sides: [16, 8][l], seamTile: 0.5, material: collar, capEnd: true), to: "body", lods: l...l)
            rig.add(Prim.superellipsoid(V3(0.7, 0.7, 0.7), exponent: 2, subdivisions: [4, 2][l], material: beacon), Xform(translation: V3(0, 16.5, 0)), to: "body", lods: l...l)

            // Underside: 24 port lights on a ring, bezels.
            let pr: Float = 14
            let py = Self.hullY(pr)
            var ports = Surface(material: port)
            var bezels = Surface(material: collar)
            for i in 0..<Self.portCount {
                let a = Float(i) * 2 * .pi / Float(Self.portCount)
                let p = V3(sin(a) * pr, py, cos(a) * pr)
                ports.append(Prim.lathe([V2(0, -0.12), V2(0.55, -0.12), V2(0.6, 0)], segments: [14, 8][l], seamTile: 0.5, material: port), Xform(translation: p))
                bezels.append(Prim.torus(major: 0.7, minor: 0.12, segments: [14, 8][l], sides: 6, material: collar), Xform(translation: p))
            }
            rig.add(ports, to: "body", lods: l...l)
            rig.add(bezels, to: "body", lods: l...l)

            // Tractor emitter: housing ring and lens in three states.
            let ey = Self.hullY(0.01)
            rig.add(Prim.torus(major: 4.4, minor: 0.45, segments: radial, sides: [14, 8][l], material: collar), Xform(translation: V3(0, ey + 0.05, 0)), to: "body", lods: l...l)
            let ln = [14, 8][l]
            var lensProfile: [V2] = []
            for j in 0..<ln {
                let t = Float(j) / Float(ln - 1) * .pi / 2
                lensProfile.append(V2(j == 0 ? 0 : 4.0 * sin(t), ey - 1.4 * cos(t)))
            }
            for (opt, m) in [(0, lensOff), (1, lensDim), (2, lensFull)] {
                rig.add(Prim.lathe(lensProfile, segments: radial, seamTile: 0.5, material: m), to: "lens", option: opt, lods: l...l)
            }

            // Outer collar torus.
            rig.add(Prim.torus(major: 23.2, minor: 1.1, segments: [96, 48][l], sides: [12, 8][l], minorY: 0.8, material: collar), to: "collar", lods: l...l)

            // Pods, capsule pointing radially with a tip light.
            for i in 0..<Self.podCount {
                let a = Float(i) * 2 * .pi / Float(Self.podCount)
                let d = V3(sin(a), 0, cos(a))
                let q = simd_quatf(from: Y, to: d)
                let c = d * 21.4
                let pn = [8, 5][l]
                var prof: [V2] = []
                for j in 0..<pn {
                    let u = Float(j) / Float(pn - 1)
                    prof.append(V2(j == 0 || j == pn - 1 ? 0 : 0.9 * sin(u * .pi), 3.2 * u - 1.6))
                }
                rig.add(Prim.lathe(prof, segments: [16, 10][l], seamTile: 0.5, material: collar), Xform(translation: c, rotation: q), to: "pod\(i)", lods: l...l)
                rig.add(Prim.superellipsoid(V3(0.8, 0.8, 0.8), exponent: 2, subdivisions: [3, 2][l], material: podLight), Xform(translation: c + d * 3.4), to: "pod\(i)", lods: l...l)
            }
        }

        // Lights: lens glow on option 1 and 2, spot beam on option 2, ring wash always.
        rig.lights.append(RigLight(name: "lensGlow", part: "lens", option: 2, position: V3(0, Self.hullY(0.01) - 1.6, 0),
                                   direction: V3(0, -1, 0), color: V3(0.2, 0.75, 1), intensity: 9000, attenuationRadius: 60))
        rig.lights.append(RigLight(name: "ringWash", part: "body", position: V3(0, Self.hullY(14) - 1, 0),
                                   direction: V3(0, -1, 0), color: V3(1, 0.95, 0.85), intensity: 1200, attenuationRadius: 40))

        rig.states = [
            RigState("rest"),
            RigState("hover", ["beam": 0.5]),
            RigState("deploy", ["pods": 1, "beam": 0.5, "spin": 0.5]),
            RigState("abduct", ["pods": 1, "beam": 1, "spin": 0.5, "tilt": 0.2], options: ["lens": 2]),
            RigState("bank-left", ["tilt": 1, "beam": 0.5]),
            RigState("bank-right", ["tilt": -1, "beam": 0.5]),
        ]
        rig.defaultState = "hover"
        return rig
    }
}
