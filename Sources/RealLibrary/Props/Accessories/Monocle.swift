import simd
import Foundation

/// Gentleman's monocle on a fob chain, 4.4 cm across the rim and 22 cm overall. Standing as shown: the lens faces +Z in the
/// XY plane, centered on X, y = 0 at the toggle bar at the chain's lower end, lens center at y = 0.205.
/// Biconvex glass lens in a polished gold bezel with a beaded front edge, an eyelet at the rim, a drooping chain of
/// gold oval links and a small toggle bar.
public struct Monocle: RealAsset {
    public static let id = "monocle"
    public static let summary = "Monocle, 4.4 cm wide: biconvex glass lens, polished gold bezel with beaded edge, eyelet, drooping gold link chain and toggle bar."
    public static let tags = ["prop", "handheld", "metal", "glass", "decor"]
    public static let budget = 15_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 22, elevation: 8, distance: 1.35, studio: true)

    /// Bezel and chain metal.
    public var gold: MaterialKey = "metal.gold"
    /// Lens material.
    public var lensMaterial: MaterialKey = "glass.clear"
    /// Lens radius (m).
    public var lensRadius: Float = 0.0195
    /// Hanging chain length (m).
    public var chainLength: Float = 0.185
    public init() {}

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        let seg = [64, 48, 32], sides = [14, 10, 8], lens = [20, 12, 8]
        let R = lensRadius
        let cy = chainLength + 0.02
        let sway = rng.float(-0.01...0.01)
        let face = simd_quatf(angle: .pi / 2, axis: V3(1, 0, 0))   // XZ-plane torus/lathe to XY plane facing +Z
        var levels: [Model] = []
        for l in 0..<3 {
            var m = Model(name: Self.id)
            // Biconvex lens (lathe around +Y laid onto +Z).
            var prof: [V2] = []
            let n = lens[l] / 2
            for k in 0...n {
                let t = Float(k) / Float(n)
                prof.append(V2(R * t, -(0.00055 + 0.0013 * (1 - t * t))))
            }
            for k in (0...n).reversed() {
                let t = Float(k) / Float(n)
                prof.append(V2(R * t, 0.00055 + 0.0013 * (1 - t * t)))
            }
            prof[0] = V2(0, prof[0].y); prof[prof.count - 1] = V2(0, prof[prof.count - 1].y)
            m.add(Prim.lathe(prof, segments: seg[l], seamTile: 0.05, material: lensMaterial), Xform(translation: V3(0, cy, 0), rotation: face))
            // Bezel: tall band, beaded front and rear edges, inner lip.
            m.add(Prim.torus(major: R + 0.0012, minor: 0.0014, segments: seg[l], sides: sides[l], minorY: 0.0029, material: gold), Xform(translation: V3(0, cy, 0), rotation: face))
            for sgn: Float in [-1, 1] {
                m.add(Prim.torus(major: R + 0.0022, minor: 0.0009, segments: seg[l], sides: 6, material: gold),
                      Xform(translation: V3(0, cy, sgn * 0.0027), rotation: face))
                m.add(Prim.torus(major: R - 0.0001, minor: 0.0006, segments: seg[l], sides: 6, material: gold),
                      Xform(translation: V3(0, cy, sgn * 0.0012), rotation: face))
            }
            // Eyelet on the lower right of the rim.
            let ang: Float = -0.95 * .pi / 2 * 1.0
            let dir = V3(cos(ang), sin(ang), 0)
            let eye = V3(0, cy, 0) + dir * (R + 0.0042)
            m.add(Prim.superellipsoid(V3(0.0042, 0.0042, 0.0034), exponent: 2.4, subdivisions: l == 0 ? 8 : 4, material: gold), Xform(translation: V3(0, cy, 0) + dir * (R + 0.0027)))
            m.add(Prim.torus(major: 0.0027, minor: 0.00055, segments: l == 0 ? 32 : 20, sides: 8, material: gold),
                  Xform(translation: eye + dir * 0.0014, rotation: simd_quatf(angle: .pi / 2, axis: V3(1, 0, 0)) * simd_quatf(angle: -ang, axis: V3(0, 1, 0))))
            // Chain: sagging curve from the eyelet to y = 0.0075, oval links alternating 90 degrees.
            let start = eye + dir * 0.004
            let end = V3(sway, 0.0085, 0.0012)
            let path = (0...40).map { i -> V3 in
                let t = Float(i) / 40
                let drape = sin(.pi * t) * 0.011 * (1 - t)
                return V3(start.x + (end.x - start.x) * t + drape, start.y + (end.y - start.y) * pow(t, 0.92), start.z + (end.z - start.z) * t + sin(.pi * t) * 0.003)
            }
            let wire: Float = 0.0008
            let pitch = wire * 2 * 3.4
            let pts = resample(path, spacing: pitch)
            let outline = Shape2D.roundedRect(pitch + wire * 2, wire * 2 * 1.9 + wire * 2, radius: wire * 1.9, segments: l == 0 ? 3 : 2).map { V3($0.x, $0.y, 0) }
            let link = Prim.sweep(Shape2D.circle(wire, segments: l == 0 ? 5 : 4), along: outline, up: V3(0, 0, 1), closedPath: true, caps: false, material: gold)
            for i in 0..<(pts.count - 1) {
                let a = pts[i], b = pts[i + 1], d = simd_normalize(b - a)
                let roll = Float(i % 2) * .pi / 2
                m.add(link, Xform(translation: (a + b) / 2, rotation: simd_quatf(angle: roll, axis: d) * simd_quatf(from: V3(1, 0, 0), to: d)))
            }
            // Toggle bar across the lower end.
            let tb = pts[pts.count - 1]
            m.add(Prim.cylinder(radius: 0.0016, height: 0.018, bevel: 0.0007, segments: l == 0 ? 20 : 10, bevelSegments: 2, material: gold),
                  Xform(translation: tb + V3(0.009, -0.0045, 0), rotation: simd_quatf(angle: .pi / 2, axis: V3(0, 0, 1))))
            let b = m.bounds
            m = m.transformed(Xform(translation: V3(-(b.min.x + b.max.x) / 2 * 0, -b.min.y, 0)))
            levels.append(m)
        }
        return LODModel(levels: levels, switchDistances: [0.5, 1.5])
    }
}
