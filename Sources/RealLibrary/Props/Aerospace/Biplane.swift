import simd
import Foundation

/// Biplane, 9 m wingspan open-cockpit barnstormer: lofted fuselage (64 stations, 48 radial, cream tail and red nose), cambered fabric wings
/// with 64-point airfoil rings and rib relief, ailerons, tailplane with elevator, fin, cabane and interplane struts, rigging wires,
/// nine-cylinder radial engine in a red cowl, brass-trimmed two-blade wooden propeller, pilot with helmet, goggles and scarf,
/// steel landing gear on rubber tyres. Origin at the centre of gravity, nose +Z, up +Y, port = +X.
/// Joints: `prop` 0...1 (propeller turns 2160 degrees), `roll` -1...1 (ailerons deflect 25 degrees, +1 rolls to starboard: the -X aileron
/// rises and the +X aileron drops), `pitch` -1...1 (elevator deflects 25 degrees, +1 trailing edge up for nose up) and `smoke` 0...1
/// (exhaust pipes and their point light switch to emissive at 0.5).
public struct Biplane: RealArticulated {
    public static let id = "biplane"
    public static let summary = "9 m open-cockpit biplane: red and cream fabric wings with rib relief, struts and wires, radial engine, wooden propeller, pilot with scarf and joints prop, roll."
    public static let tags = ["prop", "vehicle", "aerospace", "aircraft", "vintage", "outdoor", "articulated", "centered-origin"]
    public static let budget = 15_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 38, elevation: 14, distance: 1.1, studio: true)

    /// Fuselage tail and wing fabric (cream).
    public var cream: MaterialKey = "metal.painted:EDE3C8"
    /// Fuselage nose, cowl, tail fin and elevator paint (red).
    public var red: MaterialKey = "metal.painted:B3201A"
    /// Wing fabric.
    public var wingFabric: MaterialKey = "fabric.canvas:F0E6CC"
    /// Aileron and tailplane fabric.
    public var tipFabric: MaterialKey = "fabric.canvas:B3231B"
    /// Cylinder heads, hub and trim.
    public var brass: MaterialKey = "metal.brass"
    /// Wires, gear, struts and axle.
    public var steel: MaterialKey = "metal.steel"
    /// Cylinder barrels.
    public var barrel: MaterialKey = "metal.aluminum-brushed"
    /// Propeller blades.
    public var wood: MaterialKey = "wood.mahogany"
    /// Cockpit coaming and jacket.
    public var leather: MaterialKey = "leather.black"
    /// Flying helmet.
    public var helmet: MaterialKey = "leather.tan"
    /// Tyres.
    public var tyre: MaterialKey = "rubber.truck-tire"
    /// Goggles and windscreen.
    public var glass: MaterialKey = "glass.tinted"
    /// Pilot face.
    public var skin: MaterialKey = "plastic.gloss:D9A07E"
    /// Scarf.
    public var scarf: MaterialKey = "fabric.nylon:F4F0E6"
    /// Exhaust pipes at rest.
    public var pipeCold: MaterialKey = "metal.iron"
    /// Exhaust pipes when `smoke` is 0.5 or more.
    public var pipeHot: MaterialKey = "emissive.warm"
    public init() {}

    // MARK: Layout
    private static let zTail: Float = -3.1, zNose: Float = 1.4
    private static let propZ: Float = 2.15
    private static let upper = Foil(halfSpan: 4.5, chord: 1.5, y0: 1.38, zLE: 0.55, thick: 0.12, camber: 0.035, dihedral: 0)
    private static let lower = Foil(halfSpan: 4.1, chord: 1.3, y0: -0.50, zLE: 0.20, thick: 0.12, camber: 0.03, dihedral: 0.03)
    private static let stab = Foil(halfSpan: 1.6, chord: 0.95, y0: 0.12, zLE: -2.05, thick: 0.07, camber: 0, dihedral: 0)
    private static let hinge: Float = 0.78      // aileron hinge, chord fraction
    private static let elevHinge: Float = 0.62  // elevator hinge, chord fraction
    private static let aileronDeg: Float = 25
    private static let elevatorDeg: Float = 25

    private struct Foil {
        var halfSpan: Float, chord: Float, y0: Float, zLE: Float, thick: Float, camber: Float, dihedral: Float
        func chordAt(_ a: Float) -> Float { chord * (1 - 0.12 * a * a) * (a >= 0.999 ? 0.9 : 1) }
        func hingePoint(_ xc: Float, span a: Float) -> V3 {
            let c = chordAt(a)
            return V3(0, y0 + dihedral * a * halfSpan + camber * 4 * xc * (1 - xc) * c, zLE - c * xc)
        }
    }

    private static func foilT(_ x: Float) -> Float { 5 * (0.2969 * sqrt(x) - 0.1260 * x - 0.3516 * x * x + 0.2843 * x * x * x - 0.1015 * x * x * x * x) }

    /// Closed airfoil rings at signed span fractions. `c0...c1At(a)` selects the chord band, `sag` scales the upper surface at rib gaps.
    private static func rings(_ f: Foil, stations: [Float], c0: Float, c1At: (Float) -> Float, n: Int, sag: Set<Int> = []) -> [[V3]] {
        let half = n / 2
        return stations.enumerated().map { (idx, s) -> [V3] in
            let a = abs(s)
            let c = f.chordAt(a)
            let tip = a >= 0.999
            let ts: Float = tip ? 0.4 : 1
            let upperScale: Float = sag.contains(idx) ? 0.88 : 1
            let c1 = c1At(a)
            let x = s * f.halfSpan
            let base = f.y0 + f.dihedral * a * f.halfSpan
            func pt(_ t: Float, upperSide: Bool) -> V3 {
                let xc = c0 + (c1 - c0) * (1 - cos(.pi * t)) / 2
                let yc = f.camber * 4 * xc * (1 - xc)
                let yt = f.thick * foilT(xc) * ts
                return V3(x, base + (yc + (upperSide ? yt * upperScale : -yt)) * c, f.zLE - c * xc)
            }
            var ring: [V3] = []
            for i in 0..<half { ring.append(pt((Float(i) + 0.5) / Float(half), upperSide: true)) }
            for i in (0..<half).reversed() { ring.append(pt((Float(i) + 0.5) / Float(half), upperSide: false)) }
            return ring
        }
    }

    // MARK: Fuselage profile
    private func halfW(_ u: Float) -> Float { 0.03 + 0.43 * pow(smoothstep(0, 0.62, u), 0.85) }
    private func halfH(_ u: Float) -> Float { 0.04 + 0.50 * pow(smoothstep(0, 0.55, u), 0.8) }
    private func centerY(_ u: Float) -> Float { 0.20 * (1 - smoothstep(0, 0.55, u)) }
    private func zAt(_ u: Float) -> Float { Self.zTail + u * (Self.zNose - Self.zTail) }
    private func fuseRing(_ u: Float, n: Int) -> [V3] {
        Shape2D.superellipse(2 * halfW(u), 2 * halfH(u), exponent: 2.4, segments: n).map { V3($0.x, $0.y + centerY(u), zAt(u)) }
    }

    /// Orients rings so the area normal follows the loft direction, then skins.
    private func loftSkin(_ rings: [[V3]], capStart: Bool = false, capEnd: Bool = false, _ m: MaterialKey) -> Surface {
        func area(_ r: [V3]) -> V3 { var a = V3(0, 0, 0); for i in 0..<r.count { a += simd_cross(r[i], r[(i + 1) % r.count]) }; return a }
        func centroid(_ r: [V3]) -> V3 { r.reduce(V3(0, 0, 0), +) / Float(r.count) }
        let dir = centroid(rings[rings.count - 1]) - centroid(rings[0])
        let fixed = simd_dot(area(rings[rings.count / 2]), dir) >= 0 ? rings : rings.map { Array($0.reversed()) }
        return Prim.loft(fixed, capStart: capStart, capEnd: capEnd, material: m)
    }

    private func strut(_ a: V3, _ b: V3, radius r: Float, sides: Int, _ m: MaterialKey) -> Surface {
        let mid = (a + b) / 2
        return Prim.tube([a, mid, b], radii: [r * 0.8, r, r * 0.8], sides: sides, seamTile: 0.1, material: m)
    }
    private func wire(_ a: V3, _ b: V3, _ m: MaterialKey) -> Surface {
        Prim.tube([a, b], radii: [0.008, 0.008], sides: 4, seamTile: 0.05, material: m, capEnd: false)
    }

    /// One propeller blade along +Y in the XZ plane (chord along X), twisted, tapered, at z = 0.
    private func blade(sides: Int) -> Surface {
        let radii: [Float] = [0.12, 0.30, 0.52, 0.76, 1.0, 1.2]
        let rs: [[V3]] = radii.map { r in
            let t = r / 1.2
            let a = 0.7 - 0.5 * t
            let chord: Float = 0.15 + 0.10 * sin(.pi * min(1, t * 1.15)) - 0.04 * t
            let thick: Float = 0.032 * (1 - 0.65 * t)
            return Shape2D.superellipse(chord, thick, exponent: 2, segments: sides).map {
                V3($0.x * cos(a) - $0.y * sin(a), r, $0.x * sin(a) + $0.y * cos(a))
            }
        }
        return loftSkin(rs, capEnd: true, wood)
    }

    // MARK: Rig
    public func rig(seed: UInt64) -> Rig {
        _ = seed
        var rig = Rig(name: Self.id, lods: 2, switchDistances: [40])
        let X = V3(1, 0, 0), Y = V3(0, 1, 0), Z = V3(0, 0, 1)
        let nStations = [64, 34], radial = [48, 24]
        let wingN = [64, 32], tailN = [20, 12]
        let sides: [Float] = [1, -1]
        let toZ = simd_quatf(degrees: 90, axis: X)   // lathe +Y -> +Z
        let upright = simd_quatf(degrees: 90, axis: Z) // torus and lathe axis -> X

        // Drivers first so mimics resolve.
        _ = rig.part("prop", pivot: .zero, joint: .hinge(axis: X, 0...1, duration: 1.2))
        _ = rig.part("roll", pivot: .zero, joint: .hinge(axis: X, -1...1, duration: 0.6))
        _ = rig.part("pitch", pivot: .zero, joint: .hinge(axis: X, -1...1, duration: 0.6))
        _ = rig.part("smoke", pivot: .zero, joint: .hinge(axis: X, 0...1, duration: 0.4))

        _ = rig.part("body", pivot: .zero, joint: .fixed)
        _ = rig.part("propSpin", parent: "body", pivot: V3(0, 0, Self.propZ), joint: Joint(.revolute, axis: Z, range: -2300...2300, mimic: .init("prop", ratio: 2160)))
        _ = rig.part("exhaust", parent: "body", pivot: .zero, joint: .fixed, options: 2)
        rig.optionLinks = [RigOptionLink(part: "exhaust", joint: "smoke", thresholds: [0.5])]
        let hUp = Self.upper.hingePoint(Self.hinge, span: 0.82)
        for (s, nm) in [(Float(1), "L"), (-1, "R")] {
            // +X aileron drops (negative angle about +X), -X aileron rises.
            _ = rig.part("ail\(nm)", parent: "body", pivot: V3(s * 0.82 * Self.upper.halfSpan, hUp.y, hUp.z),
                         joint: Joint(.revolute, axis: X, range: -30...30, mimic: .init("roll", ratio: -Self.aileronDeg * s)))
        }
        let hE = Self.stab.hingePoint(Self.elevHinge, span: 0)
        _ = rig.part("elevator", parent: "body", pivot: hE, joint: Joint(.revolute, axis: X, range: -30...30, mimic: .init("pitch", ratio: Self.elevatorDeg)))

        for l in 0..<2 {
            let ns = nStations[l], n = radial[l], wn = wingN[l], tn = tailN[l]

            // Fuselage: cream tail, red nose from u = 0.6.
            let us: [Float] = (0..<ns).map { Float($0) / Float(ns - 1) }
            let split = us.firstIndex { $0 >= 0.6 }!
            rig.add(loftSkin((0...split).map { fuseRing(us[$0], n: n) }, capStart: true, cream), to: "body", lods: l...l)
            rig.add(loftSkin((split..<ns).map { fuseRing(us[$0], n: n) }, capEnd: true, red), to: "body", lods: l...l)

            // Wings. Upper wing trailing edge is cut back outboard of the aileron root.
            let upStations: [Float] = [-1, -0.93, -0.70, -0.69, -0.4, 0, 0.4, 0.69, 0.70, 0.93, 1]
            let upRings = Self.rings(Self.upper, stations: upStations, c0: 0, c1At: { $0 >= 0.695 ? Self.hinge : 1 }, n: wn, sag: [4, 6])
            rig.add(loftSkin(upRings, capStart: true, capEnd: true, wingFabric), to: "body", lods: l...l)
            let loStations: [Float] = [-1, -0.7, -0.35, 0, 0.35, 0.7, 1]
            let loRings = Self.rings(Self.lower, stations: loStations, c0: 0, c1At: { _ in 1 }, n: wn, sag: [2, 4])
            rig.add(loftSkin(loRings, capStart: true, capEnd: true, wingFabric), to: "body", lods: l...l)

            // Ailerons: trailing band outboard, hinged at the cut line.
            for (s, nm) in [(Float(1), "L"), (-1, "R")] {
                let st: [Float] = [0.70, 0.815, 0.93].map { $0 * s }
                let ar = Self.rings(Self.upper, stations: st, c0: Self.hinge, c1At: { _ in 1 }, n: tailN[l], sag: [])
                rig.add(loftSkin(ar, capStart: true, capEnd: true, tipFabric), to: "ail\(nm)", lods: l...l)
            }

            // Tailplane and elevator.
            let tStations: [Float] = [-1, -0.5, 0, 0.5, 1]
            rig.add(loftSkin(Self.rings(Self.stab, stations: tStations, c0: 0, c1At: { _ in Self.elevHinge }, n: tn), capStart: true, capEnd: true, tipFabric), to: "body", lods: l...l)
            rig.add(loftSkin(Self.rings(Self.stab, stations: tStations, c0: Self.elevHinge, c1At: { _ in 1 }, n: tn), capStart: true, capEnd: true, red), to: "elevator", lods: l...l)

            // Fin.
            let finRings: [[V3]] = (0..<5).map { i in
                let t = Float(i) / 4, h = t * 1.1
                let chord = 0.9 - 0.45 * t, zc = -2.6 - 0.35 * t
                return Shape2D.superellipse(chord, 0.05 * (1 - 0.5 * t), exponent: 2, segments: [12, 8][l]).map { V3($0.y, 0.2 + h, zc + $0.x) }
            }
            rig.add(loftSkin(finRings, capEnd: true, red), to: "body", lods: l...l)

            // Cowl, crankcase, radial engine.
            let cowl: [V2] = [V2(0.50, 0), V2(0.52, 0.08), V2(0.52, 0.36), V2(0.49, 0.47), V2(0.44, 0.47), V2(0.44, 0.10)]
            rig.add(Prim.lathe(cowl, segments: [32, 20][l], seamTile: 0.5, material: red), Xform(translation: V3(0, 0, Self.zNose - 0.05), rotation: toZ), to: "body", lods: l...l)
            let crank: [V2] = [V2(0, 0), V2(0.20, 0), V2(0.22, 0.07), V2(0.20, 0.14), V2(0, 0.14)]
            rig.add(Prim.lathe(crank, segments: [24, 14][l], seamTile: 0.5, material: brass), Xform(translation: V3(0, 0, 1.88), rotation: toZ), to: "body", lods: l...l)
            let cyl: [V2] = [V2(0, 0.08), V2(0.06, 0.08), V2(0.06, 0.15), V2(0.085, 0.17), V2(0.06, 0.24), V2(0.09, 0.31), V2(0.07, 0.37), V2(0, 0.38)]
            let heads: [V2] = [V2(0, 0.30), V2(0.095, 0.30), V2(0.075, 0.38), V2(0, 0.39)]
            for k in 0..<9 {
                let q = simd_quatf(degrees: Float(k) * 40, axis: Z)
                rig.add(Prim.lathe(cyl, segments: [8, 6][l], seamTile: 0.5, material: barrel), Xform(translation: V3(0, 0, 1.95), rotation: q), to: "body", lods: l...l)
                if l == 0 {
                    rig.add(Prim.lathe(heads, segments: 8, seamTile: 0.5, material: brass), Xform(translation: V3(0, 0, 1.95), rotation: q), to: "body", lods: l...l)
                }
            }

            // Propeller: spinner, hub and two blades.
            let spinner: [V2] = [V2(0, -0.06), V2(0.15, -0.05), V2(0.17, 0.02), V2(0.13, 0.12), V2(0.06, 0.20), V2(0, 0.24)]
            rig.add(Prim.lathe(spinner, segments: [24, 14][l], seamTile: 0.5, material: brass), Xform(translation: V3(0, 0, 2.02), rotation: toZ), to: "propSpin", lods: l...l)
            let b = blade(sides: [12, 8][l])
            for k in 0..<2 {
                rig.add(b, Xform(translation: V3(0, 0, Self.propZ), rotation: simd_quatf(degrees: Float(k) * 180, axis: Z)), to: "propSpin", lods: l...l)
            }

            // Cockpit: coaming, windscreen, pilot.
            rig.add(Prim.torus(major: 0.30, minor: 0.04, segments: [16, 10][l], sides: 6, material: leather),
                    Xform(translation: V3(0, centerY(0.6) + halfH(0.6) - 0.02, -0.38), scale: V3(1.0, 1, 1.5)), to: "body", lods: l...l)
            rig.add(Prim.superellipsoid(V3(0.5, 0.22, 0.04), exponent: 4, subdivisions: [3, 2][l], material: glass),
                    Xform(translation: V3(0, 0.66, 0.12), rotation: simd_quatf(degrees: -28, axis: X)), to: "body", lods: l...l)
            rig.add(Prim.superellipsoid(V3(0.44, 0.50, 0.32), exponent: 2, subdivisions: [4, 3][l], material: leather), Xform(translation: V3(0, 0.55, -0.38)), to: "body", lods: l...l)
            rig.add(Prim.superellipsoid(V3(0.22, 0.26, 0.24), exponent: 2, subdivisions: [4, 3][l], material: skin), Xform(translation: V3(0, 0.95, -0.36)), to: "body", lods: l...l)
            rig.add(Prim.superellipsoid(V3(0.26, 0.24, 0.28), exponent: 2, subdivisions: [3, 2][l], material: helmet), Xform(translation: V3(0, 1.00, -0.40)), to: "body", lods: l...l)
            for s in sides {
                rig.add(Prim.superellipsoid(V3(0.075, 0.07, 0.04), exponent: 2, subdivisions: [2, 1][l], material: glass), Xform(translation: V3(s * 0.052, 0.975, -0.24)), to: "body", lods: l...l)
            }
            rig.add(Prim.tube([V3(0, 0.82, -0.44), V3(0, 0.80, -0.62), V3(0.06, 0.85, -0.85), V3(-0.02, 0.88, -1.08), V3(0.08, 0.90, -1.30)],
                              radii: [0.07, 0.06, 0.05, 0.045, 0.03], sides: [6, 4][l], seamTile: 0.1, material: scarf, capEnd: true), to: "body", lods: l...l)

            // Struts: 4 interplane (two per side), 4 cabane.
            for s in sides {
                rig.add(strut(V3(s * 2.2, -0.36, -0.12), V3(s * 2.2, 1.30, 0.185), radius: 0.04, sides: 8, steel), to: "body", lods: l...l)
                rig.add(strut(V3(s * 2.2, -0.36, -0.70), V3(s * 2.2, 1.30, -0.47), radius: 0.04, sides: 8, steel), to: "body", lods: l...l)
                rig.add(strut(V3(s * 0.32, 0.42, 0.30), V3(s * 0.60, 1.30, 0.18), radius: 0.035, sides: 8, steel), to: "body", lods: l...l)
                rig.add(strut(V3(s * 0.32, 0.40, -0.40), V3(s * 0.60, 1.30, -0.52), radius: 0.035, sides: 8, steel), to: "body", lods: l...l)
                // Rigging wires: bay cross, flying wire, landing wire.
                rig.add(wire(V3(s * 2.2, -0.36, -0.12), V3(s * 2.2, 1.30, -0.47), steel), to: "body", lods: l...l)
                rig.add(wire(V3(s * 2.2, -0.36, -0.70), V3(s * 2.2, 1.30, 0.185), steel), to: "body", lods: l...l)
                rig.add(wire(V3(s * 0.60, 1.28, 0.18), V3(s * 2.2, -0.34, -0.12), steel), to: "body", lods: l...l)
                rig.add(wire(V3(s * 0.30, -0.40, 0.20), V3(s * 2.2, 1.28, 0.185), steel), to: "body", lods: l...l)
            }

            // Landing gear: V struts, axle, tyres, hubs, tail skid.
            for s in sides {
                rig.add(strut(V3(s * 0.28, -0.45, 0.70), V3(s * 0.72, -1.15, 0.78), radius: 0.035, sides: 8, steel), to: "body", lods: l...l)
                rig.add(strut(V3(s * 0.28, -0.45, 0.35), V3(s * 0.72, -1.15, 0.78), radius: 0.035, sides: 8, steel), to: "body", lods: l...l)
                rig.add(Prim.torus(major: 0.27, minor: 0.10, segments: [32, 20][l], sides: [8, 6][l], material: tyre),
                        Xform(translation: V3(s * 0.72, -1.15, 0.78), rotation: upright), to: "body", lods: l...l)
                let hub: [V2] = [V2(0, -0.07), V2(0.20, -0.07), V2(0.20, 0.07), V2(0, 0.07)]
                rig.add(Prim.lathe(hub, segments: [16, 10][l], seamTile: 0.5, material: barrel),
                        Xform(translation: V3(s * 0.72, -1.15, 0.78), rotation: upright), to: "body", lods: l...l)
            }
            rig.add(Prim.tube([V3(-0.72, -1.15, 0.78), V3(0.72, -1.15, 0.78)], radii: [0.03, 0.03], sides: 8, seamTile: 0.1, material: steel, capEnd: false), to: "body", lods: l...l)
            rig.add(Prim.tube([V3(0, -0.28, -2.70), V3(0, -0.50, -3.0)], radii: [0.03, 0.025], sides: 6, seamTile: 0.1, material: steel), to: "body", lods: l...l)

            // Exhaust pipes, cold and hot variants.
            for s in sides {
                let path = [V3(s * 0.30, -0.13, 1.95), V3(s * 0.52, -0.20, 1.40), V3(s * 0.56, -0.22, 0.70), V3(s * 0.55, -0.20, 0.10)]
                let radii: [Float] = [0.045, 0.045, 0.045, 0.045]
                rig.add(Prim.tube(path, radii: radii, sides: [8, 6][l], seamTile: 0.1, material: pipeCold), to: "exhaust", option: 0, lods: l...l)
                rig.add(Prim.tube(path, radii: radii, sides: [8, 6][l], seamTile: 0.1, material: pipeHot), to: "exhaust", option: 1, lods: l...l)
            }
            if l == 0 {
                rig.lights.append(RigLight(name: "pipes", part: "exhaust", option: 1, position: V3(0, -0.25, 0.9),
                                           direction: V3(0, -1, 0), color: V3(1.0, 0.45, 0.12), intensity: 300, attenuationRadius: 5))
            }
        }

        rig.states = [
            RigState("rest"),
            RigState("cruise", ["prop": 0.5]),
            RigState("bank-right", ["prop": 0.5, "roll": 1]),
            RigState("bank-left", ["prop": 0.5, "roll": -1]),
            RigState("climb", ["prop": 0.5, "pitch": 1]),
            RigState("dive", ["prop": 0.5, "pitch": -1]),
            RigState("smoking", ["prop": 0.5, "smoke": 1], options: ["exhaust": 1]),
        ]
        rig.defaultState = "cruise"
        return rig
    }
}
