import simd
import Foundation

/// Boxy, Friendzzy humanoid mascot, 0.5 m wide and 0.9 m tall: grape gift-box head with sun ribbon and bow,
/// dark visor face with aqua eyes, cherry torso with a sun belt, white gloves and chunky sneakers.
/// Faces +Z, base at y = 0.
public struct MascotBoxy: RealAsset {
    public static let id = "mascot-boxy"
    public static let summary = "Boxy, humanoid prop-head mascot: gift-box head with ribbon bow, visor face, glossy limbs."
    public static let tags = ["prop", "plastic", "handheld"]
    public static let budget = 40000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 25, elevation: 8, distance: 1.0, studio: true)

    /// Head, ribbon, torso, belt, glove, sneaker, visor and eye colors.
    public var head: UInt32 = 0x8C54FF
    public var ribbon: UInt32 = 0xFFC61A
    public var torso: UInt32 = 0xFF3B5C
    public var glove: UInt32 = 0xFFF8EC
    public var sneaker: UInt32 = 0x14C8F0
    public var visor: UInt32 = 0x1B1245
    public var eye: UInt32 = 0x4FD92E
    public init() {}

    public func build(seed: UInt64) -> LODModel {
        var m = Model(name: Self.id)
        typealias K = MascotKit
        let hy: Float = 0.64   // head center height
        // Head: rounded cube.
        m.add(Prim.roundedBox(V3(0.34, 0.32, 0.32), radius: 0.07, bevelSegments: 5, material: K.gloss(head)), Xform(translation: V3(0, hy, 0)))
        // Ribbon bands (front/back vertical, side horizontal).
        m.add(Prim.roundedBox(V3(0.06, 0.325, 0.325), radius: 0.012, bevelSegments: 2, material: K.gloss(ribbon)), Xform(translation: V3(0, hy, 0)))
        m.add(Prim.roundedBox(V3(0.345, 0.325, 0.06), radius: 0.012, bevelSegments: 2, material: K.gloss(ribbon)), Xform(translation: V3(0, hy, 0)))
        // Bow on top.
        for s: Float in [-1, 1] {
            K.blob(&m, V3(0.15, 0.07, 0.10), at: V3(0.085 * s, hy + 0.19, 0), ribbon, rotation: K.rot(25 * s, V3(0, 0, 1)))
        }
        K.blob(&m, V3(0.06, 0.06, 0.06), at: V3(0, hy + 0.175, 0), ribbon)
        // Visor plate and eyes on the +Z face.
        m.add(Prim.roundedBox(V3(0.27, 0.12, 0.03), radius: 0.03, bevelSegments: 4, material: K.gloss(visor)), Xform(translation: V3(0, hy - 0.01, 0.165)))
        for s: Float in [-1, 1] {
            K.blob(&m, V3(0.06, 0.07, 0.025), at: V3(0.065 * s, hy - 0.005, 0.184), eye, sub: 12)
            K.blob(&m, V3(0.018, 0.02, 0.01), at: V3(0.052 * s, hy + 0.012, 0.195), 0xFFFFFF, sub: 6)
        }
        // Neck, torso, belt.
        K.limb(&m, from: V3(0, 0.44, 0), to: V3(0, 0.48, 0), radius: 0.05, visor)
        m.add(Prim.superellipsoid(V3(0.30, 0.34, 0.22), exponent: 3, subdivisions: 16, material: K.gloss(torso)), Xform(translation: V3(0, 0.33, 0)))
        m.add(Prim.torus(major: 0.135, minor: 0.024, segments: 32, sides: 10, material: K.gloss(ribbon)),
              Xform(translation: V3(0, 0.235, 0), scale: V3(1.12, 1, 0.8)))
        K.blob(&m, V3(0.07, 0.06, 0.03), at: V3(0, 0.245, 0.17), 0xFFFFFF, exp: 4)
        // Arms and gloves.
        for s: Float in [-1, 1] {
            K.limb(&m, from: V3(0.17 * s, 0.43, 0), to: V3(0.29 * s, 0.24, 0.05), radius: 0.035, torso)
            K.blob(&m, V3(0.095, 0.095, 0.095), at: V3(0.30 * s, 0.215, 0.055), glove)
            // Legs and sneakers.
            K.limb(&m, from: V3(0.07 * s, 0.17, 0), to: V3(0.075 * s, 0.07, 0), radius: 0.04, visor)
            K.blob(&m, V3(0.12, 0.09, 0.22), at: V3(0.075 * s, 0.045, 0.04), sneaker, exp: 2.6)
            K.blob(&m, V3(0.122, 0.02, 0.222), at: V3(0.075 * s, 0.012, 0.04), 0xFFFFFF, exp: 3)
        }
        groundAO(&m)
        return LODModel(m)
    }
}
