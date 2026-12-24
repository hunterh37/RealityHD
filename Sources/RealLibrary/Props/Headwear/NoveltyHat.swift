import simd

public enum NoveltyHatKind: Int, CaseIterable {
    case duck, cheese, sombrero, party, hardHat, flowerPot, watermelon, santa, bucket, bowler, catEars, egg, burger
}

public struct NoveltyHat: RealAsset {
    public static let id = "novelty-hat"
    public static let summary = "Novelty hats: rubber duck, cheesehead, sombrero, burger and more."
    public static let tags = ["prop", "headwear", "worn"]
    public static let budget = 20000
    public static let author = "hunter"

    public var kind: NoveltyHatKind = .duck
    /// Main part tint (RRGGBB).
    public var tint: UInt32 = 0xF2F2F2
    public init() {}
    public init(_ kind: NoveltyHatKind, tint: UInt32) { self.kind = kind; self.tint = tint }

    private var hex: String { String(format: "%06X", tint & 0xFFFFFF) }

    public func build(seed: UInt64) -> LODModel {
        var m = Model(name: Self.id)
        switch kind {
        case .duck: duck(&m)
        case .cheese: cheese(&m, seed: seed)
        case .sombrero: sombrero(&m)
        case .party: party(&m)
        case .hardHat: hardHat(&m)
        case .flowerPot: flowerPot(&m)
        case .watermelon: watermelon(&m, seed: seed)
        case .santa: santa(&m)
        case .bucket: bucket(&m)
        case .bowler: bowler(&m)
        case .catEars: catEars(&m)
        case .egg: egg(&m, seed: seed)
        case .burger: burger(&m, seed: seed)
        }
        return LODModel(levels: [m], switchDistances: [])
    }

    // MARK: Helpers

    private func ball(_ size: V3, at p: V3, material: MaterialKey, exponent: Float = 2, subdivisions: Int = 8, tilt: simd_quatf = .identity, into m: inout Model) {
        m.add(Prim.superellipsoid(size, exponent: exponent, subdivisions: subdivisions, material: material),
              Xform(translation: p, rotation: tilt))
    }

    /// Quarter-ellipse dome profile from the rim (radius `r`, height `base`) up to the axis.
    private func dome(r: Float, h: Float, base: Float, steps: Int = 14) -> [V2] {
        (0...steps).map { k in
            let t = Float(k) / Float(steps) * .pi / 2
            return V2(max(0, r * cos(t)), base + h * sin(t))
        }
    }

    // MARK: Hats

    private func duck(_ m: inout Model) {
        let body: MaterialKey = "plastic.gloss:\(hex)", beak: MaterialKey = "plastic.gloss:FF7A12", eye: MaterialKey = "plastic.black"
        ball(V3(0.15, 0.1, 0.19), at: V3(0, 0.035, 0.01), material: body, subdivisions: 10, into: &m)
        ball(V3(0.075, 0.075, 0.075), at: V3(0, 0.115, -0.05), material: body, subdivisions: 9, into: &m)
        ball(V3(0.04, 0.02, 0.05), at: V3(0, 0.1, -0.103), material: beak, exponent: 2.6, subdivisions: 6, into: &m)
        ball(V3(0.03, 0.05, 0.06), at: V3(0, 0.075, 0.1), material: body, subdivisions: 6, tilt: simd_quatf(angle: -0.7, axis: V3(1, 0, 0)), into: &m)
        for s: Float in [-1, 1] {
            ball(V3(0.012, 0.012, 0.012), at: V3(s * 0.027, 0.128, -0.078), material: eye, subdivisions: 4, into: &m)
            ball(V3(0.03, 0.06, 0.1), at: V3(s * 0.073, 0.055, 0.03), material: body, subdivisions: 6, tilt: simd_quatf(angle: s * -0.25, axis: V3(0, 0, 1)), into: &m)
        }
    }

    private func cheese(_ m: inout Model, seed: UInt64) {
        let skin: MaterialKey = "plastic.matte:F4C430", hole: MaterialKey = "plastic.matte:C99A1A"
        let radius: Float = 0.2, sweep: Float = 0.95, y: Float = 0.03, h: Float = 0.15, zApex: Float = 0.1
        // Thin at the apex, thick at the rind.
        func wedge(_ p: V3) -> V3 {
            let t = p.z + 0.5, phi = p.x * sweep * 2
            return V3(sin(phi) * t * radius, y + p.y * (0.35 + 0.65 * t), zApex - cos(phi) * t * radius)
        }
        var s = Prim.superellipsoid(V3(1, h, 1), exponent: 8, subdivisions: 16, material: skin)
        s.deform(wedge)
        m.add(s)
        var rng = RealCore.SeededRNG(seed: seed)
        // Holes: flattened dark ellipsoids on the top face and the curved front.
        for _ in 0..<7 {
            let t = rng.float(0.3...0.8), phi = rng.float(-0.55...0.55), r = rng.float(0.011...0.022)
            let top = wedge(V3(phi / (sweep * 2), h / 2, t - 0.5))
            ball(V3(r * 2, 0.007, r * 2), at: top, material: hole, subdivisions: 4, into: &m)
        }
        for k in 0..<4 {
            let phi = (Float(k) - 1.5) * 0.3 + rng.float(-0.05...0.05), r = rng.float(0.012...0.02)
            let front = wedge(V3(phi / (sweep * 2), rng.float(-0.03...0.03), 0.5))
            let n = simd_normalize(V3(sin(phi), 0, -cos(phi)))
            ball(V3(r * 2, r * 2, 0.008), at: front, material: hole, subdivisions: 4, tilt: simd_quatf(from: V3(0, 0, 1), to: n), into: &m)
        }
    }

    private func sombrero(_ m: inout Model) {
        let felt: MaterialKey = "wicker.willow:\(hex)", gold: MaterialKey = "metal.gold", band: MaterialKey = "fabric.canvas:B3262E"
        let brim: [V2] = [V2(0.1, -0.05), V2(0.19, -0.058), V2(0.27, -0.048), V2(0.318, -0.022), V2(0.326, -0.012), V2(0.318, -0.01),
                          V2(0.27, -0.036), V2(0.19, -0.046), V2(0.105, -0.036)]
        m.add(Prim.lathe(brim, segments: 56, seamTile: 0.05, material: felt))
        m.add(Prim.lathe([V2(0.102, -0.04), V2(0.098, 0.0), V2(0.084, 0.06), V2(0.06, 0.108), V2(0.034, 0.126), V2(0, 0.13)],
                         segments: 40, seamTile: 0.05, material: felt))
        m.add(Prim.lathe([V2(0.1, 0.0), V2(0.103, 0.0), V2(0.103, 0.02), V2(0.1, 0.02)], segments: 40, seamTile: 0.05, material: band))
        m.add(Prim.torus(major: 0.322, minor: 0.0045, segments: 72, sides: 6, material: gold), Xform(translation: V3(0, -0.011, 0)))
        for k in 0..<12 {
            let a = Float(k) / 12 * 2 * .pi
            ball(V3(0.014, 0.014, 0.014), at: V3(sin(a) * 0.104, 0.01, cos(a) * 0.104), material: gold, subdivisions: 3, into: &m)
        }
    }

    private func party(_ m: inout Model) {
        let paper: MaterialKey = "plastic.gloss:\(hex)", stripe: MaterialKey = "plastic.gloss:FFFFFF"
        func r(_ y: Float) -> Float { 0.092 * (1 - (y + 0.03) / 0.235) }
        m.add(Prim.lathe([V2(0, -0.03), V2(0.092, -0.03), V2(0.0, 0.205)], segments: 40, seamTile: 0.08, material: paper))
        for y: Float in [0.01, 0.06, 0.11] {
            m.add(Prim.torus(major: r(y) + 0.0008, minor: 0.005, segments: 40, sides: 6, material: stripe), Xform(translation: V3(0, y, 0)))
        }
        ball(V3(0.056, 0.056, 0.056), at: V3(0, 0.215, 0), material: "plastic.matte:F5F5F0", subdivisions: 8, into: &m)
        m.add(Prim.torus(major: 0.091, minor: 0.0018, segments: 40, sides: 4, material: "plastic.white"), Xform(translation: V3(0, -0.03, 0)))
    }

    private func hardHat(_ m: inout Model) {
        let shell: MaterialKey = "plastic.hardhat:\(hex)"
        m.add(Prim.lathe(dome(r: 0.118, h: 0.135, base: -0.05, steps: 16), segments: 48, seamTile: 0.1, material: shell))
        m.add(Prim.lathe([V2(0.128, -0.055), V2(0.128, -0.04), V2(0.118, -0.035), V2(0.118, -0.05)], segments: 48, seamTile: 0.1, material: shell))
        var visor = Prim.superellipsoid(V3(0.24, 0.012, 0.11), exponent: 3.5, subdivisions: 8, material: shell)
        visor.deform { p in V3(p.x, p.y - 0.012 * p.z * p.z * 40, p.z) }
        m.add(visor, Xform(translation: V3(0, -0.045, -0.105), rotation: simd_quatf(angle: -0.08, axis: V3(1, 0, 0))))
        for x: Float in [-0.036, 0, 0.036] {
            let rho = (1 - (x / 0.118) * (x / 0.118)).squareRoot()
            let path = (0...12).map { k -> V3 in
                let t = 0.12 + Float(k) / 12 * (.pi - 0.24)
                return V3(x, -0.05 + 0.139 * rho * sin(t), -0.121 * rho * cos(t))
            }
            m.add(Prim.tube(path, radii: path.map { _ in 0.0055 }, sides: 6, seamTile: 0.03, material: shell))
        }
    }

    private func flowerPot(_ m: inout Model) {
        let clay: MaterialKey = "ceramic.terracotta:\(hex)"
        m.add(Prim.lathe([V2(0, -0.04), V2(0.075, -0.04), V2(0.088, 0.0), V2(0.105, 0.07), V2(0.118, 0.072), V2(0.118, 0.1), V2(0.108, 0.1), V2(0.102, 0.082)],
                         segments: 44, seamTile: 0.08, material: clay))
        m.add(Prim.lathe([V2(0.102, 0.09), V2(0.0, 0.092)], segments: 36, seamTile: 0.08, material: "soil.potting"))
        let stem = catmull([V3(0, 0.09, 0), V3(0, 0.15, 0.004), V3(0.006, 0.2, -0.006)], per: 4)
        m.add(Prim.tube(stem, radii: stem.map { _ in 0.005 }, sides: 6, seamTile: 0.03, material: "plant.stem"))
        for k in 0..<6 {
            let a = Float(k) / 6 * 2 * .pi + 0.4
            let dir = V3(sin(a), 0, cos(a))
            let rot = simd_quatf(angle: a, axis: V3(0, 1, 0)) * simd_quatf(angle: -0.4, axis: V3(1, 0, 0))
            ball(V3(0.06, 0.004, 0.13), at: V3(0, 0.185, 0) + dir * 0.06, material: "leaf.hosta", exponent: 2, subdivisions: 6, tilt: rot, into: &m)
        }
    }

    private func watermelon(_ m: inout Model, seed: UInt64) {
        let rind: MaterialKey = "plastic.gloss:2F7D32", dark: MaterialKey = "plastic.gloss:1B4D20", pith: MaterialKey = "plastic.matte:EFF5DA"
        let flesh: MaterialKey = "plastic.gloss:E8384F", seedMat: MaterialKey = "plastic.black"
        let R: Float = 0.13, c: Float = 0.055
        let bowl = (0...16).map { k -> V2 in let t = Float(k) / 16 * .pi / 2; return V2(R * sin(t), c - R * cos(t)) }
        m.add(Prim.lathe(bowl, segments: 48, seamTile: 0.1, material: rind))
        for k in 0..<8 {
            let a = Float(k) / 8 * 2 * .pi
            let path = (1...14).map { j -> V3 in
                let t = Float(j) / 15 * .pi / 2
                let rr = (R + 0.0015) * sin(t) , y = c - (R + 0.0015) * cos(t)
                return V3(sin(a + 0.1 * sin(t * 3)) * rr, y, cos(a + 0.1 * sin(t * 3)) * rr)
            }
            m.add(Prim.tube(path, radii: path.indices.map { (i: Int) -> Float in 0.0045 * (1 - 0.3 * Float(i) / 14) + 0.001 * sin(Float(i)) }, sides: 5, seamTile: 0.03, material: dark))
        }
        m.add(Prim.lathe([V2(R, c), V2(R - 0.014, c)], segments: 48, seamTile: 0.1, material: pith))
        m.add(Prim.lathe([V2(R - 0.014, c), V2(0, c - 0.004)], segments: 48, seamTile: 0.1, material: flesh))
        var rng = RealCore.SeededRNG(seed: seed)
        for k in 0..<14 {
            let a = Float(k) / 14 * 2 * .pi + rng.float(-0.2...0.2)
            let rr = k < 9 ? rng.float(0.07...0.1) : rng.float(0.02...0.05)
            ball(V3(0.01, 0.003, 0.018), at: V3(sin(a) * rr, c + 0.001, cos(a) * rr), material: seedMat, subdivisions: 3,
                 tilt: simd_quatf(angle: a, axis: V3(0, 1, 0)), into: &m)
        }
    }

    private func santa(_ m: inout Model) {
        let cloth: MaterialKey = "fabric.wool:\(hex)", fur: MaterialKey = "plastic.matte:F5F5F0"
        let path = catmull([V3(0, -0.03, 0.005), V3(0, 0.07, 0.01), V3(0, 0.14, 0.045), V3(0, 0.16, 0.11), V3(0, 0.12, 0.17)], per: 6)
        let radii = path.indices.map { i -> Float in 0.1 * pow(1 - Float(i) / Float(path.count - 1), 0.8) + 0.014 }
        m.add(Prim.tube(path, radii: radii, sides: 28, seamTile: 0.06, material: cloth))
        m.add(Prim.torus(major: 0.098, minor: 0.021, segments: 40, sides: 10, material: fur), Xform(translation: V3(0, -0.03, 0.004)))
        ball(V3(0.058, 0.058, 0.058), at: path[path.count - 1] + V3(0, -0.02, 0.004), material: fur, subdivisions: 8, into: &m)
    }

    private func bucket(_ m: inout Model) {
        let cotton: MaterialKey = "fabric.canvas:\(hex)", thread: MaterialKey = "thread.white"
        let loop: [V2] = [V2(0.105, -0.045), V2(0.16, -0.062), V2(0.215, -0.092), V2(0.219, -0.087), V2(0.16, -0.056), V2(0.113, -0.032),
                          V2(0.109, 0.02), V2(0.1, 0.05), V2(0.082, 0.066), V2(0, 0.068)]
        m.add(Prim.lathe(loop, segments: 56, seamTile: 0.05, material: cotton))
        for r: Float in [0.17, 0.188, 0.205] {
            let y = -0.062 - (r - 0.16) * 0.67 + 0.0015
            m.add(Prim.torus(major: r, minor: 0.0011, segments: 72, sides: 4, material: thread), Xform(translation: V3(0, y, 0)))
        }
        for k in 0..<6 {
            let a = Float(k) / 6 * 2 * .pi
            m.add(Prim.torus(major: 0.0035, minor: 0.0012, segments: 8, sides: 4, material: "metal.steel"),
                  Xform(translation: V3(sin(a) * 0.108, 0.003, cos(a) * 0.108), rotation: simd_quatf(angle: a, axis: V3(0, 1, 0)) * simd_quatf(angle: .pi / 2, axis: V3(1, 0, 0))))
        }
    }

    private func bowler(_ m: inout Model) {
        let felt: MaterialKey = "fabric.wool:\(hex)", ribbon: MaterialKey = "leather.black"
        let brim: [V2] = [V2(0.1, -0.045), V2(0.14, -0.05), V2(0.165, -0.04), V2(0.17, -0.03), V2(0.164, -0.028), V2(0.14, -0.04), V2(0.107, -0.034)]
        m.add(Prim.lathe(brim, segments: 48, seamTile: 0.05, material: felt))
        m.add(Prim.lathe(dome(r: 0.108, h: 0.12, base: -0.04, steps: 16), segments: 44, seamTile: 0.05, material: felt))
        m.add(Prim.lathe([V2(0.1, -0.012), V2(0.112, -0.012), V2(0.112, 0.016), V2(0.108, 0.016)], segments: 44, seamTile: 0.05, material: ribbon))
        m.add(Prim.torus(major: 0.112, minor: 0.003, segments: 44, sides: 6, material: ribbon), Xform(translation: V3(0, 0.016, 0)))
    }

    private func catEars(_ m: inout Model) {
        let fur: MaterialKey = "fabric.wool:\(hex)", inner: MaterialKey = "fabric.wool:F2A0B8"
        let path = stride(from: Float(-88), through: 88, by: 8).map { d -> V3 in
            let a = d * .pi / 180
            return V3(sin(a) * 0.112, cos(a) * 0.1 - 0.012, -0.004)
        }
        m.add(Prim.tube(path, radii: path.map { _ in 0.0065 }, sides: 8, seamTile: 0.03, material: fur))
        for s: Float in [-1, 1] {
            let tilt = simd_quatf(angle: s * -0.42, axis: V3(0, 0, 1))
            m.add(Prim.lathe([V2(0.034, 0), V2(0, 0.075)], segments: 4, seamTile: 0.05, material: fur),
                  Xform(translation: V3(s * 0.066, 0.075, 0.004), rotation: tilt * simd_quatf(angle: .pi / 4, axis: V3(0, 1, 0)), scale: V3(1, 1, 0.45)))
            m.add(Prim.lathe([V2(0.022, 0), V2(0, 0.056)], segments: 4, seamTile: 0.05, material: inner),
                  Xform(translation: V3(s * 0.066, 0.078, -0.006), rotation: tilt * simd_quatf(angle: .pi / 4, axis: V3(0, 1, 0)), scale: V3(1, 1, 0.45)))
        }
    }

    private func egg(_ m: inout Model, seed: UInt64) {
        let white: MaterialKey = "plastic.gloss:\(hex)", yolk: MaterialKey = "plastic.gloss:FFA800"
        var s = Prim.superellipsoid(V3(0.27, 0.022, 0.25), exponent: 2.6, subdivisions: 12, material: white)
        var rng = RealCore.SeededRNG(seed: seed)
        let ph = (rng.float(0...6), rng.float(0...6), rng.float(0...6))
        s.deform { p in
            let a: Float = atan2(p.z, p.x)
            let w1: Float = 0.12 * sin(a * 3 + ph.0)
            let w2: Float = 0.07 * sin(a * 5 + ph.1)
            let w3: Float = 0.04 * sin(a * 2 + ph.2)
            let r: Float = 1 + w1 + w2 + w3
            return V3(p.x * r, p.y, p.z * r)
        }
        m.add(s, Xform(translation: V3(0, 0.0, 0.0)))
        ball(V3(0.09, 0.062, 0.09), at: V3(0, 0.014, -0.012), material: yolk, subdivisions: 9, into: &m)
        ball(V3(0.02, 0.012, 0.012), at: V3(-0.016, 0.043, -0.03), material: "plastic.white", subdivisions: 3, into: &m)
    }

    private func burger(_ m: inout Model, seed: UInt64) {
        let bun: MaterialKey = "plastic.matte:\(hex == "F2F2F2" ? "D8963F" : hex)", patty: MaterialKey = "plastic.matte:4A2A18"
        let cheeseM: MaterialKey = "plastic.matte:F7B500", leaf: MaterialKey = "leaf.plain", tomato: MaterialKey = "plastic.gloss:D8342B"
        m.add(Prim.lathe(dome(r: 0.12, h: 0.085, base: 0.06, steps: 14), segments: 44, seamTile: 0.08, material: bun))
        m.add(Prim.lathe([V2(0.12, 0.06), V2(0.0, 0.058)], segments: 44, seamTile: 0.08, material: bun))
        var rng = RealCore.SeededRNG(seed: seed)
        for _ in 0..<26 {
            let a = rng.float(0...(2 * .pi)), t = rng.float(0.1...1.2)
            let rr = 0.12 * cos(t) * 1.002, y = 0.06 + 0.085 * sin(t) + 0.001
            ball(V3(0.014, 0.006, 0.009), at: V3(sin(a) * rr, y, cos(a) * rr), material: "plastic.matte:F1E3B0", subdivisions: 3,
                 tilt: simd_quatf(angle: a, axis: V3(0, 1, 0)) * simd_quatf(angle: -(.pi / 2 - t), axis: V3(1, 0, 0)), into: &m)
        }
        // Lettuce frill, tomato, cheese, patty, bottom bun.
        let frill = (0..<64).map { k -> V3 in let a = Float(k) / 64 * 2 * .pi; return V3(sin(a) * (0.128 + 0.008 * sin(a * 9)), 0.04 + 0.006 * sin(a * 13), cos(a) * (0.128 + 0.008 * sin(a * 9))) }
        m.add(Prim.sweep(Shape2D.circle(0.012, ry: 0.004, segments: 8), along: frill, closedPath: true, material: leaf))
        m.add(Prim.cylinder(radius: 0.112, height: 0.01, bevel: 0.003, segments: 36, material: tomato), Xform(translation: V3(0, 0.026, 0)))
        m.add(Prim.superellipsoid(V3(0.2, 0.006, 0.2), exponent: 8, subdivisions: 6, material: cheeseM),
              Xform(translation: V3(0, 0.02, 0), rotation: simd_quatf(angle: .pi / 4, axis: V3(0, 1, 0))))
        m.add(Prim.cylinder(radius: 0.118, height: 0.024, bevel: 0.008, segments: 36, material: patty), Xform(translation: V3(0, -0.006, 0)))
        m.add(Prim.lathe([V2(0, -0.04), V2(0.09, -0.04), V2(0.112, -0.03), V2(0.12, -0.016), V2(0.118, -0.006), V2(0, -0.006)],
                         segments: 36, seamTile: 0.08, material: bun))
        m = m.transformed(Xform(translation: V3(0, 0.02, 0)))
    }
}
