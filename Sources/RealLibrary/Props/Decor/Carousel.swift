import simd
import Foundation

/// Carousel, 12 m platform under a 16 m scalloped canopy, mirror-chrome centre column, 12 painted horses on brass poles
/// and a ring of canopy bulbs. Crimson, cream and gold. Origin at the platform centre (deck top at y = 0.4, canopy
/// peak near y = 11.6), up +Y. Horses face counter-clockwise (the direction `spin` turns), saddles at y about 3.7.
/// Joints: `spin` 0...1 (one full platform turn, everything turns), `bob` 0...1 (even horses sink 0.6 m to rise 0.6 m
/// while odd horses do the opposite, drive it as a triangle wave for a ride cycle), `lights` 0...1 (bulbs switch to
/// emissive at 0.5, with an amber point light) and `rise` 0...1 (platform lifts 6 m, 0 is 6 m down, scale is the lens' job).
public struct Carousel: RealArticulated {
    public static let id = "carousel"
    public static let summary = "12 m carousel with 16 m scalloped canopy, mirror column, 12 horses on brass poles, bulb ring and joints spin, bob, lights, rise."
    public static let tags = ["prop", "decor", "entertainment", "fairground", "outdoor", "articulated"]
    public static let budget = 14_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 30, elevation: 12, distance: 1.2, studio: true)

    /// Canopy roof and platform skirt paint.
    public var crimson: MaterialKey = "plastic.gloss:8E1020"
    /// Scalloped skirt and rounding board paint.
    public var cream: MaterialKey = "plastic.gloss:F2E6C4"
    /// Horse coat 0 (every third horse from 0).
    public var coatA: MaterialKey = "plastic.gloss:F4EFE2"
    /// Horse coat 1.
    public var coatB: MaterialKey = "plastic.gloss:7A4A2A"
    /// Horse coat 2.
    public var coatC: MaterialKey = "plastic.gloss:2B2A2E"
    /// Saddle cloths.
    public var saddle: MaterialKey = "plastic.gloss:8E1020"
    /// Gold trim, poles and finial.
    public var gold: MaterialKey = "metal.brass"
    /// Mirror centre column.
    public var mirror: MaterialKey = "metal.chrome"
    /// Deck boards.
    public var deck: MaterialKey = "wood.oak"
    /// Bulb glass when off.
    public var bulbOff: MaterialKey = "glass.lamp"
    /// Bulb when `lights` is 0.5 or more.
    public var bulbOn: MaterialKey = "emissive.bulb"
    public init() {}

    private static let horseCount = 12
    private static let deckTop: Float = 0.4
    private static let seatY: Float = 3.2
    private static let ringRadii: [Float] = [5.0, 3.6]
    private static let bobAmp: Float = 0.6
    private static let lift: Float = 6
    private static let skirtTop: Float = 8.2
    private static let canopyR: Float = 8.0
    private static let bulbCount = 64

    // MARK: Horse spine

    /// z, centre height, half width, half height along the body, rump to nose (rest pose, horse centred at origin).
    private static let spine: [(z: Float, y: Float, a: Float, b: Float)] = [
        (-1.30, 0.05, 0.05, 0.05), (-1.15, 0.10, 0.30, 0.40), (-0.80, 0.05, 0.42, 0.52), (-0.30, 0.00, 0.42, 0.50),
        (0.20, 0.00, 0.42, 0.50), (0.70, 0.10, 0.40, 0.50), (1.00, 0.35, 0.25, 0.42), (1.25, 0.65, 0.20, 0.35),
        (1.50, 0.90, 0.20, 0.30), (1.70, 1.05, 0.16, 0.30), (1.90, 1.05, 0.13, 0.20), (2.10, 0.98, 0.05, 0.06),
    ]

    private static func spineAt(_ t: Float) -> (z: Float, y: Float, a: Float, b: Float) {
        let n = spine.count - 1
        let f = min(Float(n) - 1e-4, max(0, t * Float(n)))
        let i = Int(f)
        var u = f - Float(i)
        u = u * u * (3 - 2 * u)
        let p = spine[i], q = spine[i + 1]
        return (p.z + (q.z - p.z) * u, p.y + (q.y - p.y) * u, p.a + (q.a - p.a) * u, p.b + (q.b - p.b) * u)
    }

    /// Body, neck and head as one loft along local +Z (rump to nose), ellipse rings.
    private static func horseBody(stations: Int, radial: Int, material: MaterialKey) -> Surface {
        var rings: [[V3]] = []
        for j in 0..<stations {
            let t = Float(j) / Float(stations - 1)
            let s = spineAt(t)
            var outline: [V2] = []
            for k in 0..<radial {
                let ang = Float(k) / Float(radial) * 2 * .pi
                outline.append(V2(s.a * cos(ang), s.b * sin(ang)))
            }
            // Ring lies at height s.z before the turn, centre height s.y goes to -Z offset (see rotation below).
            rings.append(Prim.ring(outline, y: s.z, offset: V3(0, 0, -s.y)))
        }
        var body = Prim.loft(rings, capStart: true, capEnd: true, material: material)
        // Rotate +Y (loft axis) to +Z: (x, t, -v) becomes (x, v, t).
        let q = simd_quatf(angle: .pi / 2, axis: V3(1, 0, 0))
        var out = Surface(material: material)
        out.append(body, Xform(rotation: q))
        body = out
        return body
    }

    private static func coat(_ i: Int, _ c: Carousel) -> MaterialKey { [c.coatA, c.coatB, c.coatC][i % 3] }

    private static func horse(_ i: Int, level l: Int, _ c: Carousel) -> [Surface] {
        let m = coat(i, c)
        let stations = [18, 10][l], radial = [14, 8][l]
        let sides = [6, 5][l]
        var out: [Surface] = []
        out.append(horseBody(stations: stations, radial: radial, material: m))
        // Legs: raised forward pair, tucked hind pair.
        for side: Float in [1, -1] {
            let fx = side * 0.22
            let front: [V3] = [V3(fx, -0.2, 0.8), V3(fx, -0.62, 1.2), V3(fx, -0.62, 0.8)]
            out.append(Prim.tube(front, radii: [0.14, 0.09, 0.07], sides: sides, seamTile: 0.2, material: m, capEnd: true))
            let hx = side * 0.26
            let hind: [V3] = [V3(hx, -0.1, -0.95), V3(hx, -0.65, -1.2), V3(hx, -0.95, -0.9)]
            out.append(Prim.tube(hind, radii: [0.18, 0.1, 0.07], sides: sides, seamTile: 0.2, material: m, capEnd: true))
            out.append(Prim.lathe([V2(0.06, 0), V2(0, 0.24)], segments: 6, seamTile: 0.1, material: m)
                .transformed(Xform(translation: V3(side * 0.09, 1.2, 1.78))))
        }
        // Tail and mane in gold.
        let tail: [V3] = [V3(0, 0.15, -1.3), V3(0, 0.0, -1.6), V3(0, -0.5, -1.75), V3(0, -1.0, -1.7)]
        out.append(Prim.tube(tail, radii: [0.09, 0.09, 0.06, 0.03], sides: sides, seamTile: 0.2, material: c.gold, capEnd: true))
        let mane: [V3] = [V3(0, 0.77, 1.0), V3(0, 1.0, 1.25), V3(0, 1.2, 1.5), V3(0, 1.36, 1.7), V3(0, 1.36, 1.85)]
        out.append(Prim.tube(mane, radii: [0.07, 0.07, 0.06, 0.05, 0.04], sides: sides, seamTile: 0.2, material: c.gold, capEnd: true))
        // Saddle cloth.
        out.append(Prim.lathe([V2(0, 0.12), V2(0.28, 0.10), V2(0.5, 0.0), V2(0.5, -0.05)], segments: [10, 8][l], seamTile: 0.2, material: c.saddle)
            .transformed(Xform(translation: V3(0, 0.43, -0.05), scale: V3(1, 1, 1.3))))
        return out
    }

    // MARK: Rig

    public func rig(seed: UInt64) -> Rig {
        var rig = Rig(name: Self.id, lods: 2, switchDistances: [90])
        let Y = V3(0, 1, 0)

        // Drivers first so mimics resolve.
        _ = rig.part("spin", pivot: .zero, joint: .hinge(axis: Y, 0...1, duration: 8))
        _ = rig.part("bob", pivot: .zero, joint: .hinge(axis: Y, 0...1, duration: 1.2))
        _ = rig.part("lights", pivot: .zero, joint: .hinge(axis: Y, 0...1, duration: 1.0))
        _ = rig.part("rise", pivot: .zero, joint: .hinge(axis: Y, 0...1, duration: 3.6))

        _ = rig.part("riseBody", pivot: .zero, joint: Joint(.prismatic, axis: Y, range: -Self.lift...0, mimic: .init("rise", ratio: Self.lift, offset: -Self.lift)))
        _ = rig.part("spinBody", parent: "riseBody", pivot: .zero, joint: Joint(.revolute, axis: Y, range: 0...360, mimic: .init("spin", ratio: 360)))
        _ = rig.part("bulbs", parent: "spinBody", pivot: .zero, joint: .fixed, options: 2)
        rig.optionLinks = [RigOptionLink(part: "bulbs", joint: "lights", thresholds: [0.5])]

        // Horse bob parts: even horses go up as `bob` rises, odd horses down.
        var horsePos: [V3] = [], horseQ: [simd_quatf] = []
        for i in 0..<Self.horseCount {
            let phi = Float(i) * 2 * .pi / Float(Self.horseCount)
            let r = Self.ringRadii[i % 2]
            let p = V3(r * cos(phi), Self.seatY, -r * sin(phi))
            let psi = atan2(-sin(phi), -cos(phi))
            horsePos.append(p)
            horseQ.append(simd_quatf(angle: psi, axis: Y))
            let sign: Float = i % 2 == 0 ? 1 : -1
            _ = rig.part("h\(i)", parent: "spinBody", pivot: p,
                         joint: Joint(.prismatic, axis: Y, range: -Self.bobAmp...Self.bobAmp,
                                      mimic: .init("bob", ratio: 2 * Self.bobAmp * sign, offset: -Self.bobAmp * sign)))
        }

        for l in 0..<2 {
            let seg = [48, 24][l]

            // Platform skirt, deck disc and rounding board.
            let skirt: [V2] = [V2(0, -0.45), V2(5.8, -0.45), V2(6.05, -0.3), V2(6.05, 0.35), V2(5.95, 0.42), V2(5.9, 0.4)]
            rig.add(Prim.lathe(skirt, segments: seg, seamTile: 0.5, material: crimson), to: "spinBody", lods: l...l)
            rig.add(Prim.lathe([V2(0, Self.deckTop + 0.01), V2(5.9, Self.deckTop + 0.01)], segments: seg, seamTile: 0.5, material: deck), to: "spinBody", lods: l...l)
            rig.add(Prim.lathe([V2(5.95, 0.4), V2(6.02, 0.9), V2(5.95, 1.4)], segments: seg, seamTile: 0.5, material: cream), to: "spinBody", lods: l...l)

            // Mirror column with gold collars folded into the profile.
            let col: [V2] = [V2(0, Self.deckTop), V2(1.1, Self.deckTop), V2(1.25, 0.9), V2(1.1, 1.4), V2(0.9, 1.6),
                             V2(0.9, 8.0), V2(1.05, 8.2), V2(0.5, 8.3), V2(0, 8.3)]
            rig.add(Prim.lathe(col, segments: seg, seamTile: 0.5, material: mirror), to: "spinBody", lods: l...l)

            // Roof with underside, scalloped skirt, finial.
            let roof: [V2] = [V2(0, 8.0), V2(4, 8.05), V2(7.8, 8.1), V2(Self.canopyR, Self.skirtTop + 0.05), V2(7.2, 8.9),
                              V2(5, 9.9), V2(3, 10.6), V2(1.2, 11.0), V2(0, 11.15)]
            rig.add(Prim.lathe(roof, segments: seg, seamTile: 0.5, material: crimson), to: "spinBody", lods: l...l)
            let scallops = 24
            var rings: [[V3]] = []
            let ringStations = [5, 3][l]
            for j in 0..<ringStations {
                var ring: [V3] = []
                for k in 0..<seg {
                    let ang = Float(k) / Float(seg) * 2 * .pi
                    let yb = Self.skirtTop - 0.75 - 0.45 * abs(sin(Float(scallops) / 2 * ang))
                    let y = yb + (Self.skirtTop - yb) * Float(j) / Float(ringStations - 1)
                    ring.append(V3((Self.canopyR + 0.04) * cos(ang), y, -(Self.canopyR + 0.04) * sin(ang)))
                }
                rings.append(ring)
            }
            rig.add(Prim.loft(rings, material: cream), to: "spinBody", lods: l...l)
            let fin: [V2] = [V2(0, 11.1), V2(0.28, 11.2), V2(0.4, 11.45), V2(0.22, 11.7), V2(0, 11.85)]
            rig.add(Prim.lathe(fin, segments: [24, 12][l], seamTile: 0.3, material: gold), to: "spinBody", lods: l...l)

            // Poles and horses.
            var poles = Surface(material: gold)
            for i in 0..<Self.horseCount {
                let p = horsePos[i] + horseQ[i].act(V3(0, 0, 0.1))
                poles.append(Prim.lathe([V2(0.045, Self.deckTop), V2(0.045, 8.1)], segments: [12, 6][l], seamTile: 0.1, material: gold),
                             Xform(translation: V3(p.x, 0, p.z)))
                for s in Self.horse(i, level: l, self) {
                    rig.add(s, Xform(translation: horsePos[i], rotation: horseQ[i]), to: "h\(i)", lods: l...l)
                }
            }
            rig.add(poles, to: "spinBody", lods: l...l)

            // Bulbs under the scalloped skirt edge, one lathe diamond each, in both option states.
            for (opt, mat) in [(0, bulbOff), (1, bulbOn)] {
                var b = Surface(material: mat)
                let count = [Self.bulbCount, 32][l]
                for k in 0..<count {
                    let ang = Float(k) / Float(count) * 2 * .pi
                    let yb = Self.skirtTop - 0.75 - 0.45 * abs(sin(Float(scallops) / 2 * ang)) - 0.12
                    b.append(Prim.lathe([V2(0, -0.11), V2(0.1, 0), V2(0, 0.11)], segments: 4, seamTile: 0.1, material: mat),
                             Xform(translation: V3((Self.canopyR + 0.04) * cos(ang), yb, -(Self.canopyR + 0.04) * sin(ang))))
                }
                rig.add(b, to: "bulbs", option: opt, lods: l...l)
            }
            if l == 0 {
                rig.lights.append(RigLight(name: "bulbGlow", part: "bulbs", option: 1, position: V3(0, 7.4, 0),
                                           direction: V3(0, -1, 0), color: V3(1, 0.7, 0.35), intensity: 1200, attenuationRadius: 24))
            }
        }

        rig.states = [
            RigState("rest"),
            RigState("risen", ["rise": 1]),
            RigState("lit", ["rise": 1, "lights": 1], options: ["bulbs": 1]),
            RigState("ride-up", ["rise": 1, "lights": 1, "bob": 1], options: ["bulbs": 1]),
            RigState("ride-down", ["rise": 1, "lights": 1, "bob": 0], options: ["bulbs": 1]),
            RigState("quarter-turn", ["rise": 1, "lights": 1, "spin": 0.25], options: ["bulbs": 1]),
        ]
        rig.defaultState = "lit"
        return rig
    }
}
