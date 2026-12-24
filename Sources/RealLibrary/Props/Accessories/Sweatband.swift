import simd
import Foundation

/// Terry-cloth sweatband, 7 cm tall: a soft stretch cuff (18.5 cm across, slightly oval) with rolled overlocked
/// edges and two contrast stripes. Lies flat with its axis along +Y; centered on X/Z, y = 0 at the table.
public struct Sweatband: RealAsset {
    public static let id = "sweatband"
    public static let summary = "Terry-cloth sweatband, 7 cm tall: oval stretch cuff, overlocked edge rolls, two red stripes."
    public static let tags = ["prop", "fabric", "sports", "decor"]
    public static let budget = 15_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 30, elevation: 38, distance: 1.1, studio: true)

    /// Terry body, edge binding and stripe materials.
    public var terry: MaterialKey = "fabric.velvet:F4F2EC"
    public var binding: MaterialKey = "fabric.velvet:E9E6DE"
    public var stripe: MaterialKey = "fabric.velvet:D2232B"
    /// Cuff height, wall thickness and mean radius (m).
    public var height: Float = 0.07
    public var wall: Float = 0.0095
    public var radius: Float = 0.088
    public init() {}

    /// Slightly oval, softly wavy closed path at height `y`.
    private func path(_ n: Int, y: Float, phase: Float, wave: Float) -> [V3] {
        (0..<n).map { k in
            let a = Float(k) / Float(n) * 2 * .pi
            let r = radius * (1 + wave * sin(3 * a + phase) + wave * 0.6 * sin(5 * a + phase * 2))
            return V3(cos(a) * r * 1.07, y, -sin(a) * r * 0.94)
        }
    }

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        let phase = rng.float(0...6.28)
        let segs = [64, 32, 16], sides = [3, 2, 1]
        var levels: [Model] = []
        for l in 0..<3 {
            var m = Model(name: Self.id)
            let p = path(segs[l], y: height / 2, phase: phase, wave: 0.006)
            // Body: rounded-rect cuff section (x follows up = vertical, y = radial thickness).
            m.add(Prim.sweep(Shape2D.roundedRect(height, wall, radius: wall * 0.45, segments: sides[l] + 2), along: p, up: .up, closedPath: true, caps: false, material: terry))
            // Rolled edge bindings top and bottom.
            for s in [-1, 1] as [Float] {
                let q = path(segs[l], y: height / 2 + s * (height / 2 - 0.0012), phase: phase, wave: 0.006)
                m.add(Prim.sweep(Shape2D.circle(wall * 0.56, ry: wall * 0.56, segments: 8 + sides[l] * 6), along: q, up: .up, closedPath: true, caps: false, material: binding))
            }
            // Contrast stripes, slightly proud of the terry face.
            for yy in [height * 0.36, height * 0.64] as [Float] {
                let q = path(segs[l], y: yy, phase: phase, wave: 0.006)
                m.add(Prim.sweep(Shape2D.roundedRect(0.0075, wall * 1.1, radius: wall * 0.5, segments: sides[l] + 1), along: q, up: .up, closedPath: true, caps: false, material: stripe))
            }
            groundAO(&m, height: 0.012, floor: 0.75)
            let b = m.bounds
            m = m.transformed(Xform(translation: V3(-(b.min.x + b.max.x) / 2, -b.min.y, -(b.min.z + b.max.z) / 2)))
            levels.append(m)
        }
        return LODModel(levels: levels, switchDistances: [1.0, 3.0])
    }
}
