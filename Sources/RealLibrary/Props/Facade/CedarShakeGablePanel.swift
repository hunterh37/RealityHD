import simd
import Foundation

/// Craftsman cedar shake gable: triangular plywood backer, eight staggered shake courses at 135 mm
/// exposure with double starter, face-nailed butts, rake boards and a band board. Wall plane z = 0.
public struct CedarShakeGablePanel: RealAsset {
    public static let id = "cedar-shake-gable-panel"
    public static let summary = "Cedar shake gable panel, 2.0 x 1.2 m: coursed tapered shakes, double starter, rake boards, band board."
    public static let tags = ["prop", "architecture", "facade", "trim", "wood"]
    public static let budget = 14000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 22, elevation: 8, distance: 1.0)

    public var width: Float = 2.0
    public var height: Float = 1.2
    public var exposure: Float = 0.135
    public var paint: MaterialKey = "wood.walnut"
    public var paintWorn: MaterialKey = "wood.walnut"
    public init() {}

    /// Clips a shake outline to the gable triangle (apex at (0, h)).
    static func clipGable(_ poly: [V2], hw: Float, h: Float) -> [V2] {
        func clip(_ p: [V2], _ f: (V2) -> Float) -> [V2] {
            var out: [V2] = []
            for i in p.indices {
                let a = p[i], b = p[(i + 1) % p.count]
                let da = f(a), db = f(b)
                if da >= 0 { out.append(a) }
                if (da >= 0) != (db >= 0) { out.append(a + (b - a) * (da / (da - db))) }
            }
            return Shape2D.deduped(out)
        }
        var o = clip(poly) { hw * h - (h * $0.x + hw * $0.y) }
        if o.count >= 3 { o = clip(o) { hw * h - (-h * $0.x + hw * $0.y) } }
        return o
    }

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        var m = Model(name: Self.id)
        let W = width, H = height, hw = W / 2, e = exposure
        func half(_ y: Float) -> Float { max(0, hw * (1 - y / H)) }
        // Backer.
        m.add(Prim.extrude([V2(-hw, 0), V2(hw, 0), V2(0, H)], depth: 0.012, bevel: 0.001, bevelSegments: 1, material: "wood.plywood"),
              Xform(translation: V3(0, 0, 0.006)))
        let mats: [MaterialKey] = ["wood.cedar-weathered", "wood.cedar-weathered", "wood.cedar-weathered", "wood.cedar-weathered", "wood.weathered", "wood.pine-aged"]
        let band: Float = 0.1
        var skipped = false
        for c in 0..<9 {
            let y0 = band - 0.012 + Float(c) * e
            let lim = half(y0 + e * 0.9)
            if lim < 0.05 { break }
            let len = min(0.4, H - 0.012 - y0)
            guard len > 0.1 else { break }
            for layer in 0..<(c == 0 ? 2 : 1) {
                var x = -half(y0) + (layer == 1 ? rng.float(0.02...0.06) : 0)
                while x < half(y0) - 0.01 {
                    let w = rng.float(0.085...0.17)
                    let gap: Float = 0.0035
                    let x0 = x + gap / 2, x1 = min(x + w, half(y0)) - gap / 2
                    x += w
                    guard x1 - x0 > 0.02 else { continue }
                    let yc = y0 + len / 2
                    let rect = [V2(x0, y0), V2(x1, y0), V2(x1, y0 + len), V2(x0, y0 + len)]
                    let poly = Self.clipGable(rect, hw: hw, h: H)
                    guard poly.count >= 3, abs(FM.area(poly)) > 2e-4 else { continue }
                    let mat = c < 3 ? (rng.int(0...1) == 0 ? "wood.weathered" : "wood.pine-aged") : mats[rng.int(0...(mats.count - 1))]
                    let t: Float = layer == 1 ? 0.011 : 0.014
                    let zc: Float = layer == 1 ? 0.024 : 0.028
                    let tilt: Float = layer == 1 ? -0.8 : rng.float(-2.4 ... -1.9)
                    let cx = (x0 + x1) / 2
                    // One missing shake: a gap down to the backer, the story detail.
                    if c == 4 && !skipped && cx > 0.3 { skipped = true; continue }
                    m.add(Prim.extrude(poly.map { $0 - V2(0, yc) }, depth: t, bevel: 0.0035, bevelSegments: 1, material: mat),
                          Xform(translation: V3(0, yc, zc + rng.float(-0.0012...0.0012)), rotation: FA.q(tilt, FA.X)))
                    // Facing nails near the top of the exposure on about a third of the shakes.
                    // Iron stain below facing nails: a dark drip streak.
                    if layer == 0 && c > 0 && rng.int(0...3) == 0 && x1 - x0 > 0.07 && y0 + 0.12 < H * (1 - abs(cx) / hw) - 0.06 {
                        FA.box(&m, V3(0.005, rng.float(0.04...0.1), 0.0016), V3(cx + (rng.int(0...1) == 0 ? -1 : 1) * (x1 - x0) * 0.28, y0 + e - 0.075, zc + 0.0072), "wood.charred", r: 0.0005)
                    }
                    if layer == 0 && rng.int(0...2) == 0 && x1 - x0 > 0.07 && y0 + e - 0.022 < H * (1 - abs(cx) / hw) - 0.06 {
                        for s: Float in [-1, 1] {
                            rivet(&m, at: V3(cx + s * (x1 - x0) * 0.28, y0 + e - 0.022, zc + 0.0095 + 0.0), normal: FA.Z, radius: 0.0028, material: "metal.screw-zinc")
                        }
                    }
                }
            }
        }
        // Band board across the foot and rake boards up both slopes.
        FA.box(&m, V3(W, band, 0.026), V3(0, band / 2, 0.037), paint, r: 0.003)
        FA.box(&m, V3(W, 0.012, 0.028), V3(0, band + 0.003, 0.034), "metal.galvanized-aged", r: 0.002)
        let L = sqrtf(hw * hw + H * H)
        for s: Float in [-1, 1] {
            let d = V2(-s * hw, H) / L
            let n = V2(-s * H, -hw) / L           // inward normal
            let o0 = V2(s * hw, 0)
            func op(_ t: Float) -> V2 { o0 + d * t }
            let quad = [op(-0.3), op(L + 0.3), op(L + 0.3) + n * 0.11, op(-0.3) + n * 0.11]
            let clipped = FM.clip(quad, minX: -hw, maxX: hw, minY: 0, maxY: H)
            FM.prism(&m, clipped, front: 0.0485, depth: 0.02, paintWorn, bevel: 0.003)
            // Nail heads on the rake board face.
            var t: Float = 0.2
            while t < L - 0.1 {
                let p = op(t) + n * 0.055
                rivet(&m, at: V3(p.x, p.y, 0.0485), normal: FA.Z, radius: 0.0032, material: "metal.screw-zinc")
                t += 0.32
            }
        }
        groundAO(&m, height: 0.1, floor: 0.85)
        return LODModel(FC.place(m))
    }
}
