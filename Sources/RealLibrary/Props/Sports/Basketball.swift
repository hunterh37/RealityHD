import simd
import Foundation

/// Regulation basketball, 24 cm across (size 7). Pivot at the ball center. Pebbled orange leather sphere
/// (cube-sphere mesh, 24 cells per face at LOD0) with black rubber channel seams: equator, one pole-to-pole
/// great circle and two curved side channels parallel to it, each half sunk into the cover.
public struct Basketball: RealAsset {
    public static let id = "basketball"
    public static let summary = "Basketball, 24 cm: pebbled orange leather cover on a smooth cube-sphere, black channel seams (equator, meridian, two side arcs)."
    public static let tags = ["prop", "sports", "handheld", "leather"]
    public static let budget = 14_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 30, elevation: 38, distance: 0.6, studio: true)

    /// Ball radius (m). Size 7 is 75 cm around.
    public var radius: Float = 0.12
    /// Cover material key (tinted orange).
    public var cover: MaterialKey = "leather.tan:D2611C"
    /// Seam material key.
    public var seam: MaterialKey = "plastic.black"
    /// Distance of the side channels from the center meridian plane (m).
    public var sideOffset: Float = 0.066
    public init() {}

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        let spin = simd_quatf(angle: rng.float(0...(2 * .pi)), axis: V3(0, 1, 0))
        let R = radius
        let toZ = simd_quatf(angle: .pi / 2, axis: V3(1, 0, 0))   // torus normal +Y to +Z
        var levels: [Model] = []
        for l in 0..<2 {
            var m = Model(name: Self.id)
            let sub = [24, 12][l], seg = [96, 48][l], sides = [8, 6][l]
            m.add(Prim.cubeSphere(subdivisions: sub, material: cover) { $0 * R }, Xform(rotation: spin))
            let minor: Float = 0.0023, rc = R - 0.0008
            // Equator and center meridian (great circles).
            m.add(Prim.torus(major: rc, minor: minor, segments: seg, sides: sides, material: seam), Xform(rotation: spin))
            m.add(Prim.torus(major: rc, minor: minor, segments: seg, sides: sides, material: seam), Xform(rotation: spin * toZ))
            // Side channels: small circles in planes z = +-d, radius so they lie on the sphere.
            for s: Float in [-1, 1] {
                let d = sideOffset * s
                let r = (rc * rc - d * d).squareRoot()
                m.add(Prim.torus(major: r, minor: minor, segments: seg, sides: sides, material: seam),
                      Xform(translation: spin.act(V3(0, 0, d)), rotation: spin * toZ))
            }
            levels.append(m)
        }
        return LODModel(levels: levels, switchDistances: [2])
    }
}
