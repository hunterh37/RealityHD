import simd
import Foundation

/// Shared shape helpers for the Friendzzy mascot assets (glossy vinyl toy look).
enum MascotKit {
    static func gloss(_ hex: UInt32) -> MaterialKey { MaterialKey(stringLiteral: "plastic.gloss:" + String(hex, radix: 16, uppercase: true)) }

    static func rot(_ deg: Float, _ axis: V3) -> simd_quatf { simd_quatf(degrees: deg, axis: axis) }

    /// Ellipsoid of full `size` centered at `at`, optional rotation.
    static func blob(_ m: inout Model, _ size: V3, at: V3, _ hex: UInt32, exp: Float = 2, sub: Int = 12, rotation: simd_quatf = .identity) {
        m.add(Prim.superellipsoid(size, exponent: exp, subdivisions: sub, material: gloss(hex)),
              Xform(translation: at, rotation: rotation))
    }

    /// Capsule along +Y from y = 0 to y = length with radius r, rounded ends.
    static func capsuleProfile(radius r: Float, length: Float, steps: Int = 8) -> [V2] {
        var p: [V2] = []
        for k in 0...steps { let a = -Float.pi / 2 + Float.pi / 2 * Float(k) / Float(steps); p.append(V2(max(0, cos(a)) * r, r + sin(a) * r)) }
        for k in 0...steps { let a = Float.pi / 2 * Float(k) / Float(steps); p.append(V2(max(0, cos(a)) * r, length - r + sin(a) * r)) }
        return p
    }

    /// Capsule between two points.
    static func limb(_ m: inout Model, from a: V3, to b: V3, radius: Float, _ hex: UInt32, segments: Int = 24) {
        let d = b - a, len = simd_length(d)
        let q = simd_quatf(from: V3(0, 1, 0), to: simd_normalize(d))
        m.add(Prim.lathe(capsuleProfile(radius: radius, length: len), segments: segments, material: gloss(hex)),
              Xform(translation: a, rotation: q))
    }

    /// Cone section of radius r0 at y0 down to r1 at y1 (hat stripes).
    static func cone(_ m: inout Model, r0: Float, r1: Float, y0: Float, y1: Float, at: V3, rotation: simd_quatf, _ hex: UInt32) {
        m.add(Prim.lathe([V2(r0, y0), V2(r1, y1)], segments: 28, material: gloss(hex)), Xform(translation: at, rotation: rotation))
    }
}
