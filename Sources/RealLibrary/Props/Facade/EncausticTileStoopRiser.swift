import simd
import Foundation

/// Victorian stoop step: limestone tread with a rounded nosing over a riser of encaustic tiles (cream
/// field, terracotta diamond, cobalt centre and corners) set in grout, with a border band at each end.
/// Front faces +Z, back at z = 0.
public struct EncausticTileStoopRiser: RealAsset {
    public static let id = "encaustic-tile-stoop-riser"
    public static let summary = "Encaustic tile stoop riser, 1.5 m: ten patterned tiles in grout, border band, stone tread with nosing, one cracked tile."
    public static let tags = ["prop", "architecture", "facade", "trim", "stone", "decor"]
    public static let budget = 12000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 18, elevation: 16, distance: 1.0)

    public var width: Float = 1.5
    public var depth: Float = 0.3
    public var tread: MaterialKey = "stone.limestone-sooted"
    public var grout: MaterialKey = "stone.cast-grey"
    public var cream: MaterialKey = "ceramic.bisque"
    public var terracotta: MaterialKey = "ceramic.terracotta"
    public var cobalt: MaterialKey = "ceramic.cobalt"
    public var dark: MaterialKey = "ceramic.stoneware"
    public init() {}

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        var m = Model(name: Self.id)
        let W = width, D = depth, R: Float = 0.14, T: Float = 0.04
        // Tread slab with a rounded front nosing and a worn, polished central path.
        for s: Float in [-1, 1] {   // standing edges, full height
            FA.box(&m, V3(0.42, T, D), V3(s * (W / 2 - 0.21), R + T / 2, D / 2), tread, r: 0.01)
        }
        FA.box(&m, V3(W - 0.84, T - 0.0025, D), V3(0, R + (T - 0.0025) / 2, D / 2), tread, r: 0.01)   // worn centre, 2.5 mm down
        FA.box(&m, V3(0.014, 0.0008, 0.2), V3(-0.31, R + T + 0.0002, D * 0.5), "stone.slate", r: 0.0003, rot: FA.q(7, FA.Y))
        // Riser carcass behind the tiles: grout bed with a plinth line at the foot.
        FA.box(&m, V3(W - 0.004, R, D - 0.012), V3(0, R / 2, (D - 0.012) / 2), tread, r: 0.003)
        let zf = D - 0.012                       // tile face plane, tucked under the nosing
        let g: Float = 0.003
        let border: Float = 0.07
        let tw = (W - 2 * border - 0.012) / 10    // tile pitch
        let ts = tw - g
        let th = R - 0.012
        for i in 0..<10 {
            let cx = -W / 2 + border + 0.006 + (Float(i) + 0.5) * tw
            let cy = R / 2
            let odd = i % 2 == 1
            let field: MaterialKey = odd ? terracotta : cream
            let diamond: MaterialKey = odd ? cream : terracotta
            let cracked = i == 6
            func tile(_ size: V3, _ c: V3, _ mat: MaterialKey, r: Float = 0.001) { FA.box(&m, size, c, mat, r: r) }
            tile(V3(ts, th, 0.012), V3(cx, cy, zf - 0.006), field)
            // Diamond inlay, cobalt centre square, dark corner squares.
            m.add(Prim.extrude(Shape2D.polygon(sides: 4, radius: ts * 0.43, rotation: .pi / 4), depth: 0.002, bevel: 0.0006, bevelSegments: 1, material: diamond),
                  Xform(translation: V3(cx, cy, zf + 0.0005)))
            m.add(Prim.extrude(Shape2D.polygon(sides: 4, radius: ts * 0.16, rotation: .pi / 4), depth: 0.003, bevel: 0.0006, bevelSegments: 1, material: cobalt),
                  Xform(translation: V3(cx, cy, zf + 0.001)))
            for sx: Float in [-1, 1] {
                for sy: Float in [-1, 1] {
                    tile(V3(0.022, 0.022, 0.002), V3(cx + sx * (ts / 2 - 0.016), cy + sy * (th / 2 - 0.016), zf + 0.0005), dark, r: 0.0006)
                }
            }
            // Glaze crazing: one tile wears a diagonal crack and a chipped corner showing the body.
            if cracked {
                FA.box(&m, V3(0.15, 0.0012, 0.0015), V3(cx, cy, zf + 0.0035), "metal.rust-grime", r: 0.0003, rot: FA.q(38, FA.Z))
                tile(V3(0.03, 0.026, 0.004), V3(cx + ts / 2 - 0.013, cy - th / 2 + 0.012, zf - 0.001), grout, r: 0.0006)
            }
            _ = rng.float()
        }
        // Border bands: plain cobalt tiles with a cream line, one at each end.
        for s: Float in [-1, 1] {
            let bx = s * (W / 2 - border / 2 - 0.0)
            FA.box(&m, V3(border - g, th, 0.012), V3(bx, R / 2, zf - 0.006), cobalt, r: 0.001)
            FA.box(&m, V3(0.014, th - 0.02, 0.002), V3(bx, R / 2, zf + 0.0005), cream, r: 0.0005)
            for y in [R / 2 - th / 2 + 0.016, R / 2 + th / 2 - 0.016] as [Float] {
                FA.box(&m, V3(border - 0.03, 0.01, 0.002), V3(bx, y, zf + 0.0005), terracotta, r: 0.0005)
            }
        }
        // Mortar line under the tread and a worn toe where boots strike.
        FA.box(&m, V3(W - 0.01, 0.004, 0.006), V3(0, R - 0.002, zf + 0.0005), grout, r: 0.001)
        FA.box(&m, V3(0.4, 0.01, 0.003), V3(0.2, 0.012, zf + 0.001), "stone.limestone-sooted", r: 0.001)
        groundAO(&m, height: 0.05, floor: 0.8)
        return LODModel(FC.place(m))
    }
}
