import simd
import Foundation

/// Worn over-ear hearing protection (NRR 25 dB class), open to fit a head: cups sit over the ears with the
/// cushions facing inward, a spring-steel headband arches over the crown and height adjusters slide on the
/// yokes. Origin at the band centre between the ears, +Y up, +Z forward, cups on ±X. Sized to span a real head
/// (about 16 cm ear to ear).
public struct EarMuffsWorn: RealAsset {
    public static let id = "ear-muffs-worn"
    public static let summary = "Worn over-ear hearing protection: yellow oval cups over the ears, black foam cushions, twin steel headband and padded crown band."
    public static let tags = ["prop", "headwear", "worn", "workshop", "plastic", "metal"]
    public static let budget = 9_600
    public static let author = "hunter"
    public static let preview = PreviewHint(azimuth: 38, elevation: 12, distance: 0.5, ground: false, studio: true)

    /// Cup outline (m): height Y, width Z (depth front-to-back when worn).
    public var cupSize = V2(0.082, 0.066)
    /// Cup shell depth (m), outward from the head.
    public var cupDepth: Float = 0.034
    /// Cushion thickness (m), inward toward the head.
    public var cushion: Float = 0.016
    /// Half distance between cup centres (m) — ear span.
    public var halfSpan: Float = 0.078
    /// Cup centre height above origin (m), roughly ear level.
    public var earY: Float = 0
    /// Headband apex height above ear level (m).
    public var apexRise: Float = 0.112
    /// Shell plastic.
    public var shell: MaterialKey = "plastic.helmet:F2B705"
    /// Cushion vinyl.
    public var cushionMaterial: MaterialKey = "leather.black"
    /// Yokes and adjusters.
    public var trim: MaterialKey = "plastic.matte:1D1E20"
    public init() {}

    func oval(_ s: Float, _ n: Int) -> [V2] { Shape2D.superellipse(cupSize.x * s, cupSize.y * s, exponent: 2.5, segments: n) }

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        var levels: [Model] = []
        let apex = earY + apexRise
        for l in 0..<2 {
            var m = Model(name: Self.id)
            let n = l == 0 ? 30 : 16
            for side: Float in [1, -1] {
                // Cup local frame: origin at cushion face centre, local +Y outward from head, local X/Z span the oval.
                // World: +X outward = side * +Y local, up = local X, forward = -local Z.
                let q = simd_quatf(from: V3(0, 1, 0), to: V3(side, 0, 0)) * simd_quatf(angle: .pi / 2, axis: V3(0, 1, 0))
                let cupC = V3(side * halfSpan, earY, -0.006)
                let X = Xform(translation: cupC, rotation: q)
                // Shell: cushion rim out to dome.
                let prof: [(Float, Float)] = l == 0
                    ? [(0, 0.97), (0.0015, 1.0), (0.004, 1.02), (0.010, 0.99), (0.020, 0.95), (0.028, 0.86), (0.032, 0.72), (0.034, 0.46)]
                    : [(0, 0.98), (0.004, 1.0), (0.014, 0.97), (0.026, 0.88), (0.034, 0.48)]
                let rings = prof.map { Prim.ring(oval($0.1, n), y: $0.0 * cupDepth / 0.034) }
                m.add(Prim.loft(rings, capEnd: true, material: shell), X)
                // Cushion: puffy ring facing inward (local -Y).
                let cpath = oval(0.80, n).map { V3($0.x, -cushion / 2 - 0.0005, -$0.y) }
                let cprof = Shape2D.superellipse(cushion, 0.015, exponent: 2.6, segments: l == 0 ? 10 : 6)
                m.add(Prim.sweep(cprof, along: cpath, up: V3(0, 1, 0), closedPath: true, material: cushionMaterial), X)
                m.add(Prim.extrude(oval(0.72, n), depth: 0.001, bevel: 0.0003, bevelSegments: 1, material: "fabric.nylon:1A1A1C"),
                      Xform(translation: V3(0, -0.005, 0), rotation: simd_quatf(degrees: 90, axis: V3(1, 0, 0))).then(X))
                m.add(Prim.extrude(oval(1.0, n), depth: 0.002, bevel: 0.0005, bevelSegments: 1, material: trim),
                      Xform(translation: V3(0, -0.0004, 0), rotation: simd_quatf(degrees: 90, axis: V3(1, 0, 0))).then(X))
                // Yoke arch over the cup.
                let xm = side * (halfSpan + cupDepth * 0.45)
                let zy = cupSize.y / 2 + 0.003, ry = cupSize.x / 2 + 0.008
                let yokePath = (0...(l == 0 ? 14 : 7)).map { k -> V3 in
                    let a = Float(k) / Float(l == 0 ? 14 : 7) * .pi
                    return V3(xm, earY + sin(a) * ry, -0.006 + cos(a) * zy)
                }
                m.add(Prim.sweep(Shape2D.roundedRect(0.0065, 0.0046, radius: 0.0015, segments: l == 0 ? 2 : 1), along: yokePath, up: V3(1, 0, 0), material: trim))
                let by = earY + ry + 0.009
                m.add(Prim.roundedBox(V3(0.011, 0.020, 0.026), radius: 0.003, bevelSegments: l == 0 ? 2 : 1, material: trim), Xform(translation: V3(xm, by, -0.006)))
            }
            // Headband wires over the crown.
            let xA = halfSpan + cupDepth * 0.45
            let by0 = earY + cupSize.x / 2 + 0.008 + 0.009
            let half: [V3] = [V3(xA, by0 - 0.014, -0.006), V3(xA, by0 + 0.010, -0.006), V3(xA - 0.006, by0 + 0.030, -0.007), V3(xA - 0.018, apex - 0.030, -0.008),
                              V3(xA - 0.030, apex - 0.010, -0.008), V3(0, apex, -0.008)]
            let ctrl = half + half.dropLast().reversed().map { V3(-$0.x, $0.y, $0.z) }
            let arch = catmull(ctrl, per: l == 0 ? 4 : 2)
            for zs: Float in [-1, 1] {
                let path = arch.map { $0 + V3(0, 0, zs * 0.008) }
                m.add(Prim.tube(path, radii: path.map { _ in 0.0015 }, sides: l == 0 ? 6 : 4, seamTile: 0.02, material: "metal.chrome", capEnd: false))
            }
            // Padded crown band.
            let padPath = arch.filter { abs($0.x) < xA * 0.9 && $0.y > apex - 0.026 }.map { $0 + V3(0, 0.004, 0) }
            if padPath.count > 2 {
                let padProf = Shape2D.superellipse(0.009, 0.026, exponent: 3.2, segments: l == 0 ? 12 : 8)
                let sc = padPath.indices.map { i -> Float in let u = Float(i) / Float(padPath.count - 1); return 0.82 + 0.18 * sin(u * .pi) }
                m.add(Prim.sweep(padProf, along: padPath, up: V3(0, 1, 0), scales: sc, material: "leather.black"))
            }
            _ = rng.float(0...1)
            levels.append(m)
        }
        return LODModel(levels: levels, switchDistances: [1.2])
    }
}
