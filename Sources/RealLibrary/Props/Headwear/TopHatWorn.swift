import simd
import Foundation

/// White silk top hat in its worn pose (57 cm head size): front +Z, +Y up, origin at the centre of the head opening
/// on the rim plane. Opening 0.19 m long x 0.165 m wide, crown 0.17 m tall with a slight flare to a flat top and
/// a rolled top edge, 3.5 cm brim curled up at the sides, grosgrain band, leather sweatband, silk lining.
public struct TopHatWorn: RealAsset {
    public static let id = "top-hat-worn"
    public static let summary = "White silk top hat in worn pose: tall flared crown, rolled flat top, side-curled brim, grosgrain band, sweatband."
    public static let tags = ["prop", "headwear", "worn", "fabric", "leather"]
    public static let budget = 15_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 36, elevation: 18, distance: 1.0, ground: false, studio: true)

    /// Silk plush colour (sRGB hex).
    public var silkColor: UInt32 = 0xF2F0EA
    /// Band colour (sRGB hex).
    public var bandColor: UInt32 = 0x2C4F9E
    public init() {}

    public func build(seed: UInt64) -> LODModel {
        LODModel(levels: [model(lod: 0), model(lod: 1)], switchDistances: [4])
    }

    static let ax: Float = 0.0875, az: Float = 0.100, crownH: Float = 0.17, brimW: Float = 0.036

    func model(lod: Int) -> Model {
        let silk = MaterialKey("fabric.felt:" + String(format: "%06X", silkColor))
        let band = MaterialKey("fabric.grosgrain:" + String(format: "%06X", bandColor))
        let lining: MaterialKey = "fabric.grosgrain:E8E2D4", leather: MaterialKey = "leather.tan"
        let ax = Self.ax, H = Self.crownH, bw = Self.brimW
        let oval = Self.az / Self.ax
        let seg = lod == 0 ? 96 : 48
        var m = Model(name: Self.id)

        func ovalize(_ s: inout Surface, curl: Bool) {
            s.deform { p in
                var q = V3(p.x, p.y, p.z * oval)
                if curl {
                    let r = simd_length(V2(p.x, p.z))
                    let t = max(0, min(1, (r - ax) / bw))
                    let side = p.x * p.x / max(1e-6, p.x * p.x + p.z * p.z)
                    q.y += 0.016 * t * t * (0.12 + 0.88 * side) - 0.006 * t * t * max(0, p.z / max(r, 1e-5))
                }
                return q
            }
        }
        // Crown: flared wall, rolled shoulder, flat top. 3 mm shell.
        let flare: Float = 1.045
        var crown: [V2] = []
        let rows = lod == 0 ? 12 : 6
        for k in 0...rows {
            let t = Float(k) / Float(rows)
            crown.append(V2(ax + (ax * flare - ax) * pow(t, 1.4), t * (H - 0.014)))
        }
        let rTop = ax * flare
        let roll = lod == 0 ? 8 : 4
        for k in 1...roll {
            let a = Float(k) / Float(roll) * .pi / 2
            crown.append(V2(rTop - 0.014 * (1 - cos(a)), H - 0.014 + 0.014 * sin(a)))
        }
        crown.append(V2(0, H))
        var crownS = Prim.lathe(crown, segments: seg, seamTile: 0.2, material: silk)
        ovalize(&crownS, curl: false)
        m.add(crownS)
        // Lining: inner wall, offset by the shell thickness.
        var inner: [V2] = []
        for p in crown.reversed() { inner.append(V2(max(0, p.x - 0.003), max(0, p.y - (p.y > H - 0.01 ? 0.003 : 0)))) }
        var innerS = Prim.lathe(inner, segments: seg, seamTile: 0.2, material: lining)
        ovalize(&innerS, curl: false)
        m.add(innerS)
        // Brim: underside, rolled edge, top side.
        var brim: [V2] = [V2(ax - 0.003, -0.0012)]
        let bs = lod == 0 ? 8 : 4
        for i in 0...bs { brim.append(V2(ax + bw * Float(i) / Float(bs), -0.0013)) }
        brim += [V2(ax + bw + 0.0006, -0.0007), V2(ax + bw + 0.001, 0), V2(ax + bw + 0.0006, 0.0007)]
        for i in stride(from: bs, through: 0, by: -1) { brim.append(V2(ax + bw * Float(i) / Float(bs), 0.0013)) }
        var brimS = Prim.lathe(brim, segments: seg, seamTile: 0.2, material: silk)
        ovalize(&brimS, curl: true)
        m.add(brimS)
        // Band: 4.5 cm grosgrain, proud of the wall by 1.2 mm.
        var bandP: [V2] = []
        let b0: Float = 0.012, b1: Float = 0.057
        for k in 0...6 {
            let t = Float(k) / 6
            let y = b0 + (b1 - b0) * t
            bandP.append(V2(ax + (ax * flare - ax) * pow(y / (H - 0.014), 1.4) + 0.0012 + 0.0004 * sin(t * .pi), y))
        }
        var bandS = Prim.lathe(bandP, segments: seg, seamTile: 0.12, material: band)
        ovalize(&bandS, curl: false)
        m.add(bandS)
        // Sweatband showing below the rim inside the opening.
        var sweat = Prim.lathe([V2(ax - 0.0036, -0.012), V2(ax - 0.0046, -0.011), V2(ax - 0.0046, 0.014), V2(ax - 0.0036, 0.015)], segments: seg, seamTile: 0.12, material: leather)
        ovalize(&sweat, curl: false)
        m.add(sweat)
        return m
    }
}
