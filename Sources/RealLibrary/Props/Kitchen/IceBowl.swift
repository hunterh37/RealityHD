import simd
import Foundation

/// Clear glass ice bowl, 28 cm wide: thick rolled rim, heavy base, clear water to 80 percent of the wall height and 12 rounded
/// frosted ice cubes, some bobbing above the surface. Open top +Y, base on y = 0, centered on X/Z.
public struct IceBowl: RealAsset {
    public static let id = "ice-bowl"
    public static let summary = "Ice bowl, 28 cm: thick-rimmed clear glass bowl, water to 80 percent, a dozen bevelled frosted ice cubes bobbing."
    public static let tags = ["prop", "kitchen", "drink"]
    public static let budget = 30_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 25, elevation: 32, distance: 0.9, studio: true)

    public var glass: MaterialKey = "glass.clear"
    public var water: MaterialKey = "glass.water-clear"
    public var iceCube: MaterialKey = "glass.ice"
    public var iceFrost: MaterialKey = "ice.cloud"
    /// Outer diameter (m) and height (m).
    public var width: Float = 0.28
    public var height: Float = 0.13
    public var cubes = 12
    public init() {}

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        let R = width / 2, H = height, wall: Float = 0.0075, base: Float = 0.016
        let fill = H * 0.8
        // Wall radius at height y (outer), a rounded bowl profile.
        func outer(_ t: Float) -> Float { 0.055 + (R - 0.055) * pow(sin(min(1, t * 1.05) * .pi / 2), 0.6) }
        var levels: [Model] = []
        for l in 0..<3 {
            var m = Model(name: Self.id)
            let n = [40, 24, 14][l], seg = [96, 56, 32][l]
            // Glass body: outer wall up, rolled rim, inner wall down to the inside floor.
            var pts: [V2] = [V2(0, 0), V2(0.050, 0), V2(0.054, 0.002)]
            for i in 1...n { let t = Float(i) / Float(n); pts.append(V2(outer(t), t * H)) }
            let rim: [V2] = [V2(R + 0.0012, H + 0.002), V2(R - 0.002, H + 0.0045), V2(R - wall + 0.0015, H + 0.0035), V2(R - wall, H)]
            pts += rim
            for i in stride(from: n, through: 0, by: -1) {
                let t = Float(i) / Float(n)
                pts.append(V2(max(0.004, outer(t) - wall * (1 - 0.35 * t)), base + t * (H - base)))
            }
            pts.append(V2(0, base))
            m.add(Prim.lathe(pts, segments: seg, seamTile: 0.1, material: glass))
            // Water body with a slight meniscus climb at the wall.
            let wy = base + (fill - base)
            var wp: [V2] = [V2(0, base + 0.0004)]
            for i in 0...8 {
                let t = Float(i) / 8
                let y = base + t * (wy - base)
                wp.append(V2(max(0.004, outer(y / H) - wall * (1 - 0.35 * y / H) - 0.0006), y))
            }
            let rW = wp.last!.x
            wp.append(V2(rW - 0.0015, wy + 0.0012))
            wp.append(V2(rW - 0.006, wy))
            wp.append(V2(0, wy))
            m.add(Prim.lathe(wp, segments: seg, seamTile: 0.1, material: water))
            // Ice cubes: rounded, tilted, a few poking above the surface.
            var r2 = SeededRNG(seed: seed &+ 91)
            for i in 0..<cubes {
                let ang = Float(i) * 2.399 + r2.float(-0.3...0.3)
                let rad = (0.015 + 0.088 * sqrt(Float(i) / Float(cubes))) * (0.9 + 0.2 * r2.float())
                let sz = 0.034 + 0.010 * r2.float()
                let up = i % 3 != 0 ? Float(0.0) : r2.float(0.004...0.012)
                let y = wy - sz * 0.5 + 0.014 + up - r2.float(0.0...0.012)
                let cube = Prim.roundedBox(V3(sz, sz * 0.94, sz * 0.98), radius: 0.0065, bevelSegments: [5, 3, 2][l], material: i % 4 == 3 ? iceFrost : iceCube)
                let q = simd_quatf(degrees: r2.float(0...90), axis: .up) * simd_quatf(degrees: r2.float(-14...14), axis: V3(1, 0, 0)) * simd_quatf(degrees: r2.float(-14...14), axis: V3(0, 0, 1))
                m.add(cube, Xform(translation: V3(cos(ang) * rad, max(base + sz * 0.5, y), sin(ang) * rad), rotation: q))
            }
            _ = rng.float()
            groundAO(&m, height: 0.012, floor: 0.85)
            let b = m.bounds
            m = m.transformed(Xform(translation: V3(-(b.min.x + b.max.x) / 2, -b.min.y, -(b.min.z + b.max.z) / 2)))
            levels.append(m)
        }
        return LODModel(levels: levels, switchDistances: [0.9, 2.8])
    }
}
