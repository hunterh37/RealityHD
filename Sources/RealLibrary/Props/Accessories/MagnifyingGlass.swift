import simd
import Foundation

/// Handheld detective magnifying glass, 9 cm lens and 19 cm overall. Upright in the XY plane, lens facing +Z, pivot at
/// the lens center (origin). The handle hangs below along -Y: chrome neck and ferrule, turned walnut grip with
/// grooves, rounded end cap. Chrome rim ring with a beaded front and rear edge, convex tinted glass lens.
public struct MagnifyingGlass: RealAsset {
    public static let id = "magnifying-glass"
    public static let summary = "Detective magnifying glass: 9 cm convex tinted glass lens in a chrome rim ring, chrome neck and ferrule, ~10 cm turned walnut handle."
    public static let tags = ["prop", "tool", "handheld", "glass", "metal"]
    public static let budget = 15_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 25, elevation: 14, distance: 1.0, ground: false, studio: true)

    /// Rim and ferrule metal.
    public var chrome: MaterialKey = "metal.chrome"
    /// Handle wood.
    public var wood: MaterialKey = "wood.walnut"
    /// Lens glass.
    public var glass: MaterialKey = "glass.tinted"
    /// Lens radius (m).
    public var lensRadius: Float = 0.045
    /// Handle length (m).
    public var handleLength: Float = 0.078
    public init() {}

    public func build(seed: UInt64) -> LODModel {
        let seg = [64, 40, 24], sides = [24, 16, 10], rings = [8, 6, 5], hs = [40, 28, 16]
        let R = lensRadius, H = handleLength
        let face = simd_quatf(angle: .pi / 2, axis: V3(1, 0, 0))
        let down = simd_quatf(angle: .pi, axis: V3(0, 0, 1))
        var levels: [Model] = []
        for l in 0..<3 {
            var m = Model(name: Self.id)
            // Convex lens: both faces domed, thin edge.
            let n = rings[l]
            var prof: [V2] = []
            for k in 0...n { let t = Float(k) / Float(n); prof.append(V2((R - 0.0008) * t, -(0.0016 + 0.0042 * (1 - t * t)))) }
            for k in (0...n).reversed() { let t = Float(k) / Float(n); prof.append(V2((R - 0.0008) * t, 0.0016 + 0.0042 * (1 - t * t))) }
            prof[0] = V2(0, prof[0].y); prof[prof.count - 1] = V2(0, prof[prof.count - 1].y)
            m.add(Prim.lathe(prof, segments: seg[l], seamTile: 0.05, material: glass), Xform(rotation: face))
            // Rim: oval-section band plus beaded front and rear edges and an inner lip.
            m.add(Prim.torus(major: R + 0.0018, minor: 0.0034, segments: seg[l], sides: sides[l], minorY: 0.0052, material: chrome), Xform(rotation: face))
            for sgn: Float in [-1, 1] {
                m.add(Prim.torus(major: R + 0.0032, minor: 0.0012, segments: seg[l], sides: 10, material: chrome), Xform(translation: V3(0, 0, sgn * 0.0046), rotation: face))
                m.add(Prim.torus(major: R - 0.0006, minor: 0.0008, segments: seg[l], sides: 8, material: chrome), Xform(translation: V3(0, 0, sgn * 0.0022), rotation: face))
            }
            // Neck: chrome cone from the rim bottom into the ferrule, built along +Y then flipped to hang down.
            let neckTop = -(R + 0.0030), neckLen: Float = 0.014, nb = neckTop - neckLen
            var neck: [V2] = [V2(0, 0)]
            for k in 0...12 { let t = Float(k) / 12; neck.append(V2(0.0042 + 0.0046 * t * t, neckLen * t)) }
            neck.append(V2(0, neckLen))
            m.add(Prim.lathe(neck, segments: hs[l], seamTile: 0.05, material: chrome), Xform(translation: V3(0, neckTop, 0), rotation: down))
            // Ferrule collar and turned wood grip, built along local +Y then flipped to hang down.
            let y0 = nb - 0.010
            var wprof: [V2] = [V2(0, 0)]
            let N = 36
            for k in 0...N {
                let t = Float(k) / Float(N)
                var r = 0.0086 + 0.0042 * sin(.pi * pow(t, 0.8)) + 0.0006 * t
                r -= 0.0012 * smoothGroove(t, 0.30) + 0.0010 * smoothGroove(t, 0.72) + 0.0008 * smoothGroove(t, 0.80)
                if t > 0.93 { let e = (t - 0.93) / 0.07; r *= (1 - e * e * e * e).squareRoot() }
                wprof.append(V2(r, H * t))
            }
            wprof.append(V2(0, H))
            m.add(Prim.lathe(wprof, segments: hs[l], seamTile: 0.08, material: wood, swapUV: true), Xform(translation: V3(0, y0, 0), rotation: down))
            m.add(Prim.cylinder(radius: 0.0098, height: 0.011, bevel: 0.0014, segments: hs[l], bevelSegments: 3, material: chrome),
                  Xform(translation: V3(0, y0, 0)))
            levels.append(m)
        }
        return LODModel(levels: levels, switchDistances: [0.5, 1.5])
    }

    private func smoothGroove(_ t: Float, _ c: Float) -> Float { let d = (t - c) / 0.018; return exp(-d * d) }
}
