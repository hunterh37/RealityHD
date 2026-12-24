import simd
import Foundation

/// Hotel desk service bell, 9.5 cm across the base and 7 cm tall: round polished brass base on three rubber feet,
/// spun brass dome with a rolled lip, collar and a chrome plunger button on top. Centered on X/Z, y = 0 at the feet.
public struct ServiceBell: RealAsset {
    public static let id = "service-bell"
    public static let summary = "Desk service bell, 9.5 cm: polished brass dome and base, rolled lip, chrome plunger button, rubber feet."
    public static let tags = ["prop", "commercial", "handheld", "metal"]
    public static let budget = 10_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 28, elevation: 20, distance: 1.3, studio: true)

    /// Dome and base metal, plunger metal, feet.
    public var brass: MaterialKey = "metal.brass"
    public var chrome: MaterialKey = "metal.chrome"
    public var rubber: MaterialKey = "plastic.gloss:151515"
    /// Base radius and dome lip radius (m).
    public var baseRadius: Float = 0.0475
    public var domeRadius: Float = 0.039
    public init() {}

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        _ = rng.float()
        let seg = [44, 26, 14], bevSeg = [4, 2, 1]
        var levels: [Model] = []
        for l in 0..<3 {
            var m = Model(name: Self.id)
            let feet: Float = 0.0025
            // Base: chamfered disc with a stepped rise and a groove ring.
            let br = baseRadius
            let base: [V2] = [V2(0, feet), V2(br - 0.004, feet), V2(br - 0.0012, feet + 0.0008), V2(br, feet + 0.003), V2(br, feet + 0.0058),
                              V2(br - 0.0016, feet + 0.0082), V2(br - 0.006, feet + 0.0088), V2(br - 0.0064, feet + 0.0078), V2(br - 0.0085, feet + 0.0078),
                              V2(br - 0.0089, feet + 0.0088), V2(domeRadius + 0.003, feet + 0.0092), V2(domeRadius + 0.0016, feet + 0.0104),
                              V2(domeRadius - 0.001, feet + 0.0104), V2(0, feet + 0.0104)]
            m.add(Prim.lathe(Profile.smooth(base, per: 1), segments: seg[l], material: brass))
            // Three rubber feet.
            if l < 2 {
                for k in 0..<3 {
                    let t = Float(k) / 3 * 2 * .pi + 0.4
                    m.add(Prim.cylinder(radius: 0.0048, height: feet, bevel: 0.0008, segments: l == 0 ? 20 : 10, bevelSegments: bevSeg[l], material: rubber),
                          Xform(translation: V3(cos(t) * (br - 0.012), 0, sin(t) * (br - 0.012))))
                }
            }
            // Dome: outer skin from the lip up to the crown with a slight shoulder, plus the inner skin.
            let y0 = feet + 0.0104
            var outer: [V2] = []
            let steps = [14, 8, 5][l]
            for k in 0...steps {
                let t = Float(k) / Float(steps)
                let ang = t * (.pi / 2) * 0.98
                let r = domeRadius * cos(ang) * (1 + 0.04 * sin(t * .pi))
                let y = y0 + 0.0012 + 0.036 * pow(sin(ang), 1.0) * (1 - 0.06 * t)
                outer.append(V2(r + 0.0012, y))
            }
            outer.append(V2(0, outer.last!.y + 0.0006))
            outer.insert(V2(domeRadius + 0.0012, y0), at: 0)
            m.add(Prim.lathe(Profile.smooth(outer, per: l == 0 ? 2 : 1), segments: seg[l], material: brass))
            var inner = outer.map { V2(max(0, $0.x - 0.0016), $0.y - 0.0014) }
            inner[0] = V2(domeRadius - 0.0004, y0)
            var innerS = Prim.lathe(inner, segments: seg[l], material: brass)
            innerS = innerS.flipped()
            m.add(innerS)
            // Rolled lip.
            m.add(Prim.torus(major: domeRadius + 0.0002, minor: 0.0018, segments: seg[l], sides: l == 0 ? 8 : 5, material: brass),
                  Xform(translation: V3(0, y0 + 0.0003, 0)))
            // Collar, stem and plunger button.
            let top = outer[outer.count - 2].y
            let col: [V2] = [V2(0, top - 0.002), V2(0.0125, top - 0.002), V2(0.013, top + 0.0005), V2(0.0112, top + 0.0032), V2(0.0085, top + 0.0042), V2(0, top + 0.0042)]
            m.add(Prim.lathe(Profile.smooth(col, per: l == 0 ? 3 : 1), segments: seg[l] / 2 + 6, material: brass))
            let btn: [V2] = [V2(0, top + 0.0042), V2(0.0058, top + 0.0042), V2(0.0064, top + 0.0056), V2(0.0094, top + 0.0066), V2(0.0108, top + 0.0088),
                             V2(0.0102, top + 0.0128), V2(0.0078, top + 0.0156), V2(0.004, top + 0.0168), V2(0, top + 0.0171)]
            m.add(Prim.lathe(Profile.smooth(btn, per: l == 0 ? 2 : 1), segments: seg[l] / 2 + 6, material: chrome))
            groundAO(&m, height: 0.01, floor: 0.7)
            let b = m.bounds
            m = m.transformed(Xform(translation: V3(-(b.min.x + b.max.x) / 2, -b.min.y, -(b.min.z + b.max.z) / 2)))
            levels.append(m)
        }
        return LODModel(levels: levels, switchDistances: [0.5, 1.6])
    }
}
