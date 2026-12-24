import simd
import Foundation

/// 1.0 m glossy yellow vinyl bath duck. Body and head are lofted horizontal slices (64 stations, 48 radial on the body, 40 on the head, to hold the tri budget) so nothing facets, the orange
/// beak is an upper and lower mandible, the eyes are black glossy beads, a darker seam lip runs around the body equator and the tail
/// is an upturned flat horn. Origin at base centre (y = 0 flat base, waterline about y = 0.18), beak toward +Z.
/// Joints (drivers, 0...1 and -1...1): `squeak` slides the upper shell down 0.052 m and flicks the tail up 14 degrees, `tilt` yaws the
/// head up to 25 degrees (+ is toward -X seen from above, counter-clockwise about +Y). Call `setJoints(["squeak": 1, "tilt": -0.5])`.
public struct RubberDuck: RealArticulated {
    public static let id = "rubber-duck"
    public static let summary = "Rubber duck, 1.0 m: glossy yellow vinyl lofted body and head, orange two-part beak, black bead eyes, seam lip, upturned tail; squeak and tilt joints."
    public static let tags = ["prop", "toy", "outdoor", "articulated"]
    public static let budget = 14_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 40, elevation: 12, distance: 1.0, studio: true)

    /// Vinyl body and head (clearcoat yellow).
    public var vinyl: MaterialKey = "plastic.gloss:F7C01A"
    /// Seam lip, slightly deeper yellow.
    public var seam: MaterialKey = "plastic.gloss:E0A410"
    /// Beak.
    public var beak: MaterialKey = "plastic.gloss:F26A10"
    /// Bead eyes.
    public var eye: MaterialKey = "plastic.gloss:0B0B0C"
    public init() {}

    // Body: vertical loft, y 0...bodyH, seam at tm * bodyH.
    private let bodyH: Float = 0.52, tm: Float = 0.42, bodyA: Float = 0.30, bodyB: Float = 0.40, bodyZ: Float = -0.05
    private let headY0: Float = 0.43, headY1: Float = 0.834, headZ: Float = 0.20

    private func bodyProfile(_ y: Float) -> Float {
        let t = y / bodyH
        if t <= tm {
            let f = 0.93 * (tm - t) / tm
            return pow(max(0, 1 - pow(f, 2.4)), 1 / 2.4)
        }
        let g = min(1, 0.985 * (t - tm) / (1 - tm))
        return pow(max(0, 1 - pow(g, 2.2)), 1 / 2.2)
    }

    private func headRadius(_ y: Float) -> Float {
        let yc: Float = 0.62, r: Float = 0.215
        let d = min(0.985, abs(y - yc) / r)
        return r * sqrt(1 - d * d)
    }

    /// Cosine-spaced heights between y0 and y1.
    private func stations(_ y0: Float, _ y1: Float, _ n: Int) -> [Float] {
        (0..<n).map { i in y0 + (y1 - y0) * (1 - cos(Float(i) / Float(n - 1) * .pi)) / 2 }
    }

    private func slice(_ y: Float, a: Float, b: Float, z: Float, seg: Int, grow: Float = 0) -> [V3] {
        Prim.ring(Shape2D.superellipse(2 * (a + grow), 2 * (b + grow), exponent: 2, segments: seg), y: y, offset: V3(0, 0, z))
    }

    public func rig(seed: UInt64) -> Rig {
        _ = seed
        var rig = Rig(name: Self.id, lods: 2, switchDistances: [4])
        let seg = [48, 24], nLow = [26, 14], nUp = [34, 18], hseg = [40, 20], nHead = [64, 32]
        let ys = tm * bodyH
        rig.part("squeak", pivot: V3(0, ys, 0), joint: .hinge(axis: V3(0, 1, 0), 0...1, duration: 0.25))
        rig.part("tilt", pivot: V3(0, 0.45, headZ), joint: .hinge(axis: V3(0, 1, 0), -1...1, duration: 0.5))
        rig.part("upper", pivot: V3(0, ys, 0), joint: Joint(.prismatic, axis: V3(0, -1, 0), range: 0...0.06, duration: 0.25, mimic: .init("squeak", ratio: 0.052)))
        rig.part("tail", parent: "upper", pivot: V3(0, 0.30, -0.40), joint: Joint(.revolute, axis: V3(1, 0, 0), range: 0...20, mimic: .init("squeak", ratio: 14)))
        rig.part("head", parent: "upper", pivot: V3(0, 0.45, headZ), joint: Joint(.revolute, axis: V3(0, 1, 0), range: -30...30, mimic: .init("tilt", ratio: 25)))
        for l in 0..<2 {
            let n = seg[l]
            // Lower body with flat base cap.
            let low = stations(0, ys, nLow[l]).map { y -> [V3] in
                let p = bodyProfile(y); return slice(y, a: bodyA * p, b: bodyB * p, z: bodyZ, seg: n)
            }
            rig.base[l].add(Prim.loft(low, capStart: true, capEnd: false, material: vinyl))
            // Seam lip: three thin slices proud of the equator.
            let lip: [[V3]] = ([-0.006, 0, 0.006] as [Float]).enumerated().map { (i, dy) in
                let g: Float = i == 1 ? 0.004 : 0.0015
                return slice(ys + dy, a: bodyA, b: bodyB, z: bodyZ, seg: n, grow: g)
            }
            rig.base[l].add(Prim.loft(lip, material: seam))
            // Upper shell, starts at the seam with the same section.
            let up = stations(ys, bodyH, nUp[l]).map { y -> [V3] in
                let p = bodyProfile(y); return slice(y, a: bodyA * p, b: bodyB * p, z: bodyZ, seg: n)
            }
            rig.add(Prim.loft(up, capEnd: true, material: vinyl), to: "upper", lods: l...l)
            // Head and neck.
            let head = stations(headY0, headY1, nHead[l]).map { y -> [V3] in
                let r = headRadius(y); return slice(y, a: r, b: r * 1.06, z: headZ, seg: hseg[l])
            }
            rig.add(Prim.loft(head, capEnd: true, material: vinyl), to: "head", lods: l...l)
            // Beak: two mandibles, built along +Y then turned to +Z.
            let rotZ = simd_quatf(degrees: 90, axis: V3(1, 0, 0))
            let bs = [14, 8][l], bseg = [24, 12][l]
            func mandible(_ w0: Float, _ h0: Float, _ len: Float, flare: Float) -> Surface {
                let rings: [[V3]] = (0..<bs).map { i in
                    let t = Float(i) / Float(bs - 1)
                    let w = w0 * (1 + flare * sin(min(1, t * 1.2) * .pi * 0.5)) * pow(max(0, 1 - pow(t, 5)), 0.35)
                    let h = h0 * (1 - 0.35 * t) * pow(max(0, 1 - pow(t, 6)), 0.35)
                    return Prim.ring(Shape2D.superellipse(2 * max(w, 0.002), 2 * max(h, 0.002), exponent: 2.4, segments: bseg), y: t * len)
                }
                return Prim.loft(rings, capEnd: true, material: beak)
            }
            rig.add(mandible(0.075, 0.022, 0.175, flare: 0.4), Xform(translation: V3(0, 0.610, 0.33), rotation: rotZ), to: "head", lods: l...l)
            rig.add(mandible(0.066, 0.016, 0.15, flare: 0.35), Xform(translation: V3(0, 0.572, 0.33), rotation: rotZ), to: "head", lods: l...l)
            // Bead eyes.
            for s: Float in [-1, 1] {
                rig.add(Prim.superellipsoid(V3(0.052, 0.058, 0.052), exponent: 2, subdivisions: [6, 3][l], material: eye),
                        Xform(translation: V3(s * 0.130, 0.668, 0.360)), to: "head", lods: l...l)
            }
            // Tail: flat tapering horn bent up and back, built along +Y then bent.
            let ts = [12, 8][l], tseg = [24, 12][l], tl: Float = 0.15, a1: Float = 1.3
            var tail = Prim.loft((0..<ts).map { i in
                let t = Float(i) / Float(ts - 1)
                let w = 0.07 * (1 - 0.55 * t) * pow(max(0, 1 - pow(t, 6)), 0.3), h = 0.040 * (1 - 0.5 * t) * pow(max(0, 1 - pow(t, 6)), 0.3)
                return Prim.ring(Shape2D.superellipse(2 * max(w, 0.002), 2 * max(h, 0.002), exponent: 2.6, segments: tseg), y: t * tl)
            }, capEnd: true, material: vinyl)
            for k in tail.positions.indices {
                let p = tail.positions[k], s = p.y / tl, a = a1 * s
                let py = tl * (1 - cos(a)) / a1, pz = -tl * sin(a) / a1
                let T = V3(0, sin(a), -cos(a)), N = V3(0, -T.z, T.y)
                tail.positions[k] = V3(0, 0.30, -0.40) + V3(0, py, pz) + V3(p.x, 0, 0) + N * p.z
            }
            tail.recomputeNormals(weldSeams: true)
            tail.computeTangents()
            rig.add(tail, to: "tail", lods: l...l)
        }
        rig.states = [RigState("rest"), RigState("squeak", ["squeak": 1]), RigState("tilt-left", ["tilt": 1]), RigState("tilt-right", ["tilt": -1])]
        groundAO(&rig, height: 0.1)
        return rig
    }
}
