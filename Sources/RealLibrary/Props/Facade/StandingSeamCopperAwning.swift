import simd
import Foundation

/// Contemporary standing-seam copper awning: five pans with raised seams (`FL.pans`), rolled drip hem and
/// side edges, patinated head flashing, three tube trusses on wall plates with bolts. Wall plane z = 0.
public struct StandingSeamCopperAwning: RealAsset {
    public static let id = "standing-seam-copper-awning"
    public static let summary = "Standing-seam copper awning, 2.0 x 1.0 m: five pans with raised seams, rolled drip hem, tube frame, wall plate."
    public static let tags = ["prop", "architecture", "facade", "trim", "metal"]
    public static let budget = 8000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 30, elevation: 22, distance: 1.0)

    public var width: Float = 2.0
    public var projection: Float = 0.98
    public var copper: MaterialKey = "metal.copper"
    public var aged: MaterialKey = "metal.bronze-weathered"
    public var patina: MaterialKey = "metal.copper-patina"
    public var steel: MaterialKey = "metal.steel"
    public init() {}

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        var m = Model(name: Self.id)
        let hw = width / 2 - 0.01, P = projection
        let yBack: Float = 0.512, yFront: Float = 0.17
        let a0 = V3(-hw, yFront, P), a1 = V3(hw, yFront, P)
        let b0 = V3(-hw, yBack, 0.012), b1 = V3(hw, yBack, 0.012)
        let pans: [MaterialKey] = [copper, copper, copper, copper, copper]
        FL.pans(&m, a0: a0, a1: a1, b0: b0, b1: b1, count: 5, thick: 0.003, { pans[$0 % pans.count] }, seam: copper, seamR: 0.011)
        // Verdigris staining along each seam and above the hem, thin flat strips on the pan.
        let seamDir = simd_normalize(b0 - a0)
        let nrm0 = simd_normalize(simd_cross(a1 - a0, (b0 + b1) / 2 - (a0 + a1) / 2))
        let nn = nrm0.y < 0 ? -nrm0 : nrm0
        for i in 1..<5 {
            let t = Float(i) / 5
            let base = simd_mix(a0, a1, V3(repeating: t))
            let len = rng.float(0.2...0.45)
            let c = base + seamDir * (len / 2 + 0.01) + nn * 0.0035
            let ang = atan2(seamDir.y, seamDir.z) * 180 / .pi
            FA.box(&m, V3(0.022, 0.0012, len), c + V3(0.016, 0, 0), patina, r: 0.0003, rot: FA.q(-ang, FA.X))
        }
        // Pan plane normal, used to stand the edge rolls on the surface.
        let up = simd_normalize(simd_cross(a1 - a0, (b0 + b1) / 2 - (a0 + a1) / 2))
        let n = up.y < 0 ? -up : up
        // Rolled drip hem and rolled side edges.
        FA.rod(&m, a0 + n * 0.004, a1 + n * 0.004, r: 0.0115, copper, sides: 12)
        for s: Float in [-1, 1] {
            let ax = V3(s * hw, yFront, P), bx = V3(s * hw, yBack, 0.012)
            FA.rod(&m, ax + n * 0.004, bx + n * 0.004, r: 0.0095, copper, sides: 10)
        }
        // Drip fascia folded down from the hem.
        FA.box(&m, V3(width - 0.02, 0.04, 0.005), V3(0, yFront - 0.024, P + 0.0), copper, r: 0.0015)
        // End caps: wedge cheeks closing both sides, folded from copper with a rolled lower edge.
        for sx: Float in [-1, 1] {
            let cheek: [V2] = [V2(0.0, 0.125), V2(P - 0.01, 0.125), V2(P - 0.01, yFront - 0.012), V2(0.0, yBack - 0.04)]
            FA.side(&m, cheek, thick: 0.004, at: V3(sx * (hw + 0.003), 0, 0), sx > 0 ? copper : aged, bevel: 0.0012)
            FA.rod(&m, V3(sx * (hw + 0.003), 0.125, 0.0), V3(sx * (hw + 0.003), 0.125, P - 0.01), r: 0.0065, copper, sides: 8)
            FA.rod(&m, V3(sx * (hw + 0.003), 0.125, P - 0.01), V3(sx * (hw + 0.003), yFront - 0.012, P - 0.01), r: 0.0055, copper, sides: 8)
            // Rain streaks down the cheek.
            for k in 0..<3 {
                FA.box(&m, V3(0.0016, rng.float(0.05...0.16), 0.007), V3(sx * (hw + 0.0055), 0.3 - Float(k) * 0.035, 0.18 + Float(k) * 0.3), patina, r: 0.0005)
            }
        }
        // Head flashing: patinated sheet folded over the pan tops at the wall, with a cap bead.
        FA.box(&m, V3(width, 0.09, 0.008), V3(0, yBack - 0.045 + 0.0, 0.004), patina, r: 0.002)
        FA.rod(&m, V3(-hw, yBack - 0.0, 0.01), V3(hw, yBack - 0.0, 0.01), r: 0.006, patina, sides: 8)
        // Trusses: wall bar, lower strut, upper rail under the pans, front gusset.
        for x in [-0.82, 0.0, 0.82] as [Float] {
            FA.box(&m, V3(0.055, 0.46, 0.01), V3(x, 0.255, 0.005), steel, r: 0.002)
            FA.rod(&m, V3(x, 0.04, 0.012), V3(x, 0.155, P - 0.04), r: 0.0095, steel, sides: 10)
            FA.rod(&m, V3(x, yBack - 0.03, 0.012), V3(x, yFront - 0.015, P - 0.02), r: 0.0085, steel, sides: 10)
            FA.box(&m, V3(0.05, 0.05, 0.007), V3(x, 0.153, P - 0.035), steel, r: 0.002)
            for y in [0.07, 0.2, 0.34, 0.44] as [Float] {
                hexBolt(&m, at: V3(x, y, 0.01), normal: FA.Z, size: 0.013, material: "metal.bolt-bright")
            }
        }
        // Streak of green verdigris below the hem at one seam, a stained drip line.
        FA.box(&m, V3(0.01, 0.12, 0.002), V3(rng.float(-0.4...0.4), yFront - 0.07, P - 0.002), patina, r: 0.0008)
        groundAO(&m, height: 0.05, floor: 0.9)
        return LODModel(FC.place(m))
    }
}
