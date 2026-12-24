import simd
import Foundation

/// Peanut butter and jelly sandwich lying flat, 19 x 12 cm and 4.2 cm tall. Two sourdough slices (open crumb slab inside a blistered crust ring, as in
/// `BreadSlice`), a 6.2 mm layer of peanut butter on the bottom slice and a 5 mm layer of grape jelly
/// under the top slice. Both fillings squeeze 1 to 4 mm past the crust in places; the top slice sits
/// 3 degrees off and 3 mm to one side. Uncut, ready for the first bite.
public struct PbjSandwich: RealFood {
    public static let id = "pbj-sandwich"
    public static let summary = "Peanut butter and jelly sandwich, 19 x 12 x 4.2 cm: two sourdough slices, textured peanut butter and glossy grape jelly squeezing out the sides."
    public static let tags = ["prop", "food", "kitchen", "handheld"]
    public static let budget = 15_000
    public static let author = "realityhd"
    public static let kind = FoodKind.batter
    public static let preview = PreviewHint(azimuth: 28, elevation: 24, distance: 0.62, studio: true)

    /// Slice width (m).
    public var width: Float = 0.19
    /// Slice depth in plan (m).
    public var depth: Float = 0.12
    /// Thickness of each slice (m).
    public var sliceThickness: Float = 0.015
    /// Crust thickness (m).
    public var crust: Float = 0.0035
    /// Filling layer thicknesses (m).
    public var butterLayer: Float = 0.0062
    public var jellyLayer: Float = 0.0050
    /// Material keys.
    public var crumb: MaterialKey = "food.bread-crumb"
    public var crustKey: MaterialKey = "food.bread-crust"
    public var butter: MaterialKey = "food.peanut-butter"
    public var jelly: MaterialKey = "food.grape-jelly"
    public init() {}

    public var coreCenter: V3 { V3(0, sliceThickness, 0) }

    public func capMaterial(for key: MaterialKey) -> MaterialKey? {
        if key == crumb || key == crustKey { return crumb }
        if key == butter || key == jelly { return key }
        return nil
    }

    func outlineRadius(_ rng: inout SeededRNG) -> (Float) -> Float {
        let a0 = width / 2, bTop = depth * 0.56, bBot = depth * 0.44
        let earA = rng.float(1.9...2.4), ph = rng.float(0...6.28)
        return { a in
            let s = sin(a)
            let b = s > 0 ? bTop : bBot
            let e: Float = s > 0 ? 2.3 : 2.3 + 2.2 * min(1, -s * 1.6)
            let r = 1 / pow(pow(abs(cos(a)) / a0, e) + pow(abs(s) / b, e), 1 / e)
            let ear = 1 + 0.06 * exp(-pow((a - earA) / 0.18, 2)) - 0.025 * exp(-pow((a - earA - 0.3) / 0.12, 2))
            return r * ear * (1 + 0.008 * sin(7 * a + ph))
        }
    }

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        let sd = UInt32(truncatingIfNeeded: seed)
        let T = sliceThickness
        let radiusA = outlineRadius(&rng), radiusB = outlineRadius(&rng)
        let sq1 = rng.float(0...6.28), sq2 = rng.float(0...6.28)
        // (outline samples, crumb edge, crust edge, bevel segments)
        let lods: [(Int, Float, Float, Int)] = [(256, 0.0075, 0.011, 3), (112, 0.016, 0.02, 2), (56, 0.034, 0.04, 1)]
        var levels: [Model] = []
        for (li, lod) in lods.enumerated() {
            let (count, crumbEdge, crustEdge, bs) = lod
            func slice(_ radius: @escaping (Float) -> Float, _ salt: UInt32, crown: Float = 0) -> [Surface] {
                let outline = RecipeMesh.loop(count: count, radius: radius)
                var c = RecipeMesh.slab(outline: RecipeMesh.offsetLoop(outline, by: -crust), thickness: T, bevel: 0.0012, edge: crumbEdge,
                                        bevelSegments: bs, material: crumb)
                if li == 0 {
                    c.displace { p, n in
                        guard abs(n.y) > 0.7 else { return 0 }
                        return RecipeMesh.noise(p, 60, seed: sd &+ salt) * 0.0003 + RecipeMesh.noise(p, 25, seed: sd &+ salt &+ 1) * 0.0004
                    }
                }
                let hw = width / 2 - crust, hd = depth * 0.56 - crust
                let sdl = sd &+ salt &+ 7
                c.deform { p in
                    guard p.y > T * 0.5 else { return p }
                    let u = max(0, 1 - (p.x / hw) * (p.x / hw) - (p.z / hd) * (p.z / hd))
                    let dome = crown * min(1, u * 2.2) * (0.6 + 0.4 * u)
                    let soft = RecipeMesh.noise(p, 14, seed: sdl) * 0.0007 + RecipeMesh.noise(p, 40, seed: sdl &+ 1) * 0.0003
                    return V3(p.x, p.y + dome + soft * min(1, u * 4), p.z)
                }
                c = FoodMesh.planarUV(c)
                var k = RecipeMesh.slab(outline: outline, thickness: T - 0.0008, bevel: 0.0032, edge: crustEdge, bevelSegments: bs + (li == 0 ? 0 : 0), material: crustKey)
                k.deform { p in V3(p.x, p.y + 0.0004, p.z) }
                if li == 0 { k.displace { p, n in abs(n.y) > 0.7 ? 0 : RecipeMesh.noise(p, 140, seed: sd &+ salt &+ 2) * 0.0004 } }
                return [c, FoodMesh.boxUV(k)]
            }
            func fill(_ base: @escaping (Float) -> Float, _ sq: Float, _ thick: Float, _ mat: MaterialKey, _ salt: UInt32) -> Surface {
                let radius: (Float) -> Float = { a in
                    let squeeze = max(0, sin(2.0 * a + sq)) * max(0, sin(5.0 * a + sq * 1.7))
                    return base(a) - 0.0025 + 0.0125 * squeeze + 0.0035 * squeeze * sin(23 * a + sq * 3) + 0.0018 * sin(11 * a + sq) + 0.0008 * sin(37 * a + sq * 2)
                }
                var s = RecipeMesh.slab(outline: RecipeMesh.loop(count: count, radius: radius), thickness: thick, bevel: 0.0032, edge: crumbEdge,
                                        bevelSegments: bs + (li == 0 ? 1 : 0), material: mat)
                if li == 0 { s.displace { p, n in n.y > 0.7 ? RecipeMesh.noise(p, 90, seed: sd &+ salt) * 0.0004 : 0 } }
                return FoodMesh.planarUV(s)
            }
            var m = Model(name: Self.id)
            for s in slice(radiusA, 10) { m.add(s) }
            m.add(fill(radiusA, sq1, butterLayer + 0.0004, butter, 20), Xform(translation: V3(0, T - 0.0004, 0)))
            m.add(fill(radiusA, sq2, jellyLayer + 0.0004, jelly, 30), Xform(translation: V3(0.001, T + butterLayer - 0.0004, 0.0005)))
            let top = T + butterLayer + jellyLayer - 0.0006
            let rot = simd_quatf(angle: 3 * .pi / 180, axis: V3(0, 1, 0))
            for s in slice(radiusB, 40, crown: 0.0028) { m.add(s, Xform(translation: V3(0.003, top, -0.0012), rotation: rot)) }
            let b = m.bounds
            m = m.transformed(Xform(translation: V3(-(b.min.x + b.max.x) / 2, -b.min.y, -(b.min.z + b.max.z) / 2)))
            groundAO(&m, height: 0.008, floor: 0.7)
            levels.append(m)
        }
        return LODModel(levels: levels, switchDistances: [1.5, 4])
    }
}
