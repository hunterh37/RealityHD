import simd
import Foundation

/// Sky castle, a 70 m floating island of layered rock with a grass crown, hanging roots, a stone castle of 5 towers, keep and curtain wall
/// with conical slate roofs, three waterfall rims, a glowing crystal core under the island and flag banners.
/// Origin at the island centre top, up +Y, island rim radius about 35 m, tip 38 m below the origin.
/// Joints: `bob` -1...1 (island rises and sinks 2 m), `crystal` 0...1 (core switches to emissive at 0.5 with a blue-white point light),
/// `flags` -1...1 (banners swing about their poles) and `roots` 0...1 (root vines unfurl from curled against the rock to hanging).
public struct SkyCastle: RealArticulated {
    public static let id = "sky-castle"
    public static let summary = "70 m floating rock island with grass crown, 5 tower castle, waterfalls, glowing crystal core, flags and joints bob, crystal, flags, roots."
    public static let tags = ["prop", "fantasy", "castle", "floating", "scene", "outdoor", "articulated", "centered-origin"]
    public static let budget = 17_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 30, elevation: 8, distance: 1.4, studio: true)

    /// Island rock.
    public var rock: MaterialKey = "rock.granite-weathered"
    /// Lower strata of the island.
    public var strata: MaterialKey = "rock.sandstone"
    /// Grass crown.
    public var grass: MaterialKey = "grass.lawn"
    /// Castle walls.
    public var wall: MaterialKey = "stone.limestone"
    /// Conical roofs.
    public var roof: MaterialKey = "rock.slate:2A3448"
    /// Hanging roots.
    public var root: MaterialKey = "bark.oak-mossy"
    /// Waterfall sheets.
    public var water: MaterialKey = "water.stream"
    /// Banner cloth.
    public var banner: MaterialKey = "fabric.canvas:A8232F"
    /// Flag poles.
    public var pole: MaterialKey = "wood.weathered"
    /// Crystal at rest.
    public var crystalDim: MaterialKey = "stone.quartz"
    /// Crystal when `crystal` is 0.5 or more.
    public var crystalGlow: MaterialKey = "emissive.thruster-cyan"
    public init() {}

    private static let radius: Float = 35
    private static let depth: Float = 38
    private static let bobRange: Float = 2
    private static let waterfallAngles: [Float] = [40, 160, 280].map { $0 * .pi / 180 }
    private static let towerHeights: [Float] = [26, 22, 24, 20, 28]
    private static let towerRing: Float = 22

    private struct Rng {
        var s: UInt64
        mutating func f() -> Float {
            s = s &* 6364136223846793005 &+ 1442695040888963407
            return Float((s >> 40) & 0xFFFFFF) / Float(0x1000000)
        }
    }

    // MARK: Island shape

    /// Height of the island skin at t in 0...1 (0 tip, 1 rim).
    private static func yAt(_ t: Float) -> Float { -depth * pow(1 - t, 1.45) }

    /// Radius of the island skin at t and angle a. Layer steps from sines, lobes grow toward the rim.
    private static func rAt(_ t: Float, _ a: Float, _ ph: [Float]) -> Float {
        let layers = 1 + 0.045 * sin(t * 46) + 0.02 * sin(t * 97 + ph[3])
        let lobes = 1 + t * t * (0.06 * sin(3 * a + ph[0]) + 0.035 * sin(5 * a + ph[1]) + 0.018 * sin(9 * a + ph[2]))
        return radius * pow(t, 0.6) * layers * lobes
    }

    private static func rimAt(_ a: Float, _ ph: [Float]) -> Float { rAt(1, a, ph) }

    // MARK: Rig

    public func rig(seed: UInt64) -> Rig {
        var rig = Rig(name: Self.id, lods: 2, switchDistances: [120])
        let X = V3(1, 0, 0), Y = V3(0, 1, 0)
        var rng = Rng(s: seed &* 2654435761 &+ 71)
        let ph: [Float] = (0..<4).map { _ in rng.f() * 2 * .pi }

        // Drivers first so mimics resolve.
        _ = rig.part("bob", pivot: .zero, joint: .hinge(axis: X, -1...1, duration: 3.0))
        _ = rig.part("crystal", pivot: .zero, joint: .hinge(axis: X, 0...1, duration: 1.2))
        _ = rig.part("flags", pivot: .zero, joint: .hinge(axis: X, -1...1, duration: 1.6))
        _ = rig.part("roots", pivot: .zero, joint: .hinge(axis: X, 0...1, duration: 2.4))

        _ = rig.part("bobBody", pivot: .zero, joint: Joint(.prismatic, axis: Y, range: -Self.bobRange...Self.bobRange, mimic: .init("bob", ratio: Self.bobRange)))
        _ = rig.part("crystalCore", parent: "bobBody", pivot: .zero, joint: .fixed, options: 2)
        rig.optionLinks = [RigOptionLink(part: "crystalCore", joint: "crystal", thresholds: [0.5])]

        // Root vines: attach points on the underside, hinged about the tangent.
        let rootCount = 10
        var rootAngles: [Float] = [], rootLens: [Float] = [], rootPhase: [Float] = []
        for i in 0..<rootCount {
            rootAngles.append((Float(i) + 0.3 * rng.f()) / Float(rootCount) * 2 * .pi)
            rootLens.append(14 + 10 * rng.f())
            rootPhase.append(rng.f() * 2 * .pi)
        }
        let rootT: Float = 0.78
        for i in 0..<rootCount {
            let a = rootAngles[i]
            let r = Self.rAt(rootT, a, ph) - 0.8
            let pivot = V3(cos(a) * r, Self.yAt(rootT), -sin(a) * r)
            let tangent = V3(-sin(a), 0, -cos(a))
            _ = rig.part("root\(i)", parent: "bobBody", pivot: pivot,
                         joint: Joint(.revolute, axis: tangent, range: -75...0, mimic: .init("roots", ratio: 75, offset: -75)))
        }

        // Flags: five towers plus the keep.
        let flagPos: [V3] = (0..<5).map { i in
            let a = Float(i) * 2 * .pi / 5 + .pi / 10
            let h = Self.towerHeights[i]
            return V3(cos(a) * Self.towerRing, 0.9 + h + 1.2 + 0.28 * h * 1.9, -sin(a) * Self.towerRing)
        } + [V3(0, 0.9 + 23.2 + 14, 0)]
        for (i, p) in flagPos.enumerated() {
            let alt: Float = i % 2 == 0 ? 1 : -1
            _ = rig.part("flag\(i)", parent: "bobBody", pivot: p, joint: Joint(.revolute, axis: Y, range: -45...45, mimic: .init("flags", ratio: 32 * alt)))
        }

        for l in 0..<2 {
            let stations = [64, 28][l], radial = [48, 24][l]
            let seg = [24, 12][l]

            // Island body, strata above the lower rock.
            var rings: [[V3]] = []
            for j in 0..<stations {
                let t = 0.02 + 0.98 * Float(j) / Float(stations - 1)
                let outline = (0..<radial).map { k -> V2 in
                    let a = 2 * .pi * Float(k) / Float(radial)
                    let r = Self.rAt(t, a, ph)
                    return V2(cos(a) * r, sin(a) * r)
                }
                rings.append(Prim.ring(outline, y: Self.yAt(t)))
            }
            let split = Int(Float(stations) * 0.55)
            rig.add(Prim.loft(Array(rings[0...split]), capStart: true, material: rock), to: "bobBody", lods: l...l)
            rig.add(Prim.loft(Array(rings[split...]), material: strata), to: "bobBody", lods: l...l)

            // Grass crown, rim lip then dome.
            let crown: [(Float, Float)] = [(1.0, -0.6), (1.01, 0), (0.97, 0.45), (0.8, 0.8), (0.5, 0.95), (0.2, 1.0), (0.0, 1.02)]
            var crownRings: [[V3]] = []
            for (k, c) in crown.enumerated() {
                let outline = (0..<radial).map { m -> V2 in
                    let a = 2 * .pi * Float(m) / Float(radial)
                    let r = Self.rimAt(a, ph) * c.0 + (k == crown.count - 1 ? 0.001 : 0)
                    return V2(cos(a) * r, sin(a) * r)
                }
                crownRings.append(Prim.ring(outline, y: c.1))
            }
            rig.add(Prim.loft(crownRings, capEnd: true, material: grass), to: "bobBody", lods: l...l)

            // Curtain wall, a closed ring cross-section.
            let wallProfile: [V2] = [V2(20.8, 0.8), V2(20.8, 9.6), V2(21.4, 9.6), V2(21.4, 10.6), V2(22.2, 10.6), V2(22.2, 9.6), V2(23.2, 9.6), V2(23.2, 0.8)]
            rig.add(Prim.lathe(wallProfile, segments: [64, 32][l], seamTile: 3, material: wall), to: "bobBody", lods: l...l)

            // Towers with conical slate roofs.
            for i in 0..<5 {
                let a = Float(i) * 2 * .pi / 5 + .pi / 10
                let h = Self.towerHeights[i]
                let rt: Float = 3.2
                let c = V3(cos(a) * Self.towerRing, 0.8, -sin(a) * Self.towerRing)
                let body: [V2] = [V2(0, 0), V2(rt * 1.1, 0), V2(rt, 1.5), V2(rt * 0.95, h), V2(rt * 1.18, h + 0.25), V2(rt * 1.18, h + 1.2), V2(rt * 0.96, h + 1.2), V2(0, h + 1.2)]
                rig.add(Prim.lathe(body, segments: seg, seamTile: 2, material: wall), Xform(translation: c), to: "bobBody", lods: l...l)
                let roofH = h * 0.28 * 1.9
                let cone: [V2] = [V2(rt * 1.5, 0), V2(rt * 1.25, roofH * 0.12), V2(rt * 0.7, roofH * 0.5), V2(rt * 0.3, roofH * 0.8), V2(0.04, roofH)]
                rig.add(Prim.lathe(cone, segments: seg, seamTile: 1.5, material: roof), Xform(translation: c + V3(0, h + 1.2, 0)), to: "bobBody", lods: l...l)
            }

            // Keep with a tall conical roof.
            let keep: [V2] = [V2(0, 0), V2(7.2, 0), V2(6.5, 2), V2(6.5, 22), V2(7.5, 22.4), V2(7.5, 23.2), V2(6.0, 23.2), V2(0, 23.2)]
            rig.add(Prim.lathe(keep, segments: [32, 16][l], seamTile: 2.5, material: wall), Xform(translation: V3(0, 0.8, 0)), to: "bobBody", lods: l...l)
            let keepRoof: [V2] = [V2(8.4, 0), V2(7.4, 1.4), V2(4.6, 5.5), V2(2.2, 10), V2(0.05, 14)]
            rig.add(Prim.lathe(keepRoof, segments: [32, 16][l], seamTile: 2, material: roof), Xform(translation: V3(0, 0.8 + 23.2, 0)), to: "bobBody", lods: l...l)

            // Waterfalls on three rims: thin sheets hanging off the edge.
            for a in Self.waterfallAngles {
                let r = Self.rimAt(a, ph)
                let steps = [14, 7][l]
                var sheet: [[V3]] = []
                for s in 0..<steps {
                    let u = Float(s) / Float(steps - 1)
                    let drop = 34 * (1 - u)
                    let outward: Float = 0.9
                    let w = 5.0 + 2.0 * (1 - u)
                    sheet.append(Prim.ring(Shape2D.rect(w, 0.35), y: -drop, offset: V3(0, 0, outward)))
                }
                let q = simd_quatf(angle: a + .pi / 2, axis: Y)
                let p = V3(cos(a) * (r + 0.2), -0.2, -sin(a) * (r + 0.2))
                rig.add(Prim.loft(sheet, capStart: true, capEnd: true, material: water), Xform(translation: p, rotation: q), to: "bobBody", lods: l...l)
            }

            // Root vines.
            for i in 0..<rootCount {
                let a = rootAngles[i]
                let r = Self.rAt(rootT, a, ph) - 0.8
                let base = V3(cos(a) * r, Self.yAt(rootT), -sin(a) * r)
                let out = V3(cos(a), 0, -sin(a))
                let side = V3(-sin(a), 0, -cos(a))
                let n = [11, 6][l]
                var path: [V3] = [], radii: [Float] = []
                for j in 0..<n {
                    let u = Float(j) / Float(n - 1)
                    path.append(base + V3(0, -rootLens[i] * u, 0) + out * (1.6 * sin(u * 1.4)) + side * (1.2 * sin(2 * .pi * 1.2 * u + rootPhase[i]) * u))
                    radii.append(0.05 + 0.55 * pow(1 - u, 1.3))
                }
                rig.add(Prim.tube(path, radii: radii, sides: [10, 6][l], seamTile: 0.5, material: root, capEnd: true), to: "root\(i)", lods: l...l)
            }

            // Flag poles and banners.
            for (i, p) in flagPos.enumerated() {
                let poleLen: Float = i == 5 ? 6 : 4.5
                rig.add(Prim.cylinder(radius: 0.09, height: poleLen, bevel: 0.02, segments: [10, 6][l], material: pole), Xform(translation: p), to: "bobBody", lods: l...l)
                let flag = Prim.superellipsoid(V3(3.4, 1.9, 0.07), exponent: 8, subdivisions: [4, 2][l], material: banner)
                rig.add(flag, Xform(translation: p + V3(1.75, poleLen - 1.2, 0)), to: "flag\(i)", lods: l...l)
            }

            // Crystal core: a main prism and four shards, in both options.
            let tip = -Self.depth
            let main: [V2] = [V2(0, -9), V2(2.4, -3), V2(2.8, 1.5), V2(1.6, 4.5), V2(0, 6)]
            for (opt, m) in [(0, crystalDim), (1, crystalGlow)] {
                rig.add(Prim.lathe(main, segments: 6, seamTile: 1, material: m), Xform(translation: V3(0, tip - 3, 0)), to: "crystalCore", option: opt, lods: l...l)
                for s in 0..<4 {
                    let a = Float(s) * .pi / 2 + 0.5
                    let shard: [V2] = [V2(0, -4), V2(1.0, -1), V2(1.1, 1), V2(0, 3)]
                    let q = simd_quatf(angle: -0.5, axis: V3(sin(a), 0, cos(a)))
                    rig.add(Prim.lathe(shard, segments: 6, seamTile: 1, material: m),
                            Xform(translation: V3(cos(a) * 2.6, tip + 1.2, -sin(a) * 2.6), rotation: q), to: "crystalCore", option: opt, lods: l...l)
                }
            }
            if l == 0 {
                rig.lights.append(RigLight(name: "core", part: "crystalCore", option: 1, position: V3(0, tip - 3, 0), direction: V3(0, 1, 0),
                                           color: V3(0.62, 0.82, 1.0), intensity: 1800, attenuationRadius: 90))
            }
        }

        rig.states = [
            RigState("rest"),
            RigState("awake", ["crystal": 1, "roots": 0.4], options: ["crystalCore": 1]),
            RigState("full", ["crystal": 1, "roots": 1, "flags": 0.5], options: ["crystalCore": 1]),
            RigState("rise", ["bob": 1, "crystal": 1, "roots": 1], options: ["crystalCore": 1]),
            RigState("sink", ["bob": -1, "crystal": 0.6, "roots": 0.6, "flags": -0.5], options: ["crystalCore": 1]),
        ]
        rig.defaultState = "full"
        return rig
    }
}
