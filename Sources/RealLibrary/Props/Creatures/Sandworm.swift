import simd
import Foundation

/// Sandworm, a 60 m banded worm rearing out of the ground in an arc, 12 m across at the head, 90 ring segments with plated ridges.
/// The mouth is three bone-white petal jaws lined with three rows of quartz teeth around an ember throat. Sand-tan body.
/// Mouth faces +Z, arc rises along +Y, origin at the ground under the mouth.
/// Joints: `emerge` 0...1 (body rises from 40 m underground), `mouth` 0...1 (3 jaws open to 70 degrees),
/// `sway` -1...1 (S-curve through four body sections) and `glow` 0...1 (throat switches dim, warm at 0.34, hot ember at 0.67, with lights).
public struct Sandworm: RealArticulated {
    public static let id = "sandworm"
    public static let summary = "60 m sandworm arcing out of the ground, 12 m head with three petal jaws, quartz teeth, ember throat and joints emerge, mouth, sway, glow."
    public static let tags = ["prop", "creature", "monster", "desert", "outdoor", "articulated", "centered-origin"]
    public static let budget = 14_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 30, elevation: 12, distance: 1.3, studio: true)

    /// Banded body skin.
    public var body: MaterialKey = "rock.sandstone"
    /// Petal jaws.
    public var jaw: MaterialKey = "ceramic.bisque"
    /// Crystalline teeth.
    public var tooth: MaterialKey = "quartz"
    /// Throat when `glow` is below 0.34.
    public var throatDim: MaterialKey = "rock.basalt"
    /// Throat when `glow` is 0.34 or more.
    public var throatWarm: MaterialKey = "emissive.warm"
    /// Throat when `glow` is 0.67 or more.
    public var throatHot: MaterialKey = "emissive.ember"
    public init() {}

    private static let length: Float = 60
    private static let segments = 90
    private static let buried: Float = 40
    private static let headY: Float = 26
    private static let headRadius: Float = 6
    private static let boundaries = [0, 22, 46, 68, 90]
    private static let jawCount = 3
    private static let jawReach: Float = 12

    private struct Rng {
        var s: UInt64
        mutating func f() -> Float {
            s = s &* 6364136223846793005 &+ 1442695040888963407
            return Float((s >> 40) & 0xFFFFFF) / Float(0x1000000)
        }
    }

    // MARK: Body curve

    /// Pitch of the tangent from head toward tail, degrees above horizontal going back (-Z).
    private static func pitch(_ s: Float) -> Float { 5 - 90 * s }

    private static func radius(_ s: Float) -> Float {
        let t = min(1, max(0, (s - 0.3) / 0.7))
        return headRadius * (1 - 0.42 * t * t * (3 - 2 * t))
    }

    /// Centreline stations head (index 0) to tail (index 90), equal arc length, rest pose.
    private static let path: [V3] = {
        var pts = [V3(0, headY, 0)]
        let ds = length / Float(segments)
        for k in 0..<segments {
            let a = pitch((Float(k) + 0.5) / Float(segments)) * .pi / 180
            pts.append(pts[k] + V3(0, sin(a), -cos(a)) * ds)
        }
        return pts
    }()

    /// Unit vector the mouth faces.
    private static let mouthDir: V3 = {
        let a = pitch(0) * .pi / 180
        return V3(0, -sin(a), cos(a)).normalized
    }()

    private static var mouthFrame: simd_quatf { simd_quatf(from: V3(0, 0, 1), to: mouthDir) }
    private static func toAsset(_ p: V3) -> V3 { path[0] + mouthFrame.act(p) }

    // MARK: Jaws

    private static func jawAzimuth(_ i: Int) -> Float { Float(i) * 2 * .pi / Float(jawCount) + .pi / 2 }

    /// Jaw centreline in the mouth frame (+Z out), closed pose.
    private static func jawPoint(_ phi: Float, _ u: Float) -> V3 {
        let rad = 3.7 * (1 - pow(u, 1.6)) + 0.25 * u
        return V3(rad * cos(phi), rad * sin(phi), -1 + jawReach * u)
    }

    private static func jawRadius(_ u: Float) -> Float { 2.3 * pow(1 - u, 0.85) + 0.14 }

    // MARK: Rig

    public func rig(seed: UInt64) -> Rig {
        var rig = Rig(name: Self.id, lods: 2, switchDistances: [90])
        let X = V3(1, 0, 0), Y = V3(0, 1, 0)
        var rng = Rng(s: seed &* 2654435761 &+ 71)
        let P = Self.path
        let L = Self.length / Float(Self.segments)
        let b = Self.boundaries
        let qm = Self.mouthFrame

        // Drivers first so mimics resolve.
        _ = rig.part("emerge", pivot: .zero, joint: .hinge(axis: X, 0...1, duration: 3.2))
        _ = rig.part("mouth", pivot: .zero, joint: .hinge(axis: X, 0...1, duration: 1.2))
        _ = rig.part("sway", pivot: .zero, joint: .hinge(axis: X, -1...1, duration: 2.0))
        _ = rig.part("glow", pivot: .zero, joint: .hinge(axis: X, 0...1, duration: 0.8))

        _ = rig.part("riseBody", pivot: .zero, joint: Joint(.prismatic, axis: Y, range: -Self.buried...0, mimic: .init("emerge", ratio: Self.buried, offset: -Self.buried)))

        // Body sections chained tail to head, each bending about vertical Y at its tail side join.
        let swayRatio: [Float] = [6, -9, 9, -4]
        for j in stride(from: 3, through: 0, by: -1) {
            let parent = j == 3 ? "riseBody" : "sec\(j + 1)"
            _ = rig.part("sec\(j)", parent: parent, pivot: P[b[j + 1]], joint: Joint(.revolute, axis: Y, range: -15...15, mimic: .init("sway", ratio: swayRatio[j])))
        }

        // Jaws hinge at the mouth rim about the tangent axis, positive opens outward.
        var jawAxes: [V3] = []
        for i in 0..<Self.jawCount {
            let phi = Self.jawAzimuth(i)
            let tangent = qm.act(V3(-sin(phi), cos(phi), 0)).normalized
            jawAxes.append(tangent)
            _ = rig.part("jaw\(i)", parent: "sec0", pivot: Self.toAsset(Self.jawPoint(phi, 0)),
                         joint: Joint(.revolute, axis: tangent, range: 0...70, mimic: .init("mouth", ratio: 70)))
        }

        _ = rig.part("throat", parent: "sec0", pivot: .zero, joint: .fixed, options: 3)
        rig.optionLinks = [RigOptionLink(part: "throat", joint: "glow", thresholds: [0.34, 0.67])]

        for l in 0..<2 {
            let step = [1, 2][l]
            let sides = [48, 24][l]
            let jawStations = [14, 8][l]
            let jawSides = [24, 12][l]
            let toothSegs = [6, 4][l]
            let toothPerRow = [5, 3][l]

            // Body: banded tube, one per section so sway bends at the joins.
            for j in 0..<4 {
                var path: [V3] = [], radii: [Float] = []
                var k = b[j]
                while k <= b[j + 1] {
                    path.append(P[k])
                    radii.append(Self.radius(Float(k) / Float(Self.segments)))
                    k += step
                }
                let pitchLen = L * Float(step)
                let vBase = Float(b[j]) * L
                let ridge: (Float, Float) -> Float = { t, v in
                    (1 + 0.045 * cos(.pi * (v + vBase) / pitchLen)) * (1 + 0.03 * cos(2 * .pi * 12 * t))
                }
                rig.add(Prim.tube(path, radii: radii, sides: sides, seamTile: 2.0, material: body, capEnd: j == 3, rippling: ridge),
                        to: "sec\(j)", lods: l...l)
            }

            // Jaws with three rows of quartz teeth on the inner face.
            for i in 0..<Self.jawCount {
                let phi = Self.jawAzimuth(i)
                var jp: [V3] = [], jr: [Float] = []
                for s in 0..<jawStations {
                    let u = Float(s) / Float(jawStations - 1)
                    jp.append(Self.toAsset(Self.jawPoint(phi, u)))
                    jr.append(Self.jawRadius(u))
                }
                rig.add(Prim.tube(jp, radii: jr, sides: jawSides, seamTile: 1.0, material: jaw, capEnd: true), to: "jaw\(i)", lods: l...l)

                let inward = V3(-cos(phi), -sin(phi), 0)
                let tan = V3(-sin(phi), cos(phi), 0)
                var teeth = Surface(material: tooth)
                for u in [Float(0.22), 0.5, 0.78] {
                    let r = Self.jawRadius(u)
                    for m in 0..<toothPerRow {
                        let f = toothPerRow == 1 ? 0 : Float(m) / Float(toothPerRow - 1) * 2 - 1
                        let t = f * r * 0.6 + (rng.f() - 0.5) * 0.15
                        let local = Self.jawPoint(phi, u) + inward * (sqrt(max(0, r * r - t * t)) * 0.92) + tan * t
                        let dir = qm.act((inward + V3(0, 0, 0.4)).normalized)
                        let h = 1.6 * (1 - 0.5 * u) * (0.8 + 0.4 * rng.f())
                        let cone = Prim.lathe([V2(0.35 * (1 - 0.4 * u), 0), V2(0, h)], segments: toothSegs, seamTile: 0.2, material: tooth)
                        teeth.append(cone, Xform(translation: Self.toAsset(local), rotation: simd_quatf(from: Y, to: dir)))
                    }
                }
                rig.add(teeth, to: "jaw\(i)", lods: l...l)
            }

            // Throat: lathe along the mouth axis, profile wound so faces look inward. Three options for glow.
            let depth: Float = 8
            var profile: [V2] = [V2(0, depth)]
            for s in 1..<(l == 0 ? 7 : 4) {
                let t = 1 - Float(s) / Float(l == 0 ? 6 : 3)
                profile.append(V2(5.4 * pow(t, 0.6), depth * t))
            }
            profile.append(V2(5.4, 0))
            let throatQ = qm * simd_quatf(angle: -.pi / 2, axis: X)
            for (opt, m) in [(0, throatDim), (1, throatWarm), (2, throatHot)] {
                rig.add(Prim.lathe(profile, segments: [32, 16][l], seamTile: 1.0, material: m), Xform(translation: P[0], rotation: throatQ), to: "throat", option: opt, lods: l...l)
            }
            if l == 0 {
                let pos = P[0] - Self.mouthDir * 3
                rig.lights.append(RigLight(name: "throatWarm", part: "throat", option: 1, position: pos, direction: Self.mouthDir,
                                           color: V3(1, 0.55, 0.2), intensity: 500, attenuationRadius: 30))
                rig.lights.append(RigLight(name: "throatHot", part: "throat", option: 2, position: pos, direction: Self.mouthDir,
                                           color: V3(1, 0.4, 0.08), intensity: 1500, attenuationRadius: 45))
            }
        }

        rig.states = [
            RigState("buried"),
            RigState("emerged", ["emerge": 1]),
            RigState("roar", ["emerge": 1, "mouth": 1, "glow": 1], options: ["throat": 2]),
            RigState("lunge", ["emerge": 1, "mouth": 1, "sway": 0.5, "glow": 0.7], options: ["throat": 2]),
            RigState("sway-left", ["emerge": 1, "sway": -1]),
            RigState("sway-right", ["emerge": 1, "sway": 1]),
        ]
        rig.defaultState = "emerged"
        return rig
    }
}
