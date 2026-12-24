import simd
import Foundation

/// Floor lectern, 0.62 m wide, 0.52 m deep, reading surface 1.0 to 1.1 m: walnut veneer column on a stepped plinth,
/// raised front panel with a brass plaque, built-up cornice, reading slope of 16 degrees with a book lip, chrome gooseneck microphone.
/// Front (reader side, lip, plaque) faces +Z.
public struct Lectern: RealAsset {
    public static let id = "lectern"
    public static let summary = "Floor lectern 1.3 m with mic: walnut veneer column, plinth, sloped reading top with lip, brass plaque, chrome gooseneck microphone."
    public static let tags = ["prop", "office", "furniture", "wood", "interior"]
    public static let budget = 12000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 30, elevation: 14, distance: 1.0, studio: true)

    /// Veneer for the cabinet.
    public var wood: MaterialKey = "wood.veneer-walnut"
    /// Plaque and trim metal.
    public var brass: MaterialKey = "metal.brass"
    /// Microphone metal.
    public var chrome: MaterialKey = "metal.chrome"
    /// Reading slope (degrees).
    public var slope: Float = 16
    /// Top width and depth (m).
    public var topWidth: Float = 0.62
    public var topDepth: Float = 0.52
    /// Column height from floor to under the top (m).
    public var columnTop: Float = 1.0
    public init() {}

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        var m = Model(name: Self.id)
        let cw: Float = 0.46, cd: Float = 0.36            // column footprint
        let r: Float = 0.004
        // Plinth: toe board, then base moulding.
        m.add(Prim.roundedBox(V3(0.56, 0.05, 0.46), radius: 0.008, bevelSegments: 3, material: wood), Xform(translation: V3(0, 0.025, 0)))
        m.add(Prim.roundedBox(V3(0.50, 0.045, 0.40), radius: 0.008, bevelSegments: 3, material: wood), Xform(translation: V3(0, 0.0725, 0)))
        // Column: slightly flared loft, rounded-rect rings.
        let rings: [[V3]] = [(0.095, cw, cd), (0.35, cw, cd), (0.9, cw * 1.0, cd * 1.0), (columnTop - 0.035, cw + 0.012, cd + 0.012)].map {
            Prim.ring(Shape2D.roundedRect($0.1, $0.2, radius: 0.012, segments: 6), y: $0.0)
        }
        m.add(Prim.loft(rings, capStart: true, capEnd: true, material: wood))
        // Cornice: stepped mouldings under the top.
        m.add(Prim.roundedBox(V3(cw + 0.05, 0.022, cd + 0.05), radius: 0.008, bevelSegments: 3, material: wood), Xform(translation: V3(0, columnTop - 0.024, 0)))
        m.add(Prim.roundedBox(V3(cw + 0.095, 0.02, cd + 0.095), radius: 0.008, bevelSegments: 3, material: wood), Xform(translation: V3(0, columnTop - 0.003, 0)))
        // Raised panels on front and back, with a bead frame.
        for sgn: Float in [1, -1] {
            let z = sgn * (cd / 2 - 0.001)
            let q = simd_quatf(degrees: sgn > 0 ? 0 : 180, axis: V3(0, 1, 0))
            m.add(Prim.extrude(Shape2D.roundedRect(0.34, 0.66, radius: 0.012, segments: 6), depth: 0.008, bevel: 0.0025, bevelSegments: 2, material: wood),
                  Xform(translation: V3(0, 0.54, z + sgn * 0.003), rotation: q))
            m.add(Prim.extrude(Shape2D.roundedRect(0.29, 0.61, radius: 0.008, segments: 6), depth: 0.008, bevel: 0.003, bevelSegments: 2, material: wood),
                  Xform(translation: V3(0, 0.54, z + sgn * 0.0075), rotation: q))
        }
        // Brass plaque on the front panel.
        m.add(Prim.roundedBox(V3(0.13, 0.065, 0.004), radius: 0.0012, bevelSegments: 2, material: brass),
              Xform(translation: V3(0, 0.66, cd / 2 + 0.0105)).jittered(&rng, deg: 0.17, offset: 0))
        // Reading top: tilted slab, lip, underside crown, all placed in the slab frame.
        let q = simd_quatf(degrees: slope, axis: V3(1, 0, 0))
        let topY = columnTop + 0.034
        let at = { (p: V3) -> V3 in q.act(p) + V3(0, topY, 0) }
        m.add(Prim.roundedBox(V3(topWidth, 0.034, topDepth), radius: 0.007, bevelSegments: 3, material: wood), Xform(translation: at(.zero), rotation: q))
        m.add(Prim.roundedBox(V3(topWidth - 0.018, 0.03, 0.026), radius: 0.008, bevelSegments: 3, material: wood),
              Xform(translation: at(V3(0, 0.03, topDepth / 2 - 0.02)), rotation: q))
        m.add(Prim.roundedBox(V3(topWidth - 0.05, 0.02, topDepth - 0.06), radius: 0.005, bevelSegments: 3, material: wood),
              Xform(translation: at(V3(0, -0.026, 0)), rotation: q))
        // Chrome gooseneck: flange on the slab, collar, bending neck, microphone capsule.
        let base = at(V3(0.2, 0.017, -0.12))
        m.add(turned([(0, 0), (0.026, 0), (0.028, 0.002), (0.028, 0.006), (0.02, 0.012), (0.011, 0.016), (0.0085, 0.02), (0, 0.02)],
                     segments: 48, material: chrome, seamTile: 0.08), Xform(translation: base - V3(0, 0.0, 0)))
        let neck: [V3] = catmull([V3(0.0, 0.02, 0), V3(0.0, 0.1, 0.0), V3(-0.006, 0.19, 0.01), V3(-0.045, 0.26, 0.04),
                                  V3(-0.1, 0.275, 0.085), V3(-0.14, 0.255, 0.12)].map { $0 + base }, per: 10)
        m.add(Prim.tube(neck, radii: Array(repeating: 0.0052, count: neck.count), sides: 24, seamTile: 0.04, material: chrome, capEnd: true))
        // Ribbed lower segments: the gooseneck reads as coiled wire.
        let coil = Array(neck.prefix(18))
        m.add(Prim.tube(coil, radii: Array(repeating: 0.0062, count: coil.count), sides: 24, seamTile: 0.012, material: "metal.satin-aluminum", capEnd: true))
        let end = neck[neck.count - 1], dir = simd_normalize(neck[neck.count - 1] - neck[neck.count - 4])
        let qm = simd_quatf(from: V3(0, 1, 0), to: dir)
        m.add(turned([(0, 0), (0.0075, 0), (0.0095, 0.003), (0.0095, 0.012), (0.012, 0.016), (0.0125, 0.026), (0.0115, 0.044), (0.0085, 0.056),
                      (0.0045, 0.062), (0, 0.064)], segments: 48, material: "plastic.matte:1A1B1D", seamTile: 0.03),
              Xform(translation: end - dir * 0.002, rotation: qm))
        m.add(turned([(0.0098, 0.012), (0.0122, 0.0128), (0.0128, 0.0155), (0.0122, 0.018), (0.0098, 0.0185)], segments: 40, material: chrome, seamTile: 0.03),
              Xform(translation: end - dir * 0.002, rotation: qm))
        groundAO(&m, height: 0.2)
        return LODModel(m)
    }
}
