import simd
import Foundation

/// Passenger area of a Type C school bus at 1:1, viewed from the aisle. Floor at y = 0, aisle on x = 0, front
/// (driver, windshield, door) at +Z = 6.5, rear emergency door at -Z = -6.5. Ten rows per side, green vinyl
/// bench seats with chrome grab rails, yellow body panels, window frames and four ceiling fluorescent tubes.
///
/// Parts: `stopArm` (0...90 degrees, folds out from the driver side), `door` (0...95, folding entry door),
/// `lights` (empty driver 0...1 read by the lens for the tubes). States `cruise`, `stopped`.
public struct SchoolBusInterior: RealArticulated {
    public static let id = "school-bus-interior"
    public static let summary = "School bus interior at 1:1: ten rows of green vinyl bench seats, chrome rails, yellow panels, window frames, ceiling tubes, folding door and stop arm."
    public static let tags = ["prop", "vehicle", "interior", "vinyl", "metal", "articulated"]
    public static let budget = 24_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 160, elevation: 12, distance: 4.5, studio: true)

    public static let halfLength: Float = 6.5
    public static let rowPitch: Float = 1.2
    /// Standing eye point in the aisle at row 5 (asset space).
    public static let aisleEye = V3(0, 1.5, 0)

    /// Seat upholstery tint on vinyl.seat-grey.
    public var seat: MaterialKey = "vinyl.seat-grey:2B6B45"
    public init() {}

    public func rig(seed: UInt64) -> Rig {
        var rig = Rig(name: Self.id, lods: 2, switchDistances: [6])
        let chrome: MaterialKey = "metal.chrome"
        let yellow: MaterialKey = "metal.painted:F5B30D"
        let black: MaterialKey = "rubber.floor-mat"
        let hl = Self.halfLength
        for l in 0..<2 {
            var m = Model(name: Self.id)
            let s = l == 0 ? 2 : 1
            // Floor with rubber aisle runner and ribbed strips.
            m.add(VK.span(V3(-1.15, -0.05, -hl), V3(1.15, 0, hl), "metal.painted:3C3A37", r: 0.01))
            m.add(VK.span(V3(-0.25, 0, -hl), V3(0.25, 0.012, hl), black, r: 0.004))
            if l == 0 { for k in 0..<52 { m.add(HK.box(V3(0.5, 0.004, 0.012), V3(0, 0.014, -hl + 0.12 + Float(k) * 0.25), "plastic.black", r: 0.001, seg: 1)) } }
            // Ceiling and side body panels.
            m.add(VK.span(V3(-1.15, 2.08, -hl), V3(1.15, 2.13, hl), "metal.painted:E6E3D8", r: 0.01))
            for sx: Float in [-1, 1] {
                m.add(VK.span(V3(sx * 1.12, 0, -hl), V3(sx * 1.18, 0.92, hl), yellow, r: 0.012))
                m.add(VK.span(V3(sx * 1.12, 1.82, -hl), V3(sx * 1.18, 2.1, hl), yellow, r: 0.012))
                m.add(VK.span(V3(sx * 1.1, 0.92, -hl), V3(sx * 1.16, 0.98, hl), chrome, r: 0.01))
                m.add(VK.span(V3(sx * 1.1, 1.78, -hl), V3(sx * 1.16, 1.84, hl), chrome, r: 0.01))
                // Window glass (tinted) between the rails.
                m.add(VK.span(V3(sx * 1.14, 0.98, -hl), V3(sx * 1.145, 1.78, hl), "glass.tinted", r: 0.001))
                // Overhead rail.
                m.add(HK.pipe([V3(sx * 0.42, 1.98, -hl + 0.2), V3(sx * 0.42, 1.98, hl - 0.2)], r: 0.018, sides: l == 0 ? 12 : 6, mat: chrome))
                for k in 0..<10 {
                    let z = -hl + 0.8 + Float(k) * Self.rowPitch
                    // Window pillar.
                    m.add(HK.box(V3(0.05, 0.82, 0.07), V3(sx * 1.12, 1.38, z + 0.6), yellow, r: 0.01, seg: 1))
                    // Bench: cushion, back, leg posts, aisle grab rail.
                    m.add(Prim.superellipsoid(V3(0.92, 0.14, 0.44), exponent: 4, subdivisions: l == 0 ? 6 : 3, material: seat), Xform(translation: V3(sx * 0.76, 0.46, z)))
                    m.add(Prim.superellipsoid(V3(0.92, 0.66, 0.11), exponent: 4, subdivisions: l == 0 ? 6 : 3, material: seat),
                          Xform(translation: V3(sx * 0.76, 0.84, z - 0.23), rotation: simd_quatf(angle: -0.1, axis: V3(1, 0, 0))))
                    m.add(HK.box(V3(0.8, 0.03, 0.4), V3(sx * 0.76, 0.37, z), "metal.painted:2A2B2D", r: 0.01, seg: 1))
                    m.add(HK.cyl(r: 0.016, len: 0.4, at: V3(sx * 0.31, 0.2, z), axis: .up, mat: chrome, seg: l == 0 ? 10 : 6, bevel: 0.003))
                    m.add(HK.cyl(r: 0.016, len: 0.4, at: V3(sx * 1.08, 0.2, z), axis: .up, mat: chrome, seg: l == 0 ? 10 : 6, bevel: 0.003))
                    m.add(HK.pipe([V3(sx * 0.33, 1.1, z - 0.24), V3(sx * 0.33, 1.2, z - 0.24), V3(sx * 0.33, 1.2, z + 0.1)], r: 0.011, sides: l == 0 ? 8 : 5, mat: chrome))
                }
            }
            // Fluorescent tube fixtures.
            for k in 0..<4 {
                let z = -4.5 + Float(k) * 3
                m.add(HK.box(V3(0.2, 0.05, 1.2), V3(0, 2.07, z), "plastic.gloss:DDDDD6", r: 0.01, seg: s))
                m.add(HK.box(V3(0.12, 0.02, 1.1), V3(0, 2.04, z), "plastic.gloss:F4FFF6", r: 0.008, seg: s))
            }
            // Front bulkhead: windshield frame, driver seat, big wheel, dash edge.
            m.add(VK.span(V3(-1.15, 0.9, hl - 0.06), V3(1.15, 1.0, hl), yellow, r: 0.01))
            m.add(VK.span(V3(-1.15, 1.9, hl - 0.06), V3(1.15, 2.1, hl), yellow, r: 0.01))
            m.add(VK.span(V3(-1.0, 1.0, hl - 0.02), V3(0.2, 1.9, hl), "glass.tinted", r: 0.001))
            m.add(Prim.superellipsoid(V3(0.5, 0.14, 0.5), exponent: 4, subdivisions: l == 0 ? 6 : 3, material: "vinyl.seat-grey:2A2B2E"), Xform(translation: V3(-0.65, 0.58, hl - 1.0)))
            m.add(Prim.superellipsoid(V3(0.5, 0.7, 0.12), exponent: 4, subdivisions: l == 0 ? 6 : 3, material: "vinyl.seat-grey:2A2B2E"), Xform(translation: V3(-0.65, 1.0, hl - 1.3)))
            m.add(Prim.torus(major: 0.2, minor: 0.016, segments: l == 0 ? 32 : 14, sides: 8, material: black),
                  Xform(translation: V3(-0.65, 1.05, hl - 0.35), rotation: simd_quatf(angle: .pi / 2 - 0.5, axis: V3(1, 0, 0))))
            // Entry stairwell rail and rear emergency door.
            m.add(HK.pipe([V3(0.85, 0.2, hl - 0.4), V3(0.85, 1.1, hl - 0.4), V3(0.85, 1.1, hl - 1.2)], r: 0.02, sides: l == 0 ? 12 : 6, mat: chrome))
            m.add(VK.span(V3(-0.4, 0.1, -hl), V3(0.4, 1.9, -hl + 0.05), yellow, r: 0.01))
            m.add(HK.rect("glass.tinted", center: V3(0, 1.5, -hl + 0.055), right: V3(1, 0, 0), up: .up, w: 0.6, h: 0.5))
            m.add(HK.box(V3(0.5, 0.1, 0.01), V3(0, 1.0, -hl + 0.06), "label.hazard", r: 0.002, seg: 1))
            rig.base[l] = m
        }

        // MARK: stop arm (octagon sign on a hinge below the driver window)
        let pivot = V3(-1.12, 1.05, hl - 1.5)
        rig.part("stopArm", pivot: pivot, joint: .hinge(axis: V3(0, 1, 0), 0...90, duration: 0.5))
        for l in 0..<2 {
            rig.add(HK.box(V3(0.02, 0.1, 0.12), pivot + V3(0, 0, 0.06), chrome, r: 0.004, seg: 1), to: "stopArm", lods: l...l)
            rig.add(Prim.lathe([V2(0, 0), V2(0.23, 0), V2(0.24, 0.012), V2(0, 0.012)], segments: 8, material: "metal.painted:C41E1E")
                .transformed(Xform(translation: pivot + V3(0.02, 0, 0.26), rotation: simd_quatf(angle: .pi / 2, axis: V3(0, 0, 1)))), to: "stopArm", lods: l...l)
            rig.add(HK.rect("label.inspection", center: pivot + V3(0.03, 0, 0.26), right: V3(0, 0, 1), up: .up, w: 0.3, h: 0.1), to: "stopArm", lods: l...l)
        }
        // MARK: folding entry door
        let dp = V3(0.55, 0, hl - 0.05)
        rig.part("door", pivot: dp, joint: .hinge(axis: V3(0, 1, 0), 0...95, duration: 1.2))
        rig.add(VK.span(dp + V3(0, 0.1, -0.02), dp + V3(0.5, 1.9, 0.02), yellow, r: 0.008), to: "door")
        rig.add(HK.rect("glass.tinted", center: dp + V3(0.25, 1.3, 0.025), right: V3(1, 0, 0), up: .up, w: 0.4, h: 0.9), to: "door")
        // MARK: tube driver (empty part read by the lens)
        rig.part("lights", pivot: V3(0, 2.05, 0), joint: .hinge(axis: V3(0, 1, 0), 0...1, duration: 0.1))
        groundAO(&rig, height: 0.1)
        rig.states = [
            RigState("cruise", [:]),
            RigState("stopped", ["stopArm": 90, "door": 95]),
        ]
        return rig
    }
}
