import simd
import Foundation

/// Full-size police sedan, 5.1 m long, 1.95 m wide, 1.5 m tall (roof) with a 0.12 m light bar. Front faces +Z, driver side is +X.
/// Black and white livery: white doors and roof, black hood, fenders and trunk lid, push bumper, spotlight, roof light bar
/// (red left, blue right), grille lights, four wheels.
///
/// Parts: `doorL`, `doorR` (0...70), `trunk` (0...55), `spotlight` (yaw -70...70), `wheelFL/FR` (steer -35...35),
/// spin `spinFL/FR/RL/RR` (degrees). States `parked`, `doorsOpen`, `trunkOpen`.
public struct PoliceCruiser: RealArticulated {
    public static let id = "police-cruiser"
    public static let summary = "Black and white police sedan: light bar, push bumper, spotlight, opening doors and trunk, steerable wheels."
    public static let tags = ["prop", "vehicle", "police", "road", "street", "urban", "metal", "articulated"]
    public static let budget = 22_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 38, elevation: 10, distance: 1.0)

    /// Roof light bar centre (asset space) for runtime lights.
    public static let lightBarCenter = V3(0, 1.62, 0.1)
    public static let redLamp = V3(0.42, 1.62, 0.1)
    public static let blueLamp = V3(-0.42, 1.62, 0.1)
    public static let wheelbase: Float = 2.95
    public static let tireRadius: Float = 0.34

    static let frontAxleZ: Float = 1.5, rearAxleZ: Float = -1.45, track: Float = 0.82

    public init() {}

    static func wheel(lod: Int, outward: Float) -> [Surface] {
        let R = tireRadius, hw: Float = 0.115
        let seg = lod == 0 ? 36 : 16
        let p: [V2] = [V2(0.2, -0.09), V2(0.27, -hw), V2(0.32, -0.11), V2(R, -0.085), V2(R, 0.085), V2(0.32, 0.11), V2(0.27, hw), V2(0.2, 0.09)]
        let toX = simd_quatf(angle: -.pi / 2, axis: V3(0, 0, 1))
        var out = [Prim.lathe(p, segments: seg, seamTile: 0.3, material: "rubber.truck-tire").transformed(Xform(rotation: toX))]
        out.append(HK.cyl(r: 0.2, len: 0.02, at: V3(outward * (hw - 0.005), 0, 0), axis: V3(1, 0, 0), mat: "metal.chrome", seg: lod == 0 ? 28 : 12, bevel: 0.004))
        out.append(HK.cyl(r: 0.05, len: 0.03, at: V3(outward * hw, 0, 0), axis: V3(1, 0, 0), mat: "plastic.black", seg: 10))
        return out
    }

    public func rig(seed: UInt64) -> Rig {
        var rig = Rig(name: Self.id, lods: 2, switchDistances: [14])
        let white: MaterialKey = "metal.painted:F2F3F4", black: MaterialKey = "metal.painted:101113"
        let glass: MaterialKey = "plastic.gloss:121518", chrome: MaterialKey = "metal.chrome", trim: MaterialKey = "plastic.black"
        let blue: MaterialKey = "plastic.gloss:1A3CFF", red: MaterialKey = "emissive.signal-red"

        for l in 0..<2 {
            var m = Model(name: Self.id)
            let s = l == 0 ? 2 : 1
            // Lower body, black front and rear clips, white mid section. Outlines are (z, y).
            m.add(VK.side([V2(-2.5, 0.42), V2(2.45, 0.42), V2(2.55, 0.62), V2(2.5, 0.84), V2(1.7, 0.96), V2(0.95, 1.0), V2(-0.8, 1.0), V2(-1.7, 1.0), V2(-2.5, 0.96), V2(-2.56, 0.64)],
                           width: 1.95, bevel: 0.04, seg: s, mat: white))
            m.add(VK.side([V2(0.95, 0.9), V2(2.5, 0.84), V2(2.55, 0.62), V2(2.45, 0.42), V2(0.95, 0.42)], width: 1.96, bevel: 0.03, seg: s, mat: black))
            m.add(VK.side([V2(-1.7, 0.98), V2(-2.5, 0.96), V2(-2.56, 0.64), V2(-2.5, 0.42), V2(-1.7, 0.42)], width: 1.96, bevel: 0.03, seg: s, mat: black))
            // Greenhouse.
            m.add(VK.side([V2(-1.3, 1.0), V2(-0.95, 1.46), V2(0.45, 1.48), V2(1.0, 1.0)], width: 1.7, bevel: 0.012, seg: s, mat: glass))
            m.add(VK.span(V3(-0.86, 1.455, -1.0), V3(0.86, 1.5, 0.45), white, r: 0.02, seg: s))
            for sx: Float in [-1, 1] {
                // Pillars, mirrors, wipers-side trim, lamps.
                m.add(HK.box(V3(0.06, 0.5, 0.07), V3(sx * 0.87, 1.24, -0.28), trim, r: 0.01, seg: 1))
                m.add(HK.box(V3(0.12, 0.09, 0.17), V3(sx * 1.02, 1.1, 0.95), black, r: 0.02, seg: s))
                m.add(HK.box(V3(0.36, 0.1, 0.05), V3(sx * 0.7, 0.78, 2.56), "emissive.warm", r: 0.01, seg: 1))
                m.add(HK.box(V3(0.4, 0.09, 0.04), V3(sx * 0.72, 0.8, -2.58), red, r: 0.01, seg: 1))
                m.add(HK.box(V3(0.14, 0.05, 0.03), V3(sx * 0.42, 0.62, 2.58), blue, r: 0.008, seg: 1))
            }
            // Push bumper, grille, plates.
            m.add(HK.box(V3(1.5, 0.26, 0.1), V3(0, 0.55, 2.62), trim, r: 0.03, seg: s))
            for sx: Float in [-1, 1] { m.add(HK.cyl(r: 0.018, len: 0.5, at: V3(sx * 0.5, 0.58, 2.66), axis: V3(0, 1, 0), mat: chrome, seg: 8)) }
            m.add(HK.box(V3(1.1, 0.1, 0.02), V3(0, 0.75, 2.58), trim, r: 0.004, seg: 1))
            m.add(HK.box(V3(0.5, 0.12, 0.012), V3(0, 0.62, -2.59), "plastic.white", r: 0.004, seg: 1))
            // Roof light bar: housing, red and blue domes.
            m.add(HK.box(V3(1.3, 0.05, 0.3), V3(0, 1.545, 0.1), trim, r: 0.015, seg: 1))
            m.add(Prim.lathe([V2(0, 0), V2(0.2, 0), V2(0.21, 0.03), V2(0.17, 0.07), V2(0.09, 0.1), V2(0, 0.11)], segments: l == 0 ? 28 : 12, material: red)
                .transformed(Xform(translation: V3(0.42, 1.57, 0.1))))
            m.add(Prim.lathe([V2(0, 0), V2(0.2, 0), V2(0.21, 0.03), V2(0.17, 0.07), V2(0.09, 0.1), V2(0, 0.11)], segments: l == 0 ? 28 : 12, material: blue)
                .transformed(Xform(translation: V3(-0.42, 1.57, 0.1))))
            m.add(HK.box(V3(0.24, 0.05, 0.22), V3(0, 1.58, 0.1), "plastic.white", r: 0.01, seg: 1))
            // Hood seam, trunk lid panel and antennas.
            m.add(HK.cyl(r: 0.004, len: 0.5, at: V3(0.3, 1.8, -1.3), axis: V3(0, 1, 0), mat: trim, seg: 6))
            m.add(HK.box(V3(0.24, 0.02, 0.06), V3(0, 1.5, -1.0), trim, r: 0.005, seg: 1))
            // Axles (hidden under the body, keep wheels attached visually).
            m.add(HK.cyl(r: 0.04, len: 1.6, at: V3(0, Self.tireRadius, Self.frontAxleZ), axis: V3(1, 0, 0), mat: trim, seg: 8))
            m.add(HK.cyl(r: 0.04, len: 1.6, at: V3(0, Self.tireRadius, Self.rearAxleZ), axis: V3(1, 0, 0), mat: trim, seg: 8))
            rig.base[l] = m
        }

        // Wheels.
        rig.part("wheelFL", pivot: V3(Self.track, Self.tireRadius, Self.frontAxleZ), joint: .hinge(axis: .up, -35...35, duration: 1.0))
        rig.part("wheelFR", pivot: V3(-Self.track, Self.tireRadius, Self.frontAxleZ), joint: .hinge(axis: .up, -35...35, duration: 1.0))
        rig.part("spinFL", parent: "wheelFL", pivot: V3(Self.track, Self.tireRadius, Self.frontAxleZ), joint: .hinge(axis: V3(1, 0, 0), -360...360, duration: 2))
        rig.part("spinFR", parent: "wheelFR", pivot: V3(-Self.track, Self.tireRadius, Self.frontAxleZ), joint: .hinge(axis: V3(1, 0, 0), -360...360, duration: 2))
        rig.part("spinRL", pivot: V3(Self.track, Self.tireRadius, Self.rearAxleZ), joint: .hinge(axis: V3(1, 0, 0), -360...360, duration: 2))
        rig.part("spinRR", pivot: V3(-Self.track, Self.tireRadius, Self.rearAxleZ), joint: .hinge(axis: V3(1, 0, 0), -360...360, duration: 2))
        for l in 0..<2 {
            for (part, x, z, out) in [("spinFL", Self.track, Self.frontAxleZ, Float(1)), ("spinFR", -Self.track, Self.frontAxleZ, -1),
                                      ("spinRL", Self.track, Self.rearAxleZ, 1), ("spinRR", -Self.track, Self.rearAxleZ, -1)] {
                for sf in Self.wheel(lod: l, outward: out) {
                    rig.add(sf, Xform(translation: V3(x, Self.tireRadius, z)), to: part, lods: l...l)
                }
            }
        }

        // Doors (white panel with glass inset), hinged at the front edge.
        rig.part("doorL", pivot: V3(0.975, 1.0, 0.95), joint: .hinge(axis: V3(0, -1, 0), 0...70, duration: 1.0))
        rig.part("doorR", pivot: V3(-0.975, 1.0, 0.95), joint: .hinge(axis: V3(0, 1, 0), 0...70, duration: 1.0))
        for (part, sx) in [("doorL", Float(1)), ("doorR", -1)] {
            let panel: [V2] = [V2(-1.0, 0.5), V2(-1.0, 1.0), V2(0.95, 1.0), V2(0.95, 0.5)]
            rig.add(VK.side(Shape2D.rounded(panel, radius: 0.03, segments: 2), width: 0.05, x: sx * 0.975, bevel: 0.012, seg: 2, mat: white), to: part)
            let win: [V2] = [V2(-0.9, 1.02), V2(-0.6, 1.4), V2(0.4, 1.42), V2(0.9, 1.02)]
            rig.add(VK.side(Shape2D.rounded(win, radius: 0.02, segments: 2), width: 0.012, x: sx * 0.96, bevel: 0.003, seg: 1, mat: glass), to: part)
            rig.add(HK.box(V3(0.03, 0.03, 0.16), V3(sx * 1.0, 0.95, -0.55), chrome, r: 0.008, seg: 1), to: part)
            // Shield decal.
            rig.add(HK.box(V3(0.005, 0.16, 0.2), V3(sx * 1.002, 0.72, 0.1), "metal.painted:1A3CFF", r: 0.002, seg: 1), to: part, lods: 0...0)
        }

        // Trunk lid hinged at the rear window base.
        rig.part("trunk", pivot: V3(0, 1.0, -1.7), joint: .hinge(axis: V3(1, 0, 0), 0...55, duration: 1.0))
        rig.add(HK.box(V3(1.7, 0.04, 0.8), V3(0, 1.0, -2.1), black, r: 0.015, seg: 2), to: "trunk")

        // Pillar spotlight on the driver side A-pillar.
        rig.part("spotlight", pivot: V3(1.0, 1.25, 0.6), joint: .hinge(axis: .up, -70...70, duration: 0.6))
        rig.add(HK.cyl(r: 0.06, len: 0.2, at: V3(1.06, 1.25, 0.7), axis: V3(0, 0, 1), mat: black, seg: 14), to: "spotlight")
        rig.add(HK.cyl(r: 0.045, len: 0.01, at: V3(1.06, 1.25, 0.805), axis: V3(0, 0, 1), mat: "emissive.lamp-white", seg: 14), to: "spotlight")

        groundAO(&rig, height: 0.3)
        rig.states = [
            RigState("parked"),
            RigState("doorsOpen", ["doorL": 55, "doorR": 55]),
            RigState("trunkOpen", ["trunk": 50]),
        ]
        return rig
    }
}
