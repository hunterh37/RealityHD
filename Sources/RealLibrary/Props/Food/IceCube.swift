import simd
import Foundation

/// Single ice cube, 2.5 cm, lying on one face (kitchen freezer tray size). Clear outer body: a soft superellipsoid cube
/// with melted-round edges and corners, slightly uneven faces and one flattened melt facet on the bottom. Inside, a
/// cloudy frozen core and a few trapped air bubbles that read through the clear shell as refraction. Glossy wet look.
public struct IceCube: RealAsset {
    public static let id = "ice-cube"
    public static let summary = "Ice cube, 2.5 cm: clear rounded body with melted edges, cloudy core and trapped air bubbles, wet and glossy."
    public static let tags = ["prop", "food", "kitchen", "handheld", "glass"]
    public static let budget = 12_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 32, elevation: 26, distance: 1.3, studio: true)

    /// Edge length (m).
    public var size: Float = 0.025
    public var clear: MaterialKey = "ice.clear"
    public var cloud: MaterialKey = "ice.cloud"
    public init() {}

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        let sd = UInt32(truncatingIfNeeded: seed)
        let sub = [26, 12, 6]
        var levels: [Model] = []
        let tilt = simd_quatf(angle: rng.float(-0.12...0.12), axis: V3(0, 0, 1)) * simd_quatf(angle: rng.float(0...1.5), axis: V3(0, 1, 0))
        let bubbles: [(V3, Float)] = (0..<6).map { _ in
            (V3(rng.float(-0.006...0.006), rng.float(-0.006...0.006), rng.float(-0.006...0.006)), rng.float(0.0004...0.0011))
        }
        for l in 0..<3 {
            var m = Model(name: Self.id)
            var body = Prim.superellipsoid(V3(repeating: size), exponent: 5.2, subdivisions: sub[l], material: clear)
            let s = size
            body.deform { p in
                let n = p / (s / 2)
                // Melted: slightly dished faces, uneven edges.
                let wob = RecipeMesh.noise(p, 90, seed: sd) * 0.0007 + RecipeMesh.noise(p, 220, seed: sd &+ 1) * 0.00025
                var q = p * (1 + (wob / (s / 2)))
                let face = max(abs(n.x), max(abs(n.y), abs(n.z)))
                if face > 0.9 {
                    let ax = abs(n.x) > 0.9 ? 0 : (abs(n.y) > 0.9 ? 1 : 2)
                    let u = ax == 0 ? n.y * n.y + n.z * n.z : (ax == 1 ? n.x * n.x + n.z * n.z : n.x * n.x + n.y * n.y)
                    let dish = 0.0006 * (1 - min(1, u))
                    if ax == 0 { q.x -= dish * (n.x > 0 ? 1 : -1) } else if ax == 1 { q.y -= dish * (n.y > 0 ? 1 : -1) } else { q.z -= dish * (n.z > 0 ? 1 : -1) }
                }
                return q
            }
            m.add(body)
            var core = Prim.superellipsoid(V3(repeating: size * 0.42), exponent: 2.6, subdivisions: max(6, sub[l] / 2), material: cloud)
            core.displace { p, n in RecipeMesh.noise(p, 160, seed: sd &+ 5) * 0.0006 }
            m.add(core, Xform(translation: V3(0.0012, -0.0008, 0.0006)))
            if l < 2 {
                for (pos, r) in bubbles {
                    m.add(Prim.superellipsoid(V3(repeating: r * 2), exponent: 2, subdivisions: l == 0 ? 6 : 3, material: cloud), Xform(translation: pos))
                }
            }
            m = m.transformed(Xform(rotation: tilt))
            let b = m.bounds
            m = m.transformed(Xform(translation: V3(-(b.min.x + b.max.x) / 2, -b.min.y + 0.0, -(b.min.z + b.max.z) / 2)))
            levels.append(m)
        }
        return LODModel(levels: levels, switchDistances: [0.5, 1.5])
    }
}
