import simd
import Foundation

/// Orbital weapons satellite, 14 m long with a gold foil bus, two 18 m folding solar wings, a 4 m dish on an arm,
/// a telescoping barrel cannon with four emissive coil rings, radiator fins and rear thrusters.
/// Origin at the bus centre, barrel +Z, up +Y, wings along +X and -X.
/// Joints: `wings` 0...1 (six-panel accordion unfolds), `barrel` 0...1 (barrel slides 6 m out, tip at z 11.8 when 1),
/// `charge` 0...1 (coil rings switch to emissive at 0.5, with a blue white point light) and `aim` -1...1 (barrel and coils
/// yaw 25 degrees about +Y, positive turns toward +X).
public struct OrbitalSatellite: RealArticulated {
    public static let id = "orbital-satellite"
    public static let summary = "14 m weapons satellite with gold foil bus, two 18 m folding solar wings, 4 m dish, telescoping barrel with emissive coil rings and joints wings, barrel, charge."
    public static let tags = ["prop", "aerospace", "space", "satellite", "weapon", "articulated", "centered-origin"]
    public static let budget = 14_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 38, elevation: 16, distance: 1.1, studio: true)

    /// Bus foil.
    public var hull: MaterialKey = "insulation.foil-gold"
    /// Bus bands, collar and muzzle.
    public var band: MaterialKey = "metal.titanium"
    /// Barrel tube and coil housings.
    public var barrel: MaterialKey = "metal.anodized-gunmetal"
    /// Coil strips when `charge` is below 0.5.
    public var coilOff: MaterialKey = "metal.anodized-black"
    /// Coil strips when `charge` is 0.5 or more.
    public var coilOn: MaterialKey = "emissive.thruster-cyan"
    /// Solar cells.
    public var cells: MaterialKey = "solar.cell"
    /// Wing yokes.
    public var yoke: MaterialKey = "mli.blanket"
    /// Dish and arm.
    public var dish: MaterialKey = "metal.powder-white"
    /// Dish feed horn and struts.
    public var feed: MaterialKey = "metal.satin-aluminum"
    /// Radiator fins.
    public var radiator: MaterialKey = "thermal.radiator-white"
    /// Thruster bells.
    public var thruster: MaterialKey = "metal.anodized-black"
    /// Star tracker lens.
    public var lens: MaterialKey = "glass.lens-coated"
    public init() {}

    private static let busSize = V3(2.8, 2.8, 5.8)
    private static let busCentre = V3(0, 0, -0.3)
    private static let yokeLen: Float = 1.0
    private static let panels = 6
    private static let panelLen: Float = 2.6
    private static let panelChord: Float = 3.6
    private static let barrelZ0: Float = 3.0
    private static let barrelZ1: Float = 11.8
    private static let slide: Float = 6
    private static let coilZ: [Float] = [4.6, 6.6, 8.6, 10.2]
    private static let dishPos = V3(-1.0, 3.6, 0.6)
    private static let dishNormal = V3(0.15, 0.8, 0.58).normalized
    private static let dishRadius: Float = 2.0
    private static let dishFocal: Float = 1.6

    private static func smooth(_ a: Float, _ b: Float, _ x: Float) -> Float {
        let t = min(1, max(0, (x - a) / (b - a)))
        return t * t * (3 - 2 * t)
    }

    /// Barrel radius at asset z, three telescoping sections with soft steps.
    private static func barrelRadius(_ z: Float) -> Float {
        let u = (z - barrelZ0) / (barrelZ1 - barrelZ0)
        var r: Float = 0.52
        r -= 0.08 * smooth(0.32, 0.36, u)
        r -= 0.08 * smooth(0.65, 0.69, u)
        return r
    }

    // MARK: Rig

    public func rig(seed: UInt64) -> Rig {
        _ = seed // deterministic, no randomness
        var rig = Rig(name: Self.id, lods: 2, switchDistances: [60])
        let X = V3(1, 0, 0), Y = V3(0, 1, 0), Z = V3(0, 0, 1)
        let toZ = simd_quatf(from: Y, to: Z)
        let toBack = simd_quatf(from: Y, to: V3(0, 0, -1))

        // Drivers first so mimics resolve.
        _ = rig.part("wings", pivot: .zero, joint: .hinge(axis: X, 0...1, duration: 4.0))
        _ = rig.part("barrel", pivot: .zero, joint: .hinge(axis: X, 0...1, duration: 2.4))
        _ = rig.part("charge", pivot: .zero, joint: .hinge(axis: X, 0...1, duration: 2.0))
        _ = rig.part("aim", pivot: .zero, joint: .hinge(axis: X, -1...1, duration: 1.6))

        _ = rig.part("hull", pivot: .zero, joint: .fixed)
        _ = rig.part("aimY", parent: "hull", pivot: .zero, joint: Joint(.revolute, axis: Y, range: -25...25, mimic: .init("aim", ratio: 25)))
        _ = rig.part("slide", parent: "aimY", pivot: .zero, joint: Joint(.prismatic, axis: Z, range: -Self.slide...0, mimic: .init("barrel", ratio: Self.slide, offset: -Self.slide)))
        _ = rig.part("coils", parent: "slide", pivot: .zero, joint: .fixed, options: 2)
        rig.optionLinks = [RigOptionLink(part: "coils", joint: "charge", thresholds: [0.5])]

        // Wing hinge chain. Panel 0 is fixed to the yoke, panels 1 to 5 fold in an accordion (alternating 170 degrees).
        let x0 = Self.busSize.x / 2 + Self.yokeLen
        for side: Float in [1, -1] {
            let tag = side > 0 ? "R" : "L"
            var parent = "hull"
            for k in 1..<Self.panels {
                let a: Float = side * (k % 2 == 1 ? 1 : -1) * 170
                let name = "w\(tag)\(k)"
                _ = rig.part(name, parent: parent, pivot: V3(side * (x0 + Float(k) * Self.panelLen), 0, 0),
                             joint: Joint(.revolute, axis: Z, range: -180...180, mimic: .init("wings", ratio: -a, offset: a)))
                parent = name
            }
        }

        // Dish frame helpers.
        let dQ = simd_quatf(from: Y, to: Self.dishNormal)
        func dw(_ p: V3) -> V3 { Self.dishPos + dQ.act(p) }

        for l in 0..<2 {
            let sides = [48, 24][l]
            let stations = [64, 32][l]

            // Bus: gold foil body, two titanium bands, rear and front trim.
            rig.add(Prim.roundedBox(Self.busSize, radius: 0.12, bevelSegments: 2, material: hull), Xform(translation: Self.busCentre), to: "hull", lods: l...l)
            for z: Float in [-2.3, 1.6] {
                rig.add(Prim.roundedBox(V3(2.92, 2.92, 0.2), radius: 0.05, bevelSegments: 1, material: band), Xform(translation: V3(0, 0, z)), to: "hull", lods: l...l)
            }

            // Collar around the barrel base, axis +Z from z 2.6.
            rig.add(Prim.lathe([V2(0, 0), V2(1.15, 0), V2(1.15, 0.6), V2(0, 0.6)], segments: sides, seamTile: 0.5, material: band),
                    Xform(translation: V3(0, 0, 2.6), rotation: toZ), to: "hull", lods: l...l)

            // Star tracker lens on the front face.
            rig.add(Prim.lathe([V2(0, 0), V2(0.28, 0), V2(0.28, 0.12), V2(0.22, 0.18), V2(0, 0.18)], segments: [24, 12][l], seamTile: 0.5, material: lens),
                    Xform(translation: V3(0.8, 0.75, 2.6), rotation: toZ), to: "hull", lods: l...l)

            // Rear thrusters.
            for sx: Float in [1, -1] { for sy: Float in [1, -1] {
                let bell = [V2(0, 0), V2(0.22, 0), V2(0.22, 0.25), V2(0.4, 0.65), V2(0.34, 0.65)]
                rig.add(Prim.lathe(bell, segments: [16, 10][l], seamTile: 0.5, material: thruster),
                        Xform(translation: V3(sx * 0.95, sy * 0.95, -3.2), rotation: toBack), to: "hull", lods: l...l)
            }}

            // Radiator fins, two above and two below the bus.
            for sx: Float in [1, -1] { for sy: Float in [1, -1] {
                rig.add(Prim.roundedBox(V3(0.06, 1.2, 2.2), radius: 0.02, bevelSegments: 1, material: radiator),
                        Xform(translation: V3(sx * 0.6, sy * 2.0, -1.6)), to: "hull", lods: l...l)
            }}

            // Wings: yokes plus six cell panels per side.
            for side: Float in [1, -1] {
                let tag = side > 0 ? "R" : "L"
                rig.add(Prim.roundedBox(V3(Self.yokeLen + 0.1, 0.14, 0.5), radius: 0.04, bevelSegments: 1, material: yoke),
                        Xform(translation: V3(side * (Self.busSize.x / 2 + Self.yokeLen / 2 - 0.05), 0, 0)), to: "hull", lods: l...l)
                for k in 0..<Self.panels {
                    let cx = side * (x0 + (Float(k) + 0.5) * Self.panelLen)
                    let panel = Prim.roundedBox(V3(Self.panelLen - 0.04, 0.06, Self.panelChord), radius: 0.015, bevelSegments: 1, material: cells)
                    rig.add(panel, Xform(translation: V3(cx, 0, 0)), to: k == 0 ? "hull" : "w\(tag)\(k)", lods: l...l)
                }
            }

            // Barrel: 64 stations along +Z with telescoping steps (radius from barrelRadius).
            var path: [V3] = [], radii: [Float] = []
            for j in 0..<stations {
                let z = Self.barrelZ0 + (Self.barrelZ1 - Self.barrelZ0) * Float(j) / Float(stations - 1)
                path.append(V3(0, 0, z))
                radii.append(Self.barrelRadius(z))
            }
            rig.add(Prim.tube(path, radii: radii, sides: sides, seamTile: 0.5, material: barrel, capEnd: true), to: "slide", lods: l...l)

            // Muzzle brake.
            rig.add(Prim.lathe([V2(0.34, 0), V2(0.5, 0), V2(0.5, 0.5), V2(0.37, 0.5)], segments: sides, seamTile: 0.5, material: band),
                    Xform(translation: V3(0, 0, 11.3), rotation: toZ), to: "slide", lods: l...l)

            // Coil rings: housing always, strip dark (option 0) or emissive (option 1).
            for z in Self.coilZ {
                let br = Self.barrelRadius(z)
                let rout = br + 0.3
                let housing = [V2(br * 0.98, 0), V2(rout, 0.05), V2(rout, 0.35), V2(br * 0.98, 0.4)]
                rig.add(Prim.lathe(housing, segments: sides, seamTile: 0.5, material: barrel), Xform(translation: V3(0, 0, z - 0.2), rotation: toZ), to: "slide", lods: l...l)
                for (opt, m) in [(0, coilOff), (1, coilOn)] {
                    rig.add(Prim.lathe([V2(rout + 0.012, 0.12), V2(rout + 0.012, 0.28)], segments: sides, seamTile: 0.5, material: m),
                            Xform(translation: V3(0, 0, z - 0.2), rotation: toZ), to: "coils", option: opt, lods: l...l)
                }
            }

            // Dish: thick paraboloid shell (back surface then front surface), double sided by construction.
            let n = 6
            var profile: [V2] = []
            for i in 0...n {
                let r = Self.dishRadius * Float(i) / Float(n)
                profile.append(V2(r, r * r / (4 * Self.dishFocal) - 0.07))
            }
            for i in stride(from: n, through: 0, by: -1) {
                let r = Self.dishRadius * Float(i) / Float(n)
                profile.append(V2(r, r * r / (4 * Self.dishFocal)))
            }
            rig.add(Prim.lathe(profile, segments: sides, seamTile: 0.5, material: dish), Xform(translation: Self.dishPos, rotation: dQ), to: "hull", lods: l...l)

            // Feed horn and three struts from the rim to the focus.
            let focus = V3(0, Self.dishFocal, 0)
            rig.add(Prim.lathe([V2(0, 0), V2(0.12, 0), V2(0.2, 0.3), V2(0, 0.3)], segments: [24, 12][l], seamTile: 0.5, material: feed),
                    Xform(translation: dw(focus), rotation: dQ), to: "hull", lods: l...l)
            let rimY = Self.dishRadius * Self.dishRadius / (4 * Self.dishFocal)
            for s in 0..<3 {
                let a = Float(s) * 2 * .pi / 3 + 0.5
                let rim = V3(Self.dishRadius * cos(a), rimY, Self.dishRadius * sin(a))
                let mid = (rim + focus) / 2
                rig.add(Prim.tube([dw(rim), dw(mid), dw(focus)], radii: [0.03, 0.026, 0.024], sides: 8, seamTile: 0.1, material: feed, capEnd: false), to: "hull", lods: l...l)
            }

            // Arm from the bus roof to the dish back.
            let base = V3(Self.dishPos.x, Self.busCentre.y + Self.busSize.y / 2 - 0.1, Self.dishPos.z)
            let top = dw(V3(0, -0.08, 0))
            let arm: [V3] = (0..<5).map { base + (top - base) * (Float($0) / 4) }
            rig.add(Prim.tube(arm, radii: [0.18, 0.15, 0.13, 0.12, 0.16], sides: 12, seamTile: 0.3, material: dish, capEnd: true), to: "hull", lods: l...l)
        }

        // Charge light at the barrel mid span, lit with the coils.
        rig.lights.append(RigLight(name: "coilGlow", part: "coils", option: 1, position: V3(0, 0, 8.4),
                                   direction: Z, color: V3(0.55, 0.8, 1.0), intensity: 1500, attenuationRadius: 60))

        rig.states = [
            RigState("rest"),
            RigState("deployed", ["wings": 1, "barrel": 1]),
            RigState("charging", ["wings": 1, "barrel": 1, "charge": 0.5]),
            RigState("charged", ["wings": 1, "barrel": 1, "charge": 1], options: ["coils": 1]),
            RigState("aim-left", ["wings": 1, "barrel": 1, "charge": 1, "aim": -1], options: ["coils": 1]),
            RigState("aim-right", ["wings": 1, "barrel": 1, "charge": 1, "aim": 1], options: ["coils": 1]),
        ]
        rig.defaultState = "deployed"
        return rig
    }
}
