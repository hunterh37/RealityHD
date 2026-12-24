import simd
import Foundation

/// 60 m rigid airship: smooth lathed envelope (64 radial segments) in silver aluminum-doped fabric with ring and meridian seam tapes,
/// cruciform tail fins, a windowed control gondola under the forward hull, four engine pods on V struts with two-blade mahogany
/// propellers, red (port, +X) and green (starboard, -X) nav lights, a white tail light and a mooring nose cone. Nose faces +Z,
/// lowest point of the gondola on y = 0, centered on X and Z.
/// Joints: `spin` (0...1, one propeller revolution per unit; the four propeller parts `prop0`...`prop3` mimic it, counter-rotating in
/// pairs). Call `setJoints(["spin": t])` with t in 0...1, or `setArticulation("spin")`.
public struct ZeppelinAirship: RealArticulated {
    public static let id = "zeppelin-airship"
    public static let summary = "Zeppelin airship, 60 m: silver doped-fabric envelope with seam ribs, tail fins, windowed gondola, four spinning propellers, nav lights."
    public static let tags = ["prop", "vehicle", "aerospace", "outdoor", "articulated"]
    public static let budget = 14_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 55, elevation: 8, distance: 1.0, studio: true)

    /// Envelope fabric (aluminum-doped, satin).
    public var envelope: MaterialKey = "metal.satin-aluminum"
    /// Seam tapes and fin leading strips.
    public var tape: MaterialKey = "metal.painted:8E959C"
    /// Gondola and pod paint.
    public var paint: MaterialKey = "metal.painted:D9DBDD"
    /// Gondola window glass.
    public var glass: MaterialKey = "glass.cabin"
    /// Propeller wood.
    public var propeller: MaterialKey = "wood.mahogany"
    /// Engine nacelle dark metal and struts.
    public var strut: MaterialKey = "metal.anodized-black"
    /// Envelope maximum radius (m).
    public var radius: Float = 6.2
    /// Envelope half length (m).
    public var half: Float = 30
    public init() {}

    private func hull(_ z: Float) -> Float {
        let x = max(-1, min(1, z / half))
        return radius * pow(max(0, 1 - x * x), z > 0 ? 0.55 : 0.85)
    }

    public func rig(seed: UInt64) -> Rig {
        _ = seed
        var rig = Rig(name: Self.id, lods: 2, switchDistances: [60])
        let lift: Float = 0.44
        let yc: Float = 1.6 + radius + lift          // envelope axis height
        let rotZ = simd_quatf(degrees: 90, axis: V3(1, 0, 0))   // lathe +Y -> +Z
        let segs = [64, 40], rings = [30, 18], pods = [18, 10], tubeSides = [12, 6]
        rig.part("spin", pivot: V3(0, yc, 0), joint: .hinge(axis: V3(0, 0, 1), 0...1, duration: 1.5))
        // Propeller parts, one per pod: (side, z)
        let podSpots: [(Float, Float)] = [(1, -1.0), (-1, -1.0), (1, -9.5), (-1, -9.5)]
        let podR: Float = 0.62, podLen: Float = 3.25, hubZ: Float = 0.25
        var hubs: [V3] = []
        for (i, (s, z)) in podSpots.enumerated() {
            let hub = V3(s * 7.2, 3.1 + lift, z + podLen / 2 + hubZ)
            hubs.append(hub)
            rig.part("prop\(i)", pivot: hub, joint: Joint(.revolute, axis: V3(0, 0, 1), range: -360...360, mimic: .init("spin", ratio: i % 3 == 0 ? 360 : -360)))
        }
        for l in 0..<2 {
            let n = segs[l]
            // Envelope: cosine-spaced stations, closed at both ends.
            let nz = rings[l]
            var prof: [V2] = [V2(0, -half)]
            for i in 1...nz {
                let t = Float(i) / Float(nz)
                let z = -half + (half - 1.0 + half) * (1 - cos(t * .pi)) / 2
                prof.append(V2(hull(z), z))
            }
            prof.append(V2(0, 29.0))
            rig.base[l].add(Prim.lathe(prof, segments: n, seamTile: 1.5, material: envelope), Xform(translation: V3(0, yc, 0), rotation: rotZ))
            // Ring seam tapes.
            let zs: [Float] = l == 0 ? [-25, -19, -13, -7, -1, 5, 11, 17, 23] : [-24, -15, -6, 3, 12, 21]
            for z0 in zs {
                let p: [V2] = [V2(hull(z0 - 0.16) - 0.004, z0 - 0.16), V2(hull(z0) + 0.016, z0), V2(hull(z0 + 0.16) - 0.004, z0 + 0.16)]
                rig.base[l].add(Prim.lathe(p, segments: n, seamTile: 1.5, material: tape), Xform(translation: V3(0, yc, 0), rotation: rotZ))
            }
            // Meridian tapes.
            if l == 0 {
                for k in 0..<6 {
                    let a = (30 + 60 * Float(k)) * .pi / 180
                    let pts: [V3] = stride(from: Float(-26), through: 26, by: 3.5).map { z in
                        let r = hull(z) + 0.01
                        return V3(cos(a) * r, yc + sin(a) * r, z)
                    }
                    rig.base[l].add(Prim.tube(pts, radii: pts.map { _ in 0.05 }, sides: 3, seamTile: 0.5, material: tape))
                }
            }
            // Mooring nose cone and ring.
            let cone: [V2] = [V2(1.50, 0), V2(1.50, 0.12), V2(1.30, 0.42), V2(0.95, 0.92), V2(0.62, 1.32), V2(0.50, 1.55), V2(0.38, 1.70), V2(0, 1.76)]
            rig.base[l].add(Prim.lathe(Profile.smooth(cone, per: 1), segments: n / 2, seamTile: 0.4, material: tape), Xform(translation: V3(0, yc, 28.8), rotation: rotZ))
            rig.base[l].add(Prim.torus(major: 0.30, minor: 0.05, segments: [20, 12][l], sides: [8, 5][l], material: strut),
                            Xform(translation: V3(0, yc, 30.5), rotation: rotZ))
            // Tail fins (k: 0 top, 1 -X starboard, 2 bottom, 3 +X port).
            let finPts: [V2] = [V2(-28.0, 1.8), V2(-16.0, 2.6), V2(-19.5, 8.2), V2(-28.4, 6.6)]
            let finOutline = Shape2D.rounded(finPts, radius: 0.5)
            let qy = simd_quatf(degrees: -90, axis: V3(0, 1, 0))
            let fin = Prim.extrude(finOutline, depth: 0.24, bevel: 0.05, bevelSegments: l == 0 ? 2 : 1, material: envelope)
            let edge = Prim.tube([V3(0.0, 2.6, -16.0), V3(0.0, 8.2, -19.5)].map { $0 }, radii: [0.07, 0.07], sides: tubeSides[l], seamTile: 0.3, material: tape)
            for k in 0..<4 {
                let qz = simd_quatf(degrees: Float(k) * 90, axis: V3(0, 0, 1))
                rig.base[l].add(fin, Xform(translation: V3(0, yc, 0), rotation: qz * qy))
                rig.base[l].add(edge, Xform(translation: V3(0, yc, 0), rotation: qz))
            }
            // Nav lights.
            let navs: [(V3, MaterialKey)] = [(V3(0, 6.6, -28.5), "emissive.signal-white"), (V3(0, 6.6, -28.5), "emissive.signal-green"), (V3(0, 6.6, -28.5), "emissive.signal-red")]
            for (kidx, mat) in [(0, navs[0].1), (1, navs[1].1), (3, navs[2].1)] {
                let q = simd_quatf(degrees: Float(kidx) * 90, axis: V3(0, 0, 1))
                rig.base[l].add(Prim.superellipsoid(V3(0.30, 0.30, 0.30), exponent: 2, subdivisions: [4, 3][l], material: mat),
                                Xform(translation: V3(0, yc, 0) + q.act(navs[0].0)))
            }
            // Gondola: smooth superellipsoid hull, window row both sides, forward glazing.
            let gc = V3(0, 1.35 + lift, 10.6), ga: Float = 1.3, gb: Float = 1.35, gc2: Float = 4.6
            let gst = [15, 9][l]
            let grings: [[V3]] = (0..<gst).map { i in
                let t = -1 + 2 * Float(i) / Float(gst - 1)
                let sc = max(0.12, pow(max(0, 1 - pow(abs(t), 4)), 0.25))
                return Prim.ring(Shape2D.superellipse(2 * ga * sc, 2 * gb * sc, exponent: 4), y: t * gc2)
            }
            rig.base[l].add(Prim.loft(grings, capStart: true, capEnd: true, material: paint), Xform(translation: gc, rotation: rotZ))
            if l == 0 {
                for i in 0..<5 {
                    let dz = -2.6 + Float(i) * 1.3
                    let v = max(0.05, 1 - pow(abs(dz) / gc2, 4) - pow(0.3 / gb, 4))
                    let x = ga * pow(v, 0.25)
                    for s: Float in [-1, 1] {
                        rig.base[l].add(Prim.roundedBox(V3(0.10, 0.60, 0.74), radius: 0.04, bevelSegments: 1, material: glass),
                                        Xform(translation: V3(s * x, gc.y + 0.3, gc.z + dz)))
                    }
                }
                rig.base[l].add(Prim.roundedBox(V3(1.7, 0.55, 0.12), radius: 0.04, bevelSegments: 1, material: glass),
                                Xform(translation: V3(0, gc.y + 0.35, gc.z + 4.3), rotation: simd_quatf(degrees: -12, axis: V3(1, 0, 0))))
            }
            // Engine pods on V struts.
            for (i, (s, z)) in podSpots.enumerated() {
                let pp: [V2] = [V2(0, 0), V2(0.30, 0.05), V2(0.52, 0.45), V2(podR, 1.0), V2(podR, 2.0), V2(0.56, 2.7), V2(0.38, 3.1), V2(0, podLen)]
                let pc = V3(s * 7.2, 3.1 + lift, z - podLen / 2)
                rig.base[l].add(Prim.lathe(Profile.smooth(pp, per: 1), segments: pods[l], seamTile: 0.6, material: paint), Xform(translation: pc, rotation: rotZ))
                let r0 = hull(z)
                for dz: Float in [-0.8, 0.8] {
                    let a = V3(s * r0 * 0.67, yc - r0 * 0.74, z + dz * 0.9)
                    let b = V3(s * 7.2, 3.6 + lift, z + dz * 0.2)
                    rig.base[l].add(Prim.tube([a, b], radii: [0.10, 0.10], sides: tubeSides[l], seamTile: 0.3, material: strut))
                }
                // Spinner and propeller (part prop<i>).
                let hub = hubs[i]
                let spin: [V2] = [V2(0, 0), V2(0.17, 0.02), V2(0.20, 0.10), V2(0.16, 0.30), V2(0.07, 0.46), V2(0, 0.52)]
                rig.add(Prim.lathe(Profile.smooth(spin, per: 1), segments: [16, 10][l], seamTile: 0.2, material: strut),
                        Xform(translation: hub - V3(0, 0, 0.10), rotation: rotZ), to: "prop\(i)", lods: l...l)
                let nb = [5, 4][l], ring = [8, 6][l]
                var br: [[V3]] = []
                for j in 0..<nb {
                    let t = Float(j) / Float(nb - 1)
                    let r = 0.15 + 1.85 * t
                    let chord = 0.12 + 0.42 * sin(min(1, t * 1.25) * .pi * 0.5) * (t > 0.9 ? max(0.3, 1 - (t - 0.9) * 7) : 1)
                    let thick = 0.07 * (1 - 0.6 * t) + 0.01
                    let tw = (40 - 28 * t) * Float.pi / 180
                    var pts: [V3] = []
                    for m in 0..<ring {
                        let ph = Float(m) / Float(ring) * 2 * .pi
                        let cx = chord / 2 * cos(ph), cz = thick / 2 * sin(ph)
                        pts.append(V3(cx * cos(tw) - cz * sin(tw), r, cx * sin(tw) + cz * cos(tw)))
                    }
                    br.append(pts)
                }
                let blade = Prim.loft(br, capStart: true, capEnd: true, material: propeller)
                let ph0 = Float(i) * 37
                for k in 0..<2 {
                    rig.add(blade, Xform(translation: hub, rotation: simd_quatf(degrees: ph0 + Float(k) * 180, axis: V3(0, 0, 1))), to: "prop\(i)", lods: l...l)
                }
            }
        }
        rig.states = [RigState("rest"), RigState("spin", ["spin": 0.125])]
        groundAO(&rig, height: 1.2)
        return rig
    }
}
