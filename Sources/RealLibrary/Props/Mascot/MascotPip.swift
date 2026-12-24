import simd
import Foundation

/// Pip, Friendzzy party pet mascot, 0.5 m wide and 0.62 m tall: glossy cherry vinyl bean with cream belly,
/// big eyes, blush cheeks, a striped party hat with pompom, nub arms, stub feet and a curled tail.
/// Faces +Z, base at y = 0.
public struct MascotPip: RealAsset {
    public static let id = "mascot-pip"
    public static let summary = "Pip, chunky party pet: glossy cherry bean body, big eyes, striped party hat, nub arms and feet."
    public static let tags = ["prop", "plastic", "handheld"]
    public static let budget = 36_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 20, elevation: 10, distance: 1.0, studio: true)

    /// Body, belly, hat, stripe, cheek and ink colors.
    public var body: UInt32 = 0xFF3B5C
    public var belly: UInt32 = 0xFFF1DC
    public var hat: UInt32 = 0xFFC61A
    public var stripe: UInt32 = 0x14C8F0
    public var cheek: UInt32 = 0xFF59C0
    public var ink: UInt32 = 0x1B1245
    public init() {}

    public func build(seed: UInt64) -> LODModel {
        var m = Model(name: Self.id)
        typealias K = MascotKit
        let white: UInt32 = 0xFFFFFF
        // Body bean and belly.
        K.blob(&m, V3(0.48, 0.50, 0.44), at: V3(0, 0.30, 0), body, exp: 2.3, sub: 18)
        K.blob(&m, V3(0.30, 0.34, 0.12), at: V3(0, 0.25, 0.185), belly, sub: 14)
        // Feet.
        for s: Float in [-1, 1] {
            K.blob(&m, V3(0.17, 0.09, 0.24), at: V3(0.11 * s, 0.045, 0.06), 0xFFC61A, exp: 2.4, rotation: K.rot(-8 * s, V3(0, 1, 0)))
            // Arms.
            K.limb(&m, from: V3(0.22 * s, 0.34, 0.02), to: V3(0.34 * s, 0.22, 0.08), radius: 0.045, body)
            K.blob(&m, V3(0.075, 0.075, 0.075), at: V3(0.345 * s, 0.215, 0.085), belly)
            // Eyes: white, pupil, glints.
            K.blob(&m, V3(0.115, 0.15, 0.06), at: V3(0.085 * s, 0.43, 0.205), white, sub: 14, rotation: K.rot(-6 * s, V3(0, 1, 0)))
            K.blob(&m, V3(0.07, 0.10, 0.04), at: V3(0.09 * s, 0.425, 0.232), ink, sub: 12)
            K.blob(&m, V3(0.025, 0.03, 0.02), at: V3(0.075 * s, 0.455, 0.250), white, sub: 8)
            K.blob(&m, V3(0.012, 0.014, 0.012), at: V3(0.103 * s, 0.395, 0.250), white, sub: 6)
            // Cheeks.
            K.blob(&m, V3(0.075, 0.05, 0.03), at: V3(0.165 * s, 0.335, 0.185), cheek, sub: 10, rotation: K.rot(-15 * s, V3(0, 1, 0)))
        }
        // Smile: half torus facing +Z.
        m.add(Prim.torus(major: 0.045, minor: 0.011, segments: 20, sides: 8, arc: .pi, material: K.gloss(ink)),
              Xform(translation: V3(0, 0.355, 0.2), rotation: K.rot(90, V3(1, 0, 0)) * K.rot(180, V3(0, 1, 0))))
        // Tail.
        K.blob(&m, V3(0.10, 0.10, 0.12), at: V3(0, 0.16, -0.235), belly)
        K.blob(&m, V3(0.07, 0.07, 0.07), at: V3(0, 0.21, -0.29), belly)
        // Party hat: tilted cone, stripe bands, brim, pompom.
        let tilt = K.rot(-12, V3(0, 0, 1))
        let base = V3(0.03, 0.525, 0), h: Float = 0.27, r: Float = 0.12
        let bands: [(Float, Float, UInt32)] = [(0, 0.07, hat), (0.07, 0.115, stripe), (0.115, 0.17, hat), (0.17, 0.215, stripe), (0.215, h, hat)]
        for b in bands { K.cone(&m, r0: r * (1 - b.0 / h), r1: r * (1 - b.1 / h) + 0.0005, y0: b.0, y1: b.1, at: base, rotation: tilt, b.2) }
        let tip = base + tilt.act(V3(0, h, 0))
        K.blob(&m, V3(0.075, 0.075, 0.075), at: tip, belly)
        m.add(Prim.torus(major: r, minor: 0.012, segments: 28, sides: 8, material: K.gloss(stripe)), Xform(translation: base, rotation: tilt))
        groundAO(&m)
        return LODModel(m)
    }
}
