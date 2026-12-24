import Foundation
import simd

/// Striker-fired 9 mm pistol, 187 mm: parkerized steel slide with rear serrations, polymer frame
/// and stippled grip, rounded trigger guard, three-dot sights. Muzzle toward +X, slide top at y = 0.015.
public struct Pistol9mm: RealAsset {
    public static let id = "pistol-9mm"
    public static let summary = "Striker-fired 9 mm pistol: parkerized slide, black polymer frame, stippled grip."
    public static let tags = ["prop", "hunting", "handheld", "metal", "plastic"]
    public static let budget = 8000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 25, elevation: 12, distance: 1.0, ground: false, studio: true)

    var slide: MaterialKey = "metal.parkerized"
    var frame: MaterialKey = "plastic.matte:1A1C1E"
    var barrel: MaterialKey = "metal.blued-steel"
    var bright: MaterialKey = "metal.bolt-bright"
    public init() {}

    /// Grip point (asset frame x, y) and muzzle, for the gun mount.
    static let grip = SIMD2<Float>(0.02, -0.07)

    public func build(seed: UInt64) -> LODModel {
        var m = Model(name: Self.id)
        func box(_ c: V3, _ s: V3, r: Float, _ mat: MaterialKey) {
            m.add(Prim.roundedBox(s, radius: r, bevelSegments: 2, material: mat), Xform(translation: c))
        }
        // Slide with ejection port step and rear serrations.
        box(V3(0.0935, -0.0145, 0), V3(0.187, 0.029, 0.0245), r: 0.0035, slide)
        for i in 0..<7 { box(V3(0.012 + Float(i) * 0.0055, -0.0145, 0), V3(0.0022, 0.022, 0.0255), r: 0.0006, frame) }
        box(V3(0.11, 0.0005, 0.0), V3(0.034, 0.0015, 0.020), r: 0.0005, barrel)
        // Barrel crown and bore.
        m.add(Prim.tube([V3(0.183, -0.012, 0), V3(0.190, -0.012, 0)], radii: [0.0065, 0.0065], sides: 18, seamTile: 0.05, material: barrel),
              .identity)
        m.add(Prim.tube([V3(0.1905, -0.012, 0), V3(0.191, -0.012, 0)], radii: [0.0045, 0.0045], sides: 14, seamTile: 0.05, material: "plastic.matte:050505"),
              .identity)
        // Sights.
        box(V3(0.178, 0.0045, 0), V3(0.006, 0.0045, 0.004), r: 0.001, frame)
        box(V3(0.014, 0.005, 0), V3(0.008, 0.005, 0.016), r: 0.001, frame)
        // Frame: dust cover with rail, then the raked grip.
        box(V3(0.112, -0.031, 0), V3(0.13, 0.018, 0.0235), r: 0.004, frame)
        for i in 0..<3 { box(V3(0.135 + Float(i) * 0.012, -0.0485, 0), V3(0.006, 0.004, 0.022), r: 0.001, frame) }
        let grip: [V2] = Shape2D.rounded([V2(0.000, -0.026), V2(0.058, -0.026), V2(0.050, -0.040), V2(0.038, -0.122),
                                          V2(-0.012, -0.124), V2(-0.010, -0.050), V2(-0.004, -0.030)], radius: 0.008)
        m.add(Prim.extrude(grip, depth: 0.029, bevel: 0.004, material: frame), .identity)
        // Magazine base plate.
        box(V3(0.013, -0.122, 0), V3(0.054, 0.006, 0.031), r: 0.002, frame)
        // Trigger guard and trigger.
        let guardPath: [V3] = [V3(0.062, -0.040, 0), V3(0.064, -0.058, 0), V3(0.082, -0.064, 0), V3(0.104, -0.060, 0), V3(0.110, -0.044, 0)]
        m.add(Prim.tube(guardPath, radii: Array(repeating: 0.0035, count: guardPath.count), sides: 10, seamTile: 0.05, material: frame), .identity)
        box(V3(0.074, -0.038, 0), V3(0.005, 0.018, 0.006), r: 0.0018, frame)
        // Slide stop and takedown lever.
        box(V3(0.090, -0.030, 0.0125), V3(0.022, 0.004, 0.002), r: 0.0008, bright)
        return LODModel(m)
    }
}
