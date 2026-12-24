import simd

/// Fixed points on the ATM in its local frame (meters, front faces +Z, base at y = 0).
public enum ATMLayout {
    public static let width: Float = 0.62
    public static let depth: Float = 0.72
    /// Dispenser mouth center and size.
    public static let slot = SIMD3<Float>(0, 0.88, depth / 2 + 0.034)
    public static let slotSize = SIMD2<Float>(0.2, 0.034)
    /// Screen center and visible size.
    public static let screen = SIMD3<Float>(0, 1.19, depth / 2 + 0.031)
    public static let screenSize = SIMD2<Float>(0.31, 0.23)
}

/// Freestanding lobby ATM: steel fascia, hooded display, sloped keypad ledge, card reader,
/// receipt printer, cash dispenser mouth, lit topper and a lower safe door.
public struct ATMMachine: RealAsset {
    public static let id = "atm-machine"
    public static let summary = "Freestanding lobby ATM with steel fascia, hooded display, keypad, card reader and cash dispenser."
    public static let tags = ["prop", "city", "metal"]
    public static let budget = 15000
    public static let author = "realityhd"

    /// Cabinet paint.
    public var cabinet: MaterialKey = "metal.painted:2B2F36"
    /// Fascia and trim.
    public var fascia: MaterialKey = "metal.steel"
    /// Topper sign color.
    public var brand: MaterialKey = "plastic.gloss:0B4EA2"
    public init() {}

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        var m = Model(name: Self.id)
        let w = ATMLayout.width, d = ATMLayout.depth, fz = d / 2
        let t = { (x: Float, y: Float, z: Float) in Xform(translation: V3(x, y, z)) }
        // Plinth and cabinet.
        m.add(Prim.roundedBox(V3(w + 0.02, 0.08, d + 0.02), radius: 0.008, bevelSegments: 2, material: "metal.painted:15171A"), t(0, 0.04, 0))
        m.add(Prim.roundedBox(V3(w, 1.26, d), radius: 0.012, bevelSegments: 2, material: cabinet), t(0, 0.71, 0))
        // Lower safe door with seam, hinge side and lock dial.
        m.add(Prim.roundedBox(V3(w - 0.05, 0.6, 0.012), radius: 0.006, bevelSegments: 2, material: cabinet), t(0, 0.42, fz + 0.004))
        m.add(cuboid(V3(w - 0.04, 0.004, 0.006), material: "metal.steel:101010"), t(0, 0.725, fz + 0.001))
        m.add(Prim.cylinder(radius: 0.028, height: 0.014, bevel: 0.003, segments: 24, material: fascia),
              Xform(translation: V3(0.2, 0.45, fz + 0.008), rotation: simd_quatf(degrees: 90, axis: V3(1, 0, 0))))
        m.add(Prim.roundedBox(V3(0.03, 0.12, 0.02), radius: 0.006, bevelSegments: 1, material: fascia), t(0.2, 0.33, fz + 0.016))
        // Steel fascia.
        m.add(Prim.roundedBox(V3(w - 0.016, 0.6, 0.03), radius: 0.01, bevelSegments: 2, material: fascia), t(0, 1.04, fz + 0.01))
        // Dispenser: bezel, dark throat, LED guide bar.
        let s = ATMLayout.slot
        m.add(Prim.roundedBox(V3(0.27, 0.075, 0.03), radius: 0.012, bevelSegments: 2, material: "plastic.black"), t(0, s.y, fz + 0.02))
        m.add(Prim.roundedBox(V3(ATMLayout.slotSize.x, ATMLayout.slotSize.y, 0.02), radius: 0.006, bevelSegments: 1, material: "metal.steel:050505"), t(0, s.y, fz + 0.03))
        m.add(cuboid(V3(0.22, 0.005, 0.004), material: "emissive.led-green"), t(0, s.y + 0.03, fz + 0.035))
        // Sloped keypad ledge with 4x4 EPP, card reader and receipt slot.
        let ledge = Xform(translation: V3(0, 1.0, fz + 0.075), rotation: simd_quatf(degrees: 18, axis: V3(1, 0, 0)))
        m.add(Prim.roundedBox(V3(w - 0.04, 0.03, 0.16), radius: 0.01, bevelSegments: 2, material: fascia), ledge)
        m.add(Prim.roundedBox(V3(0.15, 0.012, 0.11), radius: 0.005, bevelSegments: 1, material: "plastic.black"), under(ledge, t(0, 0.018, 0)))
        let keyColor: [MaterialKey] = ["plastic.resin-red", "plastic.yellow", "plastic.gloss:1F8A3A"]
        for r in 0..<4 { for c in 0..<4 {
            let mat: MaterialKey = c == 3 && r < 3 ? keyColor[r] : "metal.steel"
            m.add(Prim.roundedBox(V3(0.026, 0.008, 0.02), radius: 0.003, bevelSegments: 1, material: mat),
                  under(ledge, t(-0.051 + Float(c) * 0.034, 0.027, -0.039 + Float(r) * 0.026)))
        } }
        m.add(Prim.roundedBox(V3(0.08, 0.05, 0.05), radius: 0.01, bevelSegments: 2, material: "plastic.gloss:2DBF5A"), t(0.21, 0.97, fz + 0.045))
        m.add(cuboid(V3(0.06, 0.004, 0.01), material: "metal.steel:050505"), t(0.21, 0.97, fz + 0.07))
        m.add(Prim.roundedBox(V3(0.09, 0.03, 0.03), radius: 0.006, bevelSegments: 1, material: "plastic.black"), t(-0.21, 0.97, fz + 0.035))
        m.add(cuboid(V3(0.07, 0.003, 0.006), material: "metal.steel:050505"), t(-0.21, 0.97, fz + 0.05))
        // Screen bezel and privacy hood.
        let sc = ATMLayout.screen
        m.add(Prim.roundedBox(V3(0.37, 0.29, 0.02), radius: 0.008, bevelSegments: 1, material: "plastic.black"), t(0, sc.y, fz + 0.02))
        m.add(Prim.roundedBox(V3(0.33, 0.25, 0.004), radius: 0.003, bevelSegments: 1, material: "screen.off"), t(0, sc.y, fz + 0.029))
        m.add(Prim.roundedBox(V3(0.44, 0.02, 0.1), radius: 0.006, bevelSegments: 1, material: fascia), t(0, sc.y + 0.155, fz + 0.06))
        for x in [-0.21, 0.21] as [Float] {
            m.add(Prim.roundedBox(V3(0.02, 0.31, 0.1), radius: 0.006, bevelSegments: 1, material: fascia), t(x, sc.y, fz + 0.06))
        }
        // Lit topper.
        m.add(Prim.roundedBox(V3(w, 0.24, 0.16), radius: 0.012, bevelSegments: 2, material: cabinet), t(0, 1.46, fz - 0.08))
        m.add(Prim.roundedBox(V3(w - 0.04, 0.19, 0.006), radius: 0.008, bevelSegments: 1, material: brand), t(0, 1.46, fz + 0.002))
        m.add(strokeText("ATM", height: 0.11, stroke: 0.018, depth: 0.003, material: "emissive.lamp-white"), t(0, 1.46, fz + 0.006))
        // Story detail: an out-of-order sticker peeled at an angle.
        m.add(cuboid(V3(0.11, 0.05, 0.0008), material: "sign.white"),
              Xform(translation: V3(-0.17, 0.62, fz + 0.011), rotation: simd_quatf(angle: rng.float(0.1...0.2), axis: V3(0, 0, 1))))
        groundAO(&m, height: 0.25, floor: 0.6)
        return LODModel(m)
    }
}

/// Child transform composed under a parent (unit scale parent).
private func under(_ p: Xform, _ c: Xform) -> Xform {
    Xform(translation: p.translation + p.rotation.act(c.translation), rotation: p.rotation * c.rotation, scale: c.scale)
}
