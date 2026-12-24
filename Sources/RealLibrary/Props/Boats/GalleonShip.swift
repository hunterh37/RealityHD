import simd
import Foundation

/// 17th century galleon, 24 m hull plus bowsprit (about 29.5 m overall, 31 m to the truck): planked hull with tumblehome,
/// three wales and open gunports with cannons, main deck with bulwarks, stern cabin with transom windows, forecastle,
/// three masts with tops, billowed set sails, furled topgallants, ratlines, stays, bowsprit, gilded figurehead and brass
/// lanterns with emissive glass. Keel at y = 0, waterline at `waterline`, bow toward +Z. 2 LODs.
public struct GalleonShip: RealAsset {
    public static let id = "galleon-ship"
    public static let summary = "17th century galleon: planked hull with gunports and cannons, three masts, canvas sails, rigging, stern cabin, gilded figurehead, brass lanterns."
    public static let tags = ["prop", "vehicle", "boat", "harbor", "wood"]
    public static let budget = 22_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 35, elevation: 12, distance: 1.25)

    /// Maximum beam in meters.
    public var beam: Float = 8
    /// Height of the amidships rail above the keel in meters.
    public var railHeight: Float = 8
    /// Waterline height above the keel in meters (the hull sits this deep in the water).
    public var waterline: Float = 2.4
    /// Hull planking.
    public var hullWood: MaterialKey = "wood.pine:FFF1D6"
    /// Wales, castles and trim.
    public var trimWood: MaterialKey = "wood.mahogany"
    /// Deck planking.
    public var deckWood: MaterialKey = "wood.oak"
    /// Masts and yards.
    public var sparWood: MaterialKey = "wood.pole-pine"
    /// Sail cloth, tinted sRGB hex through the key.
    public var sailCloth: MaterialKey = "fabric.canvas:D8CCAF"
    /// Tarred rigging.
    public var rope: MaterialKey = "fabric.burlap:3A2F22"
    /// Cannon iron.
    public var iron: MaterialKey = "metal.cast-iron"
    /// Lantern frame and window trim.
    public var brass: MaterialKey = "metal.brass-aged"
    /// Lantern glass.
    public var lanternGlow: MaterialKey = "emissive.warm"
    /// Figurehead gilding.
    public var gilding: MaterialKey = "metal.gold-leaf"
    public init() {}

    // MARK: hull sections (t = -1 stern ... +1 bow, v = 0 keel ... 1 rail)

    private static let baseVs: [Float] = [0, 0.06, 0.13, 0.21, 0.29, 0.36, 0.40, 0.43, 0.4625, 0.5, 0.55, 0.59, 0.625, 0.675, 0.72, 0.7625, 0.80, 0.84, 0.90, 0.96, 1.0]
    /// Section rows: the authored rows plus a midpoint between each pair for smoother curvature.
    private static let vs: [Float] = {
        var o: [Float] = []
        for i in 0..<(baseVs.count - 1) { o.append(baseVs[i]); o.append((baseVs[i] + baseVs[i + 1]) / 2) }
        o.append(baseVs[baseVs.count - 1]); return o
    }()
    private static let waleRows: Set<Float> = [0.40, 0.43, 0.59, 0.625, 0.80, 0.84]
    private static let lowerPorts: [Float] = [-5, -2.5, 0, 2.5, 5]
    private static let upperPorts: [Float] = [-3.75, -1.25, 1.25, 3.75]
    private static let portHalf: Float = 0.375

    private func top(_ t: Float) -> Float { railHeight + 1.3 * pow(max(0, t), 3) + 3.2 * pow(max(0, -t), 2.2) }
    private func keel(_ t: Float) -> Float { 1.1 * pow(max(0, (t - 0.6) / 0.4), 2) + 0.9 * pow(max(0, (-t - 0.6) / 0.4), 2) }
    private func halfBeam(_ t: Float) -> Float {
        if t >= 0 { return beam / 2 * pow(max(0.0001, 1 - pow(t, 2.4)), 0.75) }
        return beam / 2 * (1 - 0.35 * pow(-t, 2.5))
    }
    private func shape(_ v: Float) -> Float {
        let a: Float = sin(min(1, v / 0.55) * .pi / 2)
        let b: Float = pow(smoothstep(0.55, 1, v), 1.5)
        return pow(a, 0.75) * (1 - 0.22 * b)
    }
    private func hp(_ t: Float, _ v: Float, _ side: Float) -> V3 {
        let k = keel(t), h = top(t) - k
        let hb = halfBeam(t)
        let wale: Float = Self.waleRows.contains(v) ? 0.09 * min(1, hb) : 0
        let x = side * (hb * shape(v) + wale)
        let z = t * 12 + 1.6 * pow(max(0, t), 3) * pow(v, 1.4)
        return V3(x, k + v * h, z)
    }
    private func deckY(_ t: Float) -> Float { top(t) - 1.0 }

    public func build(seed: UInt64) -> LODModel {
        LODModel(levels: [assemble(seed: seed, detail: true), assemble(seed: seed, detail: false)], switchDistances: [60])
    }

    private func assemble(seed: UInt64, detail: Bool) -> Model {
        var rng = SeededRNG(seed: seed)
        var m = Model(name: Self.id)
        let vs = Self.vs, K = vs.count - 1
        let dark: MaterialKey = "wood.charred"
        let rustIron: MaterialKey = "metal.rust-grime"

        // Stations: uniform plus port edges, aligned so the gunport holes follow grid lines.
        var edges: [Float] = []
        if detail {
            for zc in Self.lowerPorts + Self.upperPorts { edges.append((zc - Self.portHalf) / 12); edges.append((zc + Self.portHalf) / 12) }
        }
        let baseCount = detail ? 30 : 14
        var ts: [Float] = []
        for i in 0...baseCount {
            let t = -1 + 1.995 * Float(i) / Float(baseCount)
            if !edges.contains(where: { abs($0 - t) < 0.012 }) { ts.append(t) }
        }
        ts = Array(Set(ts + edges)).sorted()

        // Hull outer skin with gunport holes.
        var hull = Surface(material: hullWood)
        for t in ts {
            var ring: [V3] = []
            for j in 0...(2 * K) { ring.append(j <= K ? hp(t, vs[K - j], -1) : hp(t, vs[j - K], 1)) }
            var arc: [Float] = [0]
            for j in 1..<ring.count { arc.append(arc[j - 1] + simd_length(ring[j] - ring[j - 1])) }
            for j in ring.indices { hull.add(ring[j], .up, V2(ring[j].z, arc[j] - arc[K])) }
        }
        let cols = UInt32(2 * K + 1)
        func inPort(_ z: Float, _ v: Float) -> Bool {
            guard detail else { return false }
            for zc in Self.lowerPorts where abs(z - zc) < Self.portHalf && v > 0.4625 && v < 0.55 { return true }
            for zc in Self.upperPorts where abs(z - zc) < Self.portHalf && v > 0.675 && v < 0.7625 { return true }
            return false
        }
        for i in 0..<(ts.count - 1) {
            let zMid = (ts[i] + ts[i + 1]) / 2 * 12
            for j in 0..<(2 * K) {
                let a: Int = j < K ? K - j - 1 : j - K
                let vMid = (vs[a] + vs[a + 1]) / 2
                if inPort(zMid, vMid) { continue }
                let b = UInt32(i) * cols + UInt32(j)
                hull.quad(b, b + 1, b + cols + 1, b + cols)
            }
        }
        orient(&hull) { p, n in simd_dot(n, p - V3(0, 4, p.z)) > 0 }
        hull.recomputeNormals(weldSeams: false)
        hull.computeTangents()
        m.add(hull)

        // Gunport recesses and cannons.
        if detail {
            var cav = Surface(material: dark)
            var guns = Surface(material: iron)
            var bores = Surface(material: dark)
            var rusts = Surface(material: rustIron)
            func port(_ zc: Float, _ v0: Float, _ v1: Float, _ side: Float, gun: Bool = true) {
                let tA = (zc - Self.portHalf) / 12, tB = (zc + Self.portHalf) / 12
                let c = [hp(tA, v0, side), hp(tB, v0, side), hp(tB, v1, side), hp(tA, v1, side)]
                let back = c.map { $0 - V3(side * 0.9, 0, 0) }
                var box = Surface(material: dark)
                let all = c + back
                for p in all { box.add(p, .up, V2(p.z, p.y)) }
                box.quad(0, 1, 5, 4); box.quad(1, 2, 6, 5); box.quad(2, 3, 7, 6); box.quad(3, 0, 4, 7); box.quad(4, 5, 6, 7)
                let ctr = all.reduce(V3.zero, +) / 8
                var s2 = box
                orient(&s2) { p, n in simd_dot(n, ctr - p) > 0 }
                cav.append(s2)
                guard gun else { return }
                let mid = (c[0] + c[2]) / 2
                let r: Float = 0.5 * simd_length(c[1] - c[0]) * 0.92
                let prof: [V2] = [V2(0.001, 0), V2(r * 0.7, 0.03), V2(r * 1.1, 0.6), V2(r * 0.95, 1.5), V2(r * 1.25, 1.85), V2(r * 1.2, 2.0), V2(r * 0.8, 2.0)]
                let gun = Prim.lathe(prof, segments: 16, seamTile: 0.3, material: iron)
                let bore = Prim.lathe([V2(r * 0.8, 2.01), V2(r * 0.7, 1.7), V2(0.001, 1.1)], segments: 16, seamTile: 0.3, material: dark)
                let rust = Prim.lathe([V2(r * 1.05, 0.55), V2(r * 1.17, 0.62), V2(r * 1.17, 1.15)], segments: 16, seamTile: 0.3, material: rustIron)
                let rot = simd_quatf(angle: side > 0 ? -.pi / 2 : .pi / 2, axis: V3(0, 0, 1))
                let gx = Xform(translation: V3(mid.x - side * 0.6, mid.y - r * 0.3, mid.z), rotation: rot)
                guns.append(gun, gx); bores.append(bore, gx); rusts.append(rust, gx)
            }
            for side: Float in [-1, 1] {
                for zc in Self.lowerPorts { port(zc, 0.4625, 0.55, side) }
                for zc in Self.upperPorts { port(zc, 0.675, 0.7625, side, gun: false) }
            }
            cav.occlusion = cav.occlusion.map { _ in 0.15 }
            cav.recomputeNormals(weldSeams: false); cav.computeTangents()
            guns.recomputeNormals(weldSeams: false); guns.computeTangents()
            bores.recomputeNormals(weldSeams: false); bores.computeTangents()
            rusts.recomputeNormals(weldSeams: false); rusts.computeTangents()
            m.add(cav); m.add(guns); m.add(bores); m.add(rusts)
        }

        // Transom.
        do {
            var tr = Surface(material: trimWood)
            let cn = 8
            let last = ts[0]
            for v in vs {
                let xr = abs(hp(last, v, 1).x)
                let k = keel(last), h = top(last) - k
                for c in 0...cn {
                    let x = -xr + 2 * xr * Float(c) / Float(cn)
                    let bulge: Float = 0.55 * (1 - pow(x / max(xr, 0.01), 2))
                    tr.add(V3(x, k + v * h, last * 12 - bulge), .up, V2(x, k + v * h))
                }
            }
            for r in 0..<K { for c in 0..<cn {
                let b = UInt32(r * (cn + 1) + c)
                tr.quad(b, b + 1, b + UInt32(cn) + 2, b + UInt32(cn) + 1)
            } }
            orient(&tr) { _, n in n.z < 0 }
            tr.recomputeNormals(weldSeams: false); tr.computeTangents()
            m.add(tr)
        }

        // Deck and inner bulwarks.
        do {
            var deck = Surface(material: deckWood)
            var wall = Surface(material: hullWood)
            let ds = ts.enumerated().filter { $0.offset % (detail ? 3 : 1) == 0 && $0.element > -0.985 && $0.element < 0.93 }.map { $0.element }
            for t in ds {
                let k = keel(t), tp = top(t), dy = deckY(t)
                let z0 = t * 12 + 1.6 * pow(max(0, t), 3) * pow(0.9, 1.4)
                _ = k
                let xr = abs(hp(t, 1, 1).x) - 0.14
                for c in 0...6 {
                    let x = -xr + 2 * xr * Float(c) / 6
                    deck.add(V3(x, dy, z0), .up, V2(z0, x))
                }
                for side: Float in [-1, 1] {
                    let ys = [dy, (dy + tp) / 2, tp]
                    for y in ys { wall.add(V3(side * xr, y, z0), .up, V2(z0, y)) }
                    wall.add(V3(side * (xr + 0.14), tp, z0), .up, V2(z0, tp + 0.14))
                }
            }
            for i in 0..<(ds.count - 1) { for c in 0..<6 {
                let b = UInt32(i * 7 + c)
                deck.quad(b, b + 1, b + 8, b + 7)
            } }
            for i in 0..<(ds.count - 1) { for s in 0..<2 { for q in 0..<3 {
                let b = UInt32(i * 8 + s * 4 + q)
                wall.quad(b, b + 1, b + 9, b + 8)
            } } }
            orient(&deck) { _, n in n.y > 0 }
            orient(&wall) { p, n in n.y > 0.7 || (abs(n.y) <= 0.7 && n.x * p.x < 0) }
            deck.recomputeNormals(weldSeams: false); deck.computeTangents()
            wall.recomputeNormals(weldSeams: false); wall.computeTangents()
            m.add(deck); m.add(wall)
        }

        // Castles, hatch, capstan.
        func box(_ size: V3, _ c: V3, _ mat: MaterialKey, r: Float = 0.05) {
            m.add(Prim.roundedBox(size, radius: r, bevelSegments: 1, material: mat), Xform(translation: c))
        }
        box(V3(4.4, 4.4, 4.2), V3(0, 10.2, -9.2), trimWood)                       // stern cabin
        box(V3(4.7, 0.18, 4.5), V3(0, 12.45, -9.2), deckWood, r: 0.06)            // cabin roof
        box(V3(4.5, 2.5, 2.6), V3(0, deckY(0.68) + 1.15, 8.2), trimWood)          // forecastle
        box(V3(4.8, 0.16, 2.9), V3(0, deckY(0.68) + 2.4, 8.2), deckWood, r: 0.05)
        box(V3(1.8, 0.35, 1.4), V3(0, deckY(0.1) + 0.12, -1.4), trimWood, r: 0.04)  // main hatch coaming
        let capstan = Prim.lathe([V2(0.001, 0), V2(0.34, 0), V2(0.28, 0.25), V2(0.22, 0.6), V2(0.3, 0.75), V2(0.001, 0.78)], segments: detail ? 16 : 10, seamTile: 0.3, material: trimWood)
        m.add(capstan, Xform(translation: V3(0, deckY(0.02), 3.2)))

        // Transom windows with brass trim.
        if detail {
            let frame = Shape2D.roundedRect(0.78, 1.0, radius: 0.12)
            let glass = Shape2D.roundedRect(0.62, 0.84, radius: 0.1)
            let tl = ts[0]
            for x: Float in [-1.2, -0.4, 0.4, 1.2] {
                let z = tl * 12 - 0.55 * (1 - pow(x / 2.3, 2)) - 0.03
                m.add(Prim.extrude(frame, depth: 0.08, bevel: 0.015, bevelSegments: 1, material: brass), Xform(translation: V3(x, 9.7, z)))
                m.add(Prim.extrude(glass, depth: 0.04, bevel: 0.01, bevelSegments: 1, material: lanternGlow), Xform(translation: V3(x, 9.7, z - 0.045)))
            }
            for z: Float in [-9.3] {
                for side: Float in [-1, 1] {
                    let rot = simd_quatf(angle: .pi / 2, axis: V3(0, 1, 0))
                    m.add(Prim.extrude(frame, depth: 0.08, bevel: 0.015, bevelSegments: 1, material: brass), Xform(translation: V3(side * 2.21, 10.6, z), rotation: rot))
                    m.add(Prim.extrude(glass, depth: 0.04, bevel: 0.01, bevelSegments: 1, material: lanternGlow), Xform(translation: V3(side * 2.25, 10.6, z), rotation: rot))
                }
            }
        }

        // Foam skirt along the waterline.
        if detail {
            var foam = Surface(material: "water.fountain-foam")
            var loop: [V3] = []
            func wl(_ t: Float, _ side: Float) -> V3 {
                let k = keel(t), h = top(t) - k
                let v = min(1, max(0, (waterline - k) / h))
                var p = hp(t, v, side); p.y = waterline
                return p
            }
            for t in ts { loop.append(wl(t, 1)) }
            for t in ts.reversed() { loop.append(wl(t, -1)) }
            let n = loop.count
            let ctr = V3(0, 0, loop.map { $0.z }.reduce(0, +) / Float(n))
            let widths: [Float] = [-0.12, 0.5, 1.1, 1.7, 2.1]
            var arc: Float = 0
            for i in 0..<n {
                let tg = loop[(i + 1) % n] - loop[(i + n - 1) % n]
                var nr = V3(tg.z, 0, -tg.x)
                if simd_length(nr) < 1e-4 { nr = V3(0, 0, 1) }
                nr = simd_normalize(nr)
                if simd_dot(nr, loop[i] - ctr) < 0 { nr = -nr }
                arc += simd_length(tg) * 0.5
                let wob = 0.75 + 0.25 * sin(arc * 2.3) * sin(arc * 0.7 + 1) + 0.15 * hash(i, 5)
                for (q, w) in widths.enumerated() {
                    let off = w * (q == 0 ? 1 : wob)
                    let y = waterline + [0.1, 0.06, 0.03, 0.0, -0.03][q]
                    foam.add(V3(loop[i].x + nr.x * off, y, loop[i].z + nr.z * off), .up, V2(arc, Float(q) * 0.6))
                }
            }
            let c = UInt32(widths.count)
            for i in 0..<n { let j = (i + 1) % n; for q in 0..<(widths.count - 1) {
                let a = UInt32(i) * c + UInt32(q), b = UInt32(j) * c + UInt32(q)
                foam.quad(a, b, b + 1, a + 1)
            } }
            orient(&foam) { _, nn in nn.y > 0 }
            foam.recomputeNormals(weldSeams: false); foam.computeTangents()
            m.add(foam)
        }

        // Stem post along the bow edge.
        do {
            let tb = ts[ts.count - 1]
            var path: [V3] = []
            for v in stride(from: 0.0 as Float, through: 1.0, by: 0.2) { var p = hp(tb, v, 1); p.x = 0; path.append(p + V3(0, 0, 0.05)) }
            let pts = catmull(path, per: detail ? 2 : 1)
            m.add(Prim.tube(pts, radii: pts.map { _ in 0.17 }, sides: detail ? 10 : 8, seamTile: 0.4, material: trimWood, capEnd: false))
        }

        // Spars.
        let sides = detail ? 10 : 8
        func spar(_ a: V3, _ b: V3, _ r0: Float, _ r1: Float) {
            var s = Prim.tube([a, b], radii: [r0, r1], sides: sides, seamTile: 1.4, material: sparWood, capEnd: true)
            s.uvs = s.uvs.map { V2($0.y, $0.x) }; s.computeTangents()
            m.add(s)
        }
        func yard(_ c: V3, _ half: Float, _ r: Float) {
            var p: [V3] = []
            var rr: [Float] = []
            for i in 0...4 { let u = Float(i) / 4; p.append(c + V3(-half + 2 * half * u, 0, 0)); rr.append(r * (0.55 + 0.45 * sin(u * .pi))) }
            var s = Prim.tube(p, radii: rr, sides: sides, seamTile: 1.4, material: sparWood, capEnd: true)
            s.uvs = s.uvs.map { V2($0.y, $0.x) }; s.computeTangents()
            m.add(s)
        }
        struct Mast { var z: Float; var base: Float; var head: Float; var topHead: Float; var tg: Float; var r: Float }
        let masts = [Mast(z: 0.8, base: 6.9, head: 20, topHead: 27, tg: 31, r: 0.42),
                     Mast(z: 6.9, base: 7.2, head: 18.5, topHead: 25, tg: 28.5, r: 0.38),
                     Mast(z: -5.8, base: 7.6, head: 17, topHead: 22.5, tg: 22.5, r: 0.34)]
        for ms in masts {
            spar(V3(0, ms.base - 0.3, ms.z), V3(0, ms.head, ms.z), ms.r, ms.r * 0.7)
            if ms.tg > ms.topHead { spar(V3(0, ms.head - 2.2, ms.z), V3(0, ms.topHead, ms.z), ms.r * 0.62, ms.r * 0.42) }
            let tgTop = ms.tg > ms.topHead ? ms.tg : ms.topHead
            spar(V3(0, ms.topHead - 1.8, ms.z), V3(0, tgTop, ms.z), ms.r * 0.4, ms.r * 0.2)
            let top = Prim.cylinder(radius: 1.35, height: 0.12, bevel: 0.03, segments: detail ? 16 : 10, material: trimWood)
            m.add(top, Xform(translation: V3(0, ms.head - 0.45, ms.z)))
        }

        // Sails.
        func sail(_ topL: V3, _ topR: V3, _ botL: V3, _ botR: V3, billow: Float, dir: V3, nx: Int, ny: Int, seed: Float) {
            var s = Surface(material: sailCloth)
            let w = simd_length(topR - topL), hgt = simd_length(topL - botL)
            for j in 0...ny {
                let t = Float(j) / Float(ny)
                for i in 0...nx {
                    let u = Float(i) / Float(nx)
                    let a = topL + (topR - topL) * u, b = botL + (botR - botL) * u
                    var p = a + (b - a) * t
                    let bl: Float = billow * pow(sin(u * .pi), 0.8) * sin(t * .pi * 0.92 + 0.02)
                    let wr: Float = 0.05 * sin(u * 9 + t * 4 + seed) * sin(t * .pi) * sin(u * .pi)
                    p += dir * (bl + wr)
                    s.add(p, .up, V2((u - 0.5) * w, -t * hgt))
                }
            }
            let c = UInt32(nx + 1)
            for j in 0..<ny { for i in 0..<nx { let b = UInt32(j) * c + UInt32(i); s.quad(b, b + 1, b + c + 1, b + c) } }
            var front = s, back = s
            orient(&front) { _, n in simd_dot(n, dir) > 0 }
            orient(&back) { _, n in simd_dot(n, dir) < 0 }
            front.recomputeNormals(weldSeams: false); front.computeTangents()
            back.recomputeNormals(weldSeams: false); back.computeTangents()
            m.add(front)
            m.add(back, Xform(translation: -dir * 0.012))
        }
        func furled(_ c: V3, _ half: Float, _ r: Float) {
            var p: [V3] = [], rr: [Float] = []
            for i in 0...8 { let u = Float(i) / 8; p.append(c + V3(-half * 0.92 + 2 * half * 0.92 * u, 0, 0)); rr.append(r * (0.82 + 0.18 * sin(u * 23 + rng.float(0...1)) ) * (0.75 + 0.25 * sin(u * .pi))) }
            var s = Prim.tube(p, radii: rr, sides: sides, seamTile: 0.2, material: sailCloth, capEnd: true)
            s.computeTangents()
            m.add(s)
        }
        let nx = detail ? 10 : 5, ny = detail ? 10 : 4
        let sz: Float = 0.65
        struct Sq { var mi: Int; var y: Float; var half: Float; var foot: Float; var wt: Float; var wb: Float; var bill: Float }
        let squares = [Sq(mi: 0, y: 14.6, half: 6.6, foot: 8.6, wt: 6.2, wb: 6.6, bill: 1.3),
                       Sq(mi: 0, y: 21.6, half: 4.8, foot: 15.4, wt: 3.9, wb: 4.5, bill: 1.0),
                       Sq(mi: 1, y: 14.0, half: 5.6, foot: 8.7, wt: 5.2, wb: 5.6, bill: 1.2),
                       Sq(mi: 1, y: 20.2, half: 4.0, foot: 14.6, wt: 3.4, wb: 3.9, bill: 0.9)]
        for (k, q) in squares.enumerated() {
            let z = masts[q.mi].z + sz
            yard(V3(0, q.y, z - 0.1), q.half, 0.17)
            sail(V3(-q.wt, q.y - 0.05, z - 0.05), V3(q.wt, q.y - 0.05, z - 0.05), V3(-q.wb, q.foot, z), V3(q.wb, q.foot, z),
                 billow: q.bill * rng.float(0.9...1.1), dir: V3(0, 0, 1), nx: nx, ny: ny, seed: Float(k))
        }
        yard(V3(0, 27.0, masts[0].z + 0.45), 3.0, 0.11); furled(V3(0, 26.7, masts[0].z + 0.45), 3.0, 0.22)
        yard(V3(0, 25.2, masts[1].z + 0.45), 2.6, 0.1); furled(V3(0, 24.9, masts[1].z + 0.45), 2.6, 0.2)
        // Lateen mizzen: yard rising aft, triangular sail billowed to starboard.
        do {
            let a = V3(0, 9.6, masts[2].z + 2.8), b = V3(0, 20.5, masts[2].z - 5.4)
            spar(a, b, 0.13, 0.08)
            sail(a + V3(0.1, -0.05, 0), b + V3(0.1, -0.05, 0), a + V3(0.1, -0.9, -0.2), V3(0, 9.4, masts[2].z - 5.8),
                 billow: 0.9, dir: V3(1, 0, 0), nx: nx, ny: ny, seed: 7)
        }
        // Bowsprit with furled spritsail.
        spar(V3(0, 7.6, 6.2), V3(0, 11.2, 17.4), 0.33, 0.15)
        yard(V3(0, 9.0, 14.8), 2.4, 0.1); furled(V3(0, 8.78, 14.8), 2.4, 0.19)

        // Rigging (tarred, 8 sided tubes).
        let rs = detail ? 8 : 6
        func line(_ pts: [V3], _ r: Float, sag: Float = 0) {
            var p = pts
            if sag > 0, pts.count == 2 {
                let a = pts[0], b = pts[1]
                p = [a, a + (b - a) * 0.33 - V3(0, sag * 0.8, 0), a + (b - a) * 0.66 - V3(0, sag * 0.8, 0), b]
                p = catmull(p, per: detail ? 2 : 1)
            }
            m.add(Prim.tube(p, radii: p.map { _ in r }, sides: rs, seamTile: 0.1, material: rope, capEnd: false))
        }
        for ms in masts {
            let tt = ms.z / 12
            for side: Float in [-1, 1] {
                let rail = abs(hp(tt, 1, 1).x) * 1.03 + 0.12
                var lo: [V3] = [], hi: [V3] = []
                for q in 0..<4 {
                    let dz = -0.9 + 0.6 * Float(q)
                    lo.append(V3(side * rail, top(tt) + 0.05, ms.z + dz * 1.6))
                    hi.append(V3(side * 1.0, ms.head - 0.4, ms.z + dz * 0.5))
                    line([lo[q], hi[q]], 0.028)
                }
                if detail {
                    for r in 1...5 {
                        let u = 0.12 + 0.15 * Float(r)
                        line([lo[0] + (hi[0] - lo[0]) * u, lo[3] + (hi[3] - lo[3]) * u], 0.018)
                    }
                }
            }
        }
        line([V3(0, 18.6, 7.1), V3(0, 11.0, 15.6)], 0.045, sag: 0.25)
        line([V3(0, 19.8, 1.0), V3(0, 18.4, 6.6)], 0.045, sag: 0.25)
        line([V3(0, 26.5, 1.0), V3(0, 24.6, 6.8)], 0.035, sag: 0.2)
        line([V3(0, 24.6, 6.8), V3(0, 11.0, 17.0)], 0.035, sag: 0.2)
        line([V3(0, 17.0, -5.9), V3(0, 19.5, 0.8)], 0.035, sag: 0.2)
        for side: Float in [-1, 1] {
            line([V3(side * 0.5, 19.8, 0.4), V3(side * 3.0, top(-0.3), -3.6)], 0.04)
            for q in masts[0..<2] { _ = q }
            line([V3(side * 0.45, 19.6, masts[0].z + 0.6), V3(side * 6.2, 14.6, masts[0].z + 0.5)], 0.03)
            line([V3(side * 0.4, 25.0, masts[0].z + 0.6), V3(side * 4.6, 21.6, masts[0].z + 0.5)], 0.03)
            line([V3(side * 0.4, 18.0, masts[1].z + 0.6), V3(side * 5.4, 14.0, masts[1].z + 0.5)], 0.03)
            line([V3(side * 0.35, 23.5, masts[1].z + 0.6), V3(side * 3.8, 20.2, masts[1].z + 0.5)], 0.03)
        }

        // Figurehead: gilded lion bust at the stem head.
        do {
            let tb = ts[ts.count - 1]
            let head = hp(tb, 1, 1)
            let base = V3(0, head.y - 0.5, head.z + 0.35)
            let sub = detail ? 6 : 3
            m.add(Prim.superellipsoid(V3(0.9, 1.2, 1.4), exponent: 2, subdivisions: sub, material: gilding), Xform(translation: base))
            m.add(Prim.superellipsoid(V3(0.55, 0.6, 0.6), exponent: 2, subdivisions: sub - 1, material: gilding), Xform(translation: base + V3(0, 0.55, 0.45)))
            m.add(Prim.superellipsoid(V3(0.85, 0.85, 0.5), exponent: 2.5, subdivisions: sub - 1, material: gilding), Xform(translation: base + V3(0, 0.5, 0.2)))
            m.add(Prim.superellipsoid(V3(0.28, 0.2, 0.3), exponent: 2, subdivisions: 3, material: gilding), Xform(translation: base + V3(0, 0.42, 0.85)))
        }

        // Lanterns.
        func lantern(_ p: V3, _ sc: Float) {
            let seg = detail ? 8 : 6
            let baseP: [V2] = [V2(0.001, 0), V2(0.17 * sc, 0), V2(0.2 * sc, 0.05 * sc), V2(0.14 * sc, 0.1 * sc), V2(0.001, 0.1 * sc)]
            m.add(Prim.lathe(baseP, segments: seg, seamTile: 0.2, material: brass), Xform(translation: p))
            let gl: [V2] = [V2(0.001, 0.1 * sc), V2(0.13 * sc, 0.1 * sc), V2(0.16 * sc, 0.3 * sc), V2(0.14 * sc, 0.5 * sc), V2(0.11 * sc, 0.62 * sc), V2(0.001, 0.62 * sc)]
            m.add(Prim.lathe(gl, segments: seg, seamTile: 0.2, material: lanternGlow), Xform(translation: p))
            let cap: [V2] = [V2(0.001, 0.62 * sc), V2(0.19 * sc, 0.62 * sc), V2(0.15 * sc, 0.7 * sc), V2(0.06 * sc, 0.88 * sc), V2(0.001, 0.92 * sc)]
            m.add(Prim.lathe(cap, segments: seg, seamTile: 0.2, material: brass), Xform(translation: p))
        }
        lantern(V3(0, 12.54, -10.4), 1.9)
        lantern(V3(-2.0, 12.54, -9.6), 1.4)
        lantern(V3(2.0, 12.54, -9.6), 1.4)

        // Center the hull on Z (bowsprit and stern balance), keep keel at y = 0.
        let b = m.bounds
        let dz = -(b.min.z + b.max.z) / 2
        for i in m.surfaces.indices { for k in m.surfaces[i].positions.indices { m.surfaces[i].positions[k].z += dz } }
        groundAO(&m, height: 1.0, floor: 0.6)
        weather(&m, ts: ts, cols: Int(cols))
        return m
    }
}

extension GalleonShip {
    private func hash(_ a: Int, _ b: Int) -> Float {
        var h = UInt32(truncatingIfNeeded: a &* 73856093 ^ b &* 19349663 ^ 0x9E3779B9)
        h ^= h >> 15; h = h &* 0x2C1B3C6D; h ^= h >> 12; h = h &* 0x297A2D39; h ^= h >> 15
        return Float(h & 0xFFFF) / 65535
    }
    /// Bakes weathering into per-vertex occlusion: per-plank tone on the hull, tar streaks under ports and wales,
    /// waterline staining, dirty sail feet and mildew patches.
    fileprivate func weather(_ m: inout Model, ts: [Float], cols: Int) {
        let K = Self.vs.count - 1
        for si in m.surfaces.indices {
            let mat = m.surfaces[si].material
            if si == 0 && mat == hullWood {
                let n = m.surfaces[si].positions.count
                for i in 0..<ts.count {
                    for j in 0...(2 * K) {
                        let k = i * cols + j
                        guard k < n else { continue }
                        let row = j <= K ? K - j : j - K
                        let side = j <= K ? 0 : 1
                        // each course gets its own tone, with a longer-wavelength shift along the hull
                        var tone: Float = (row % 2 == 0 ? 1.0 : 0.92) * (0.9 + 0.1 * hash(row, side * 7 + 1))
                        tone *= 0.92 + 0.08 * hash(i / 2, row * 3 + side)
                        let v = Self.vs[row]
                        // tar streaks hang from the wales and gunports
                        let streak = hash(i, side + 11)
                        if streak > 0.6 && v < 0.92 { tone *= 0.7 + 0.15 * (1 - streak) / 0.4 * smoothstep(0.1, 0.5, 1 - v) }
                        // wet band and weed at the waterline
                        if v < 0.43 { tone *= 0.82 + 0.18 * smoothstep(0.30, 0.43, v) }
                        m.surfaces[si].occlusion[k] *= min(1, max(0.88, tone))
                    }
                }
            } else if mat == sailCloth {
                for k in m.surfaces[si].positions.indices {
                    let p = m.surfaces[si].positions[k]
                    let patch = hash(Int(p.x * 1.7) &+ 100, Int(p.y * 1.3) &+ Int(p.z))
                    let foot = 1 - 0.18 * smoothstep(0, 1, 1 - min(1, p.y / 22))
                    m.surfaces[si].occlusion[k] *= foot * (0.84 + 0.16 * patch)
                }
            } else if mat == iron || mat == "metal.rust-grime" {
                for k in m.surfaces[si].positions.indices {
                    let p = m.surfaces[si].positions[k]
                    m.surfaces[si].occlusion[k] *= 0.62 + 0.38 * hash(Int(p.z * 9), Int(p.y * 9) &+ Int(p.x * 5))
                }
            } else if mat == trimWood || mat == deckWood || mat == sparWood {
                for k in m.surfaces[si].positions.indices {
                    let p = m.surfaces[si].positions[k]
                    m.surfaces[si].occlusion[k] *= 0.8 + 0.2 * hash(Int(p.z * 2.5), Int(p.y * 2.5) &+ Int(p.x * 2.5))
                }
            }
        }
    }
}

private func orient(_ s: inout Surface, _ keep: (V3, V3) -> Bool) {
    for t in stride(from: 0, to: s.indices.count, by: 3) {
        let a = s.positions[Int(s.indices[t])], b = s.positions[Int(s.indices[t + 1])], c = s.positions[Int(s.indices[t + 2])]
        let n = simd_cross(b - a, c - a)
        if !keep((a + b + c) / 3, n) { s.indices.swapAt(t + 1, t + 2) }
    }
}
