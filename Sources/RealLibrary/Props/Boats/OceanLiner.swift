import simd
import Foundation

/// Four-funnel ocean liner, 90 m long (stand for a 269 m liner at one third scale), 9.4 m beam, 3.4 m draft.
/// Black hull with a red boot topping and red underbody, white superstructure on two tiers, boat deck, bridge with wings,
/// four buff funnels with black tops, two raked masts with crow's nests, 16 lifeboats on davits, lit portholes and windows
/// (emissive rows), promenade tier, bow anchors, rails and navigation lamps. Origin at the waterline centre, bow +Z, up +Y.
/// Joints: `list` -1...1 (roll up to 18 degrees, starboard up at +1), `trim` 0...1 (bow down, stern up, 12 degrees at 1),
/// `lights` 0...1 (portholes, windows, lamps and point lights switch on at 0.5) and `boats` 0...1 (lifeboats swing out 25 degrees).
public struct OceanLiner: RealArticulated {
    public static let id = "ocean-liner"
    public static let summary = "90 m four-funnel ocean liner: black hull with red boot topping, white superstructure, buff funnels, masts, 16 lifeboats, lit portholes and joints list, trim."
    public static let tags = ["prop", "vehicle", "boat", "ship", "outdoor", "articulated", "centered-origin"]
    public static let budget = 14_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 40, elevation: 12, distance: 1.2, studio: true)

    /// Hull above the boot topping.
    public var hullBlack: MaterialKey = "metal.boat-paint:14161A"
    /// Boot topping and underwater hull.
    public var bootRed: MaterialKey = "metal.boat-paint:7B1D1B"
    /// Superstructure and lifeboat paint.
    public var white: MaterialKey = "metal.boat-paint:EFEDE6"
    /// Funnel body.
    public var funnelBuff: MaterialKey = "metal.boat-paint:D9A24E"
    /// Funnel tops.
    public var funnelTop: MaterialKey = "metal.boat-paint:101113"
    /// Masts and spars.
    public var mastPaint: MaterialKey = "metal.boat-paint:C9A468"
    /// Deck planking.
    public var deck: MaterialKey = "wood.oak"
    /// Davits, rails, anchors.
    public var steel: MaterialKey = "metal.steel"
    /// Unlit portholes and windows.
    public var glassDark: MaterialKey = "glass.cabin"
    /// Lit portholes and windows (`lights` 0.5 or more).
    public var glassLit: MaterialKey = "emissive.warm"
    /// Port lamp.
    public var lampRed: MaterialKey = "emissive.signal-red"
    /// Starboard lamp.
    public var lampGreen: MaterialKey = "emissive.signal-green"
    /// Masthead lamp.
    public var lampWhite: MaterialKey = "emissive.signal-white"
    public init() {}

    private static let halfLength: Float = 45
    private static let beam: Float = 4.7
    private static let draft: Float = 3.4
    private static let deckH: Float = 3.0
    private static let boot: Float = 0.45
    private static let boatDeckY: Float = 8.12
    private static let boatCount = 8
    private static let boatPitch: Float = 4.4
    private static let boatX: Float = 3.5
    private static let funnelZ: [Float] = [12, 4, -4, -12]

    private struct Rng {
        var s: UInt64
        mutating func f() -> Float {
            s = s &* 6364136223846793005 &+ 1442695040888963407
            return Float((s >> 40) & 0xFFFFFF) / Float(0x1000000)
        }
    }

    // MARK: Hull shape (t = z / 45, -1 stern ... +1 bow)

    private static func plan(_ t: Float) -> Float {
        if t >= 0 {
            if t < 0.5 { return beam }
            let s = (t - 0.5) / 0.5
            return beam * pow(max(0, 1 - s * s), 0.62)
        }
        let a = -t
        if a < 0.72 { return beam }
        let s = (a - 0.72) / 0.28
        return beam * pow(max(0, 1 - pow(s, 2.4)), 0.5)
    }

    private static func depth(_ t: Float) -> Float { draft - 2.7 * pow(abs(t), 4) }

    private static func deckY(_ t: Float) -> Float { deckH + 0.9 * pow(max(0, t), 4) + 0.45 * pow(max(0, -t), 3) }

    /// Half width of the hull at station z and height y (waterline y = 0).
    private static func halfWidth(_ z: Float, _ y: Float) -> Float {
        let t = max(-1, min(1, z / halfLength))
        let w = max(0.06, plan(t))
        if y >= 0 { return w * (1 + 0.035 * y + 0.05 * pow(max(0, t), 3) * y) }
        let u = min(1, -y / depth(t))
        return max(0.07, w * pow(1 - pow(u, 2.4), 0.45))
    }

    private static func stations(_ n: Int) -> [Float] { (0..<n).map { -cos(Float.pi * Float($0) / Float(n - 1)) } }

    private static func hullRing(_ z: Float, _ ys: [Float]) -> [V3] {
        ys.map { V3(halfWidth(z, $0), $0, z) } + ys.reversed().map { V3(-halfWidth(z, $0), $0, z) }
    }

    private func hullSurfaces(stations n: Int, low nL: Int, high nH: Int) -> (low: Surface, high: Surface, deck: Surface) {
        var lowRings: [[V3]] = [], highRings: [[V3]] = []
        var deckS = Surface(material: deck)
        var prev: (UInt32, UInt32)?
        for t in Self.stations(n) {
            let z = t * Self.halfLength
            let d = Self.depth(t)
            let lowYs = (0...nL).map { j -> Float in -d + (Self.boot + d) * pow(Float(j) / Float(nL), 1.4) }
            let top = Self.deckY(t)
            let highYs = (0...nH).map { j -> Float in Self.boot + (top - Self.boot) * Float(j) / Float(nH) }
            lowRings.append(Self.hullRing(z, lowYs))
            highRings.append(Self.hullRing(z, highYs))
            let x = max(0.04, Self.halfWidth(z, top) - 0.05)
            let l = deckS.add(V3(x, top + 0.02, z), .up, V2(x, z))
            let r = deckS.add(V3(-x, top + 0.02, z), .up, V2(-x, z))
            if let p = prev { deckS.quad(p.0, p.1, r, l) }
            prev = (l, r)
        }
        deckS.computeTangents()
        return (Prim.loft(lowRings, material: bootRed), Prim.loft(highRings, material: hullBlack), deckS)
    }

    // MARK: Parts

    private func funnel(z: Float, sides: Int) -> (body: Surface, top: Surface) {
        let base: Float = 10.1, height: Float = 5.6
        func ring(_ u: Float) -> [V3] {
            let k = 1 - 0.1 * u
            return Prim.ring(Shape2D.circle(1.0 * k, ry: 1.25 * k, segments: sides), y: base + height * u, offset: V3(0, 0, z - 0.45 * u))
        }
        let body = Prim.loft([0, 0.25, 0.5, 0.75, 0.86].map(ring), material: funnelBuff)
        let top = Prim.loft([0.86, 0.93, 1.0].map(ring), capEnd: true, material: funnelTop)
        return (body, top)
    }

    private func lifeboat(rings ns: Int, points np: Int) -> Surface {
        let rs: [[V3]] = (0..<ns).map { k in
            let s = -1 + 2 * Float(k) / Float(ns - 1)
            let f = sqrt(max(0, 1 - s * s))
            let a = max(0.03, 0.5 * pow(f, 0.7)), b = max(0.03, 0.4 * pow(f, 0.5))
            return (0..<np).map { j in
                let p = 2 * Float.pi * Float(j) / Float(np)
                return V3(a * cos(p), b * sin(p), s * 1.5)
            }
        }
        return Prim.loft(rs, capStart: true, capEnd: true, material: white)
    }

    private static func window(_ s: inout Surface, c: V3, n: V3, along: V3, up: V3, hA: Float, hU: Float) {
        var u = along, v = up, hu = hA, hv = hU
        if simd_dot(simd_cross(u, v), n) < 0 { swap(&u, &v); swap(&hu, &hv) }
        let a = s.add(c - u * hu - v * hv, n, V2(0, 0))
        let b = s.add(c + u * hu - v * hv, n, V2(1, 0))
        let d = s.add(c + u * hu + v * hv, n, V2(1, 1))
        let e = s.add(c - u * hu + v * hv, n, V2(0, 1))
        s.quad(a, b, d, e)
    }

    // MARK: Rig

    public func rig(seed: UInt64) -> Rig {
        var rig = Rig(name: Self.id, lods: 2, switchDistances: [120])
        let X = V3(1, 0, 0), Y = V3(0, 1, 0), Z = V3(0, 0, 1)

        // Drivers first so mimics resolve.
        _ = rig.part("list", pivot: .zero, joint: .hinge(axis: X, -1...1, duration: 6.0))
        _ = rig.part("trim", pivot: .zero, joint: .hinge(axis: X, 0...1, duration: 8.0))
        _ = rig.part("lights", pivot: .zero, joint: .hinge(axis: X, 0...1, duration: 1.5))
        _ = rig.part("boats", pivot: .zero, joint: .hinge(axis: X, 0...1, duration: 4.0))

        _ = rig.part("roll", pivot: .zero, joint: Joint(.revolute, axis: Z, range: -18...18, mimic: .init("list", ratio: 18)))
        _ = rig.part("pitch", parent: "roll", pivot: .zero, joint: Joint(.revolute, axis: X, range: 0...12, mimic: .init("trim", ratio: 12)))
        _ = rig.part("windows", parent: "pitch", pivot: .zero, joint: .fixed, options: 2)
        rig.optionLinks = [RigOptionLink(part: "windows", joint: "lights", thresholds: [0.5])]

        for side in [Float(1), -1] {
            for i in 0..<Self.boatCount {
                let z = -21 + Self.boatPitch * Float(i)
                let py = Self.boatDeckY + 0.42 + 2.2
                _ = rig.part(Self.boatPart(side, i), parent: "pitch", pivot: V3(side * Self.boatX, py, z),
                             joint: Joint(.revolute, axis: Z, range: -30...30, mimic: .init("boats", ratio: 25 * side)))
            }
        }

        for l in 0..<2 {
            var rng = Rng(s: seed &* 2654435761 &+ 71)
            let hi = l == 0

            // Hull.
            let h = hullSurfaces(stations: hi ? 64 : 32, low: hi ? 8 : 5, high: hi ? 6 : 4)
            rig.add(h.low, to: "pitch", lods: l...l)
            rig.add(h.high, to: "pitch", lods: l...l)
            rig.add(h.deck, to: "pitch", lods: l...l)

            // Superstructure.
            let boxes: [(V3, V3, MaterialKey)] = [
                (V3(0, 4.3, 1.0), V3(8.2, 2.6, 56), white),
                (V3(0, 6.8, 1.5), V3(7.8, 2.4, 51), white),
                (V3(0, 8.06, 1.5), V3(8.2, 0.12, 51), deck),
                (V3(0, 9.12, -1.0), V3(4.8, 2.0, 34), white),
                (V3(0, 9.22, 23.5), V3(7.0, 2.2, 5.0), white),
                (V3(0, 10.4, 23.5), V3(7.4, 0.12, 5.4), steel),
                (V3(4.45, 9.0, 23.5), V3(1.0, 1.2, 2.0), white),
                (V3(-4.45, 9.0, 23.5), V3(1.0, 1.2, 2.0), white),
                (V3(0, 3.35, 36.5), V3(2.2, 0.7, 3.0), white),
            ]
            for (c, size, m) in boxes {
                rig.add(Prim.roundedBox(size, radius: 0.06, bevelSegments: 1, material: m), Xform(translation: c), to: "pitch", lods: l...l)
            }

            // Funnels.
            for z in Self.funnelZ {
                let f = funnel(z: z, sides: hi ? 48 : 24)
                rig.add(f.body, to: "pitch", lods: l...l)
                rig.add(f.top, to: "pitch", lods: l...l)
            }

            // Masts: foremast and mainmast, raked aft, each with a crow's nest and a yard.
            for (bz, top, baseY) in [(Float(34), Float(17.4), Float(3.3)), (-34, 15.5, 3.2)] {
                let n = 6
                let path = (0..<n).map { k -> V3 in
                    let u = Float(k) / Float(n - 1)
                    return V3(0, baseY + (top - baseY) * u, bz - 1.4 * u)
                }
                let radii = (0..<n).map { 0.13 - 0.08 * Float($0) / Float(n - 1) }
                rig.add(Prim.tube(path, radii: radii, sides: hi ? 10 : 6, seamTile: 0.2, material: mastPaint), to: "pitch", lods: l...l)
                let nestY = baseY + (top - baseY) * 0.72
                rig.add(Prim.cylinder(radius: 0.26, height: 0.5, bevel: 0.02, segments: hi ? 12 : 8, bevelSegments: 1, material: mastPaint),
                        Xform(translation: V3(0, nestY, bz - 1.4 * 0.72)), to: "pitch", lods: l...l)
                let yardY = baseY + (top - baseY) * 0.85
                let yz = bz - 1.4 * 0.85
                rig.add(Prim.tube([V3(-1.5, yardY, yz), V3(1.5, yardY, yz)], radii: [0.04, 0.04], sides: 5, seamTile: 0.1, material: mastPaint),
                        to: "pitch", lods: l...l)
            }

            // Bow anchors in the hawse.
            for side in [Float(1), -1] {
                let y: Float = 1.4, z: Float = 36
                let x = Self.halfWidth(z, y) + 0.08
                rig.add(Prim.roundedBox(V3(0.18, 0.55, 0.35), radius: 0.03, bevelSegments: 1, material: steel),
                        Xform(translation: V3(side * x, y, z)), to: "pitch", lods: l...l)
            }

            // Gunwale rails.
            for side in [Float(1), -1] {
                let np = hi ? 15 : 8
                let path = (0..<np).map { k -> V3 in
                    let z = -40 + 80 * Float(k) / Float(np - 1)
                    let top = Self.deckY(z / Self.halfLength)
                    return V3(side * max(0.05, Self.halfWidth(z, top) - 0.06), top + 0.9, z)
                }
                rig.add(Prim.tube(path, radii: path.map { _ in 0.035 }, sides: hi ? 5 : 4, seamTile: 0.1, material: steel), to: "pitch", lods: l...l)
            }

            // Davit posts, lifeboats and slings.
            let boat = lifeboat(rings: hi ? 7 : 5, points: hi ? 12 : 8)
            for side in [Float(1), -1] {
                for i in 0..<Self.boatCount {
                    let z = -21 + Self.boatPitch * Float(i)
                    let x = side * Self.boatX
                    let by = Self.boatDeckY + 0.42
                    let py = by + 2.2
                    let part = Self.boatPart(side, i)
                    for dz: Float in [-0.9, 0.9] {
                        rig.add(Prim.tube([V3(x, Self.boatDeckY, z + dz), V3(x, py + 0.1, z + dz)], radii: [0.07, 0.07], sides: hi ? 6 : 4, seamTile: 0.1, material: steel),
                                to: "pitch", lods: l...l)
                        rig.add(Prim.tube([V3(x, by + 0.3, z + dz), V3(x, py, z + dz)], radii: [0.035, 0.035], sides: 4, seamTile: 0.1, material: steel),
                                to: part, lods: l...l)
                    }
                    rig.add(boat, Xform(translation: V3(x, by, z)), to: part, lods: l...l)
                }
            }

            // Portholes and windows. Every window goes to the dark surface (option 0); in option 1 each is lit or, about
            // one in ten, left dark.
            var dark = Surface(material: glassDark)
            var lit = Surface(material: glassLit)
            var off = Surface(material: glassDark)
            func put(_ c: V3, _ n: V3, _ along: V3, _ up: V3, _ hA: Float, _ hU: Float) {
                Self.window(&dark, c: c, n: n, along: along, up: up, hA: hA, hU: hU)
                if rng.f() < 0.1 { Self.window(&off, c: c, n: n, along: along, up: up, hA: hA, hU: hU) }
                else { Self.window(&lit, c: c, n: n, along: along, up: up, hA: hA, hU: hU) }
            }
            let pStep: Float = hi ? 1.3 : 2.6
            for side in [Float(1), -1] {
                let n = V3(side, 0, 0)
                for y: Float in [1.2, 1.95, 2.6] {
                    var z: Float = -34
                    while z <= 30 {
                        put(V3(side * (Self.halfWidth(z, y) + 0.015), y, z), n, Z, Y, 0.1, 0.1)
                        z += pStep
                    }
                }
                let wStep: Float = hi ? 1.1 : 2.2
                var z: Float = -25
                while z <= 27.5 { put(V3(side * 4.112, 4.3, z), n, Z, Y, 0.28, 0.3); z += wStep }
                z = -22.5
                while z <= 25 { put(V3(side * 3.912, 6.8, z), n, Z, Y, 0.28, 0.3); z += wStep }
                z = -16
                while z <= 14 { put(V3(side * 2.412, 9.1, z), n, Z, Y, 0.3, 0.3); z += wStep + 0.1 }
            }
            var bx: Float = -3
            while bx <= 3.01 { put(V3(bx, 9.3, 26.012), Z, X, Y, 0.3, 0.35); bx += 0.9 }
            dark.computeTangents(); lit.computeTangents(); off.computeTangents()
            rig.add(dark, to: "windows", option: 0, lods: l...l)
            rig.add(lit, to: "windows", option: 1, lods: l...l)
            rig.add(off, to: "windows", option: 1, lods: l...l)

            // Lamps (option 1 only).
            let lamp: (V3, MaterialKey) -> Void = { p, m in
                rig.add(Prim.superellipsoid(V3(0.22, 0.22, 0.22), exponent: 2, subdivisions: hi ? 2 : 1, material: m),
                        Xform(translation: p), to: "windows", option: 1, lods: l...l)
            }
            lamp(V3(-4.98, 9.1, 23.5), lampRed)
            lamp(V3(4.98, 9.1, 23.5), lampGreen)
            lamp(V3(0, 17.55, 32.6), lampWhite)
            lamp(V3(0, 15.65, -35.4), lampWhite)

            if l == 0 {
                let warm = V3(1.0, 0.72, 0.4)
                let spots: [(String, V3)] = [("bridge", V3(0, 9.4, 27.5)), ("promBow", V3(0, 6.0, 28.5)), ("promMid", V3(0, 6.0, 4)),
                                             ("promAft", V3(0, 6.0, -26)), ("boatDeck", V3(0, 11.0, -1))]
                for (name, p) in spots {
                    rig.lights.append(RigLight(name: name, part: "windows", option: 1, position: p, color: warm, intensity: 1200, attenuationRadius: 16))
                }
                rig.lights.append(RigLight(name: "navPort", part: "windows", option: 1, position: V3(-5.1, 9.1, 23.5), color: V3(1, 0.05, 0.04), intensity: 150, attenuationRadius: 6))
                rig.lights.append(RigLight(name: "navStarboard", part: "windows", option: 1, position: V3(5.1, 9.1, 23.5), color: V3(0.05, 1, 0.12), intensity: 150, attenuationRadius: 6))
            }
        }

        rig.states = [
            RigState("rest"),
            RigState("lit", ["lights": 1], options: ["windows": 1]),
            RigState("swerve", ["lights": 1, "list": -0.3], options: ["windows": 1]),
            RigState("scrape", ["lights": 1, "list": 0.35, "trim": 0.1], options: ["windows": 1]),
            RigState("boats-out", ["lights": 1, "list": 0.5, "trim": 0.25, "boats": 1], options: ["windows": 1]),
            RigState("sinking", ["list": 1, "trim": 1, "boats": 1]),
        ]
        rig.defaultState = "lit"
        return rig
    }

    private static func boatPart(_ side: Float, _ i: Int) -> String { "boat\(side > 0 ? "S" : "P")\(i)" }
}
