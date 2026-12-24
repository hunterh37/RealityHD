import simd
import Foundation

/// Mirror disco ball, 30 cm across: dark core sphere clad in over 800 square chrome mirror tiles laid in latitude rings with
/// grout gaps and a small random tilt per tile, steel hanging cap, eye ring and a short chain. Centered on X/Z, y = 0 at the
/// lowest tile; the chain runs up to y = 0.37.
public struct DiscoBall: RealAsset {
    public static let id = "disco-ball"
    public static let summary = "Mirror disco ball, 30 cm: 800+ chrome tiles on a dark core, steel cap, eye ring and hanging chain."
    public static let tags = ["prop", "party", "metal", "lighting"]
    public static let budget = 15_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 30, elevation: 12, distance: 1.4, studio: true)

    /// Mirror tile and core materials.
    public var mirror: MaterialKey = "metal.chrome"
    public var core: MaterialKey = "metal.painted:202226"
    public var steel: MaterialKey = "metal.nickel"
    /// Ball radius (m) and tile pitch (center to center, m).
    public var radius: Float = 0.15
    public var pitch: Float = 0.0182
    public init() {}

    /// Tile centers as unit directions with the tile's angular size (east, north) in radians.
    static func layout(radius R: Float, pitch p: Float) -> [(dir: V3, east: Float, north: Float)] {
        var out: [(V3, Float, Float)] = []
        let rows = max(4, Int((Float.pi * R / p).rounded()))
        let dPhi = Float.pi / Float(rows)
        for r in 0..<rows {
            let phi = -Float.pi / 2 + (Float(r) + 0.5) * dPhi
            let cols = max(3, Int((2 * Float.pi * R * cos(phi) / p).rounded(.down)))
            let dTheta = 2 * Float.pi / Float(cols)
            for c in 0..<cols {
                let th = (Float(c) + (r % 2 == 0 ? 0 : 0.5)) * dTheta
                out.append((V3(cos(phi) * sin(th), sin(phi), cos(phi) * cos(th)), dTheta * cos(phi), dPhi))
            }
        }
        return out
    }
    /// Number of mirror tiles at LOD0.
    public var tileCount: Int { Self.layout(radius: radius, pitch: pitch).count }

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        var levels: [Model] = []
        let R = radius
        for l in 0..<3 {
            var m = Model(name: Self.id)
            // Core sphere (grout color), slightly inside the tiles.
            let steps = [20, 10, 8][l], segs = [40, 24, 16][l]
            var prof: [V2] = []
            for k in 0...steps {
                let a = -Float.pi / 2 + Float.pi * Float(k) / Float(steps)
                prof.append(V2(max(0, cos(a)) * (R - 0.0012), R + sin(a) * (R - 0.0012)))
            }
            m.add(Prim.lathe(prof, segments: segs, seamTile: 0.2, material: core))
            // Tiles. LOD0: beveled frustum (10 tris). LOD1: flat quad. LOD2: coarser pitch.
            let p = l == 2 ? pitch * 2 : pitch
            var trng = rng.fork(l)
            var tiles = Surface(material: mirror)
            for t in Self.layout(radius: R, pitch: p) {
                let n = t.dir
                let up = abs(n.y) > 0.999 ? V3(1, 0, 0) : V3(0, 1, 0)
                var east = simd_normalize(simd_cross(up, n))
                var north = simd_cross(n, east)
                // Random tilt: a degree or two, so reflections scatter.
                let tx = trng.float(-0.03...0.03), tz = trng.float(-0.03...0.03)
                let nn = simd_normalize(n + east * tx + north * tz)
                east = simd_normalize(simd_cross(north, nn)); north = simd_cross(nn, east)
                let w = max(0.004, (R * t.east - 0.0010) / 2), h = max(0.004, (R * t.north - 0.0010) / 2)
                let base = n * (R - 0.0006)
                let lift: Float = l == 0 ? 0.0016 : 0.0014
                let inset: Float = l == 0 ? 0.0004 : 0
                func corner(_ sx: Float, _ sy: Float, top: Bool) -> V3 {
                    top ? base + nn * lift + east * (sx * (w - inset)) + north * (sy * (h - inset))
                        : base + east * (sx * w) + north * (sy * h)
                }
                let cs: [(Float, Float)] = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
                let topP = cs.map { corner($0.0, $0.1, top: true) }
                var uv: [V2] = []
                for c in cs { uv.append(V2(c.0 * w, c.1 * h)) }
                let i0 = tiles.add(topP[0], nn, uv[0]), i1 = tiles.add(topP[1], nn, uv[1]), i2 = tiles.add(topP[2], nn, uv[2]), i3 = tiles.add(topP[3], nn, uv[3])
                tiles.quad(i0, i1, i2, i3)
                if l == 0 {
                    for k in 0..<4 {
                        let a = cs[k], b = cs[(k + 1) % 4]
                        let bp0 = corner(a.0, a.1, top: false), bp1 = corner(b.0, b.1, top: false)
                        let sn = simd_normalize(simd_cross(bp1 - bp0, topP[k] - bp0))
                        let outward = simd_normalize(east * (a.0 + b.0) + north * (a.1 + b.1))
                        let sgn: Float = simd_dot(sn, outward) >= 0 ? 1 : -1
                        let nrm = sn * sgn
                        let j0 = tiles.add(bp0, nrm, .zero), j1 = tiles.add(bp1, nrm, V2(0.01, 0)), j2 = tiles.add(topP[(k + 1) % 4], nrm, V2(0.01, 0.002)), j3 = tiles.add(topP[k], nrm, V2(0, 0.002))
                        if sgn > 0 { tiles.quad(j0, j1, j2, j3) } else { tiles.quad(j3, j2, j1, j0) }
                    }
                }
            }
            tiles.computeTangents()
            m.add(tiles, Xform(translation: V3(0, R, 0)))
            // Hanging cap, eye ring and chain at the top.
            let top = 2 * R + 0.0016
            let cap: [V2] = [V2(0, top - 0.004), V2(0.020, top - 0.004), V2(0.0215, top - 0.0015), V2(0.0185, top + 0.003), V2(0.011, top + 0.0075),
                             V2(0.0085, top + 0.0105), V2(0.0098, top + 0.0135), V2(0, top + 0.0145)]
            m.add(Prim.lathe(Profile.smooth(cap, per: l == 0 ? 2 : 1), segments: [40, 24, 16][l], seamTile: 0.1, material: steel))
            m.add(Prim.torus(major: 0.0075, minor: 0.0016, segments: [40, 24, 14][l], sides: [14, 8, 5][l], material: steel),
                  Xform(translation: V3(0, top + 0.0225, 0), rotation: simd_quatf(degrees: 90, axis: V3(1, 0, 0))))
            if l < 2 {
                m.add(chain(along: [V3(0, top + 0.027, 0), V3(0, top + 0.08, 0)], wire: 0.0026, material: steel, seed: 3))
            } else {
                m.add(Prim.tube([V3(0, top + 0.027, 0), V3(0, top + 0.08, 0)], radii: [0.0016, 0.0016], sides: 6, seamTile: 0.05, material: steel))
            }
            let b = m.bounds
            m = m.transformed(Xform(translation: V3(-(b.min.x + b.max.x) / 2, -b.min.y, -(b.min.z + b.max.z) / 2)))
            levels.append(m)
        }
        return LODModel(levels: levels, switchDistances: [1.0, 3.5])
    }
}
