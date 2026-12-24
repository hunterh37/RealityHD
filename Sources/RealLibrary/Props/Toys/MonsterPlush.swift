import simd
import Foundation

/// Original fuzzy goblin plush toy keychain charm, 12 cm tall including the ring. Pear body, big head, long pointy side ears,
/// glossy black-and-white eyes under clearcoat domes, a wide jagged white-teeth grin, small arms and feet, short fur
/// (atlas fur material plus fuzz tufts). Faces +Z. Pivot (origin) at the center of the chrome ring loop on the head top;
/// the toy hangs down along -Y, ring top at y = +0.0107, feet at y = -0.1085.
public struct MonsterPlush: RealAsset {
    public static let id = "monster-plush"
    public static let summary = "Fuzzy goblin plush keychain 12 cm tall: pear body, big head, long ears, glossy eyes, jagged white-teeth grin, short fur, chrome ring, hangs from the ring."
    public static let tags = ["prop", "toy", "handheld"]
    public static let budget = 14_950
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 12, elevation: -4, distance: 0.55, studio: true)

    /// Fur base color (sRGB hex, pastel tan). Apps recolor the plush by changing this.
    public var furColor: UInt32 = 0xD8BC96
    /// Eye iris/pupil color (sRGB hex).
    public var pupilColor: UInt32 = 0x0B0B0D
    public init() {}

    static func hex(_ c: UInt32) -> String { String(c, radix: 16, uppercase: true).leftPad(6) }

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        let fur: MaterialKey = "fabric.velvet:" + Self.hex(furColor)
        let white: MaterialKey = "plastic.gloss:F6F4EE"
        let pupil: MaterialKey = "plastic.gloss:" + Self.hex(pupilColor)
        let mouthMat: MaterialKey = "plastic.matte:2A0D12"
        let chrome: MaterialKey = "metal.chrome"
        var levels: [Model] = []
        let hc = V3(0, -0.039, 0), ha = V3(0.037, 0.027, 0.030)
        for l in 0..<2 {
            var m = Model(name: Self.id)
            let sub = l == 0 ? 11 : 6
            // Head: eccentric ellipsoid, slightly wider at the cheeks.
            m.add(Prim.cubeSphere(subdivisions: sub, material: fur) { d in
                let cheek = 1 + 0.06 * max(0, -d.y) * (1 - abs(d.z) * 0.3)
                return hc + V3(d.x * ha.x * cheek, d.y * ha.y, d.z * ha.z * (1 + 0.04 * d.y))
            })
            // Pear body.
            let prof: [V2] = [V2(0, -0.0575), V2(0.012, -0.0575), V2(0.0215, -0.064), V2(0.029, -0.074), V2(0.0328, -0.0845),
                              V2(0.0312, -0.093), V2(0.0245, -0.0995), V2(0.013, -0.1025), V2(0, -0.1035)]
            m.add(Prim.lathe(Profile.smooth(prof, per: 1), segments: l == 0 ? 48 : 24, seamTile: 1, material: fur))
            // Ears: long, pointy, drooping outward and slightly up.
            for s: Float in [-1, 1] {
                let path = [V3(s * 0.030, -0.034, -0.002), V3(s * 0.050, -0.031, -0.005), V3(s * 0.071, -0.020, -0.011),
                            V3(s * 0.089, -0.004, -0.017), V3(s * 0.097, 0.0045, -0.020)]
                m.add(Prim.tube(path, radii: [0.0095, 0.0078, 0.0054, 0.0027, 0.0004], sides: l == 0 ? 24 : 12, seamTile: 1, material: fur, capEnd: true))
                // Inner ear: paler fuzz patch.
                m.add(Prim.tube(path.map { $0 + V3(0, 0, 0.004) }.dropFirst(1).map { $0 }, radii: [0.0058, 0.004, 0.0018, 0.0003], sides: l == 0 ? 24 : 12,
                                seamTile: 1, material: "fabric.velvet:F0D2C0", capEnd: true))
                // Arms.
                let arm = [V3(s * 0.029, -0.071, 0.003), V3(s * 0.041, -0.082, 0.009), V3(s * 0.050, -0.093, 0.014)]
                m.add(Prim.tube(arm, radii: [0.0082, 0.0068, 0.0058], sides: l == 0 ? 24 : 12, seamTile: 1, material: fur, capEnd: true))
                m.add(Prim.superellipsoid(V3(0.0125, 0.0125, 0.0125), exponent: 2, subdivisions: l == 0 ? 8 : 5, material: fur),
                      Xform(translation: V3(s * 0.0505, -0.0955, 0.0145)))
                // Feet.
                m.add(Prim.superellipsoid(V3(0.026, 0.016, 0.034), exponent: 2.2, subdivisions: l == 0 ? 10 : 6, material: fur),
                      Xform(translation: V3(s * 0.0175, -0.1005, 0.0095), rotation: simd_quatf(angle: s * -0.14, axis: V3(0, 1, 0))))
                // Eyes: wet sclera, pupil, glassy clearcoat dome.
                let ec = V3(s * 0.0195, -0.0385, 0.0238)
                m.add(Prim.cubeSphere(subdivisions: l == 0 ? 6 : 4, material: white) { d in ec + d * 0.0088 })
                let dirE = simd_normalize(V3(s * 0.12, -0.04, 1))
                m.add(Prim.cubeSphere(subdivisions: l == 0 ? 5 : 3, material: pupil) { d in ec + dirE * 0.0059 + V3(d.x * 0.0052, d.y * 0.0056, d.z * 0.0022) },
                      Xform.identity)
                m.add(Prim.cubeSphere(subdivisions: l == 0 ? 6 : 4, material: "glass.clear") { d in ec + d * 0.0094 })
                // Brow ridge fuzz.
                m.add(Prim.tube([V3(s * 0.008, -0.0285, 0.0285), V3(s * 0.020, -0.0275, 0.0268), V3(s * 0.031, -0.0305, 0.0185)],
                                radii: [0.0035, 0.0042, 0.0028], sides: l == 0 ? 24 : 10, seamTile: 1, material: fur, capEnd: true))
            }
            // Mouth cavity.
            m.add(Prim.superellipsoid(V3(0.056, 0.0185, 0.017), exponent: 2.4, subdivisions: l == 0 ? 10 : 6, material: mouthMat),
                  Xform(translation: V3(0, -0.0535, 0.0215)))
            // Jagged teeth, upper row pointing down and lower row pointing up.
            let teeth = l == 0 ? 11 : 7
            let cone: [V2] = [V2(0, 0), V2(0.0032, 0), V2(0.0027, 0.0012), V2(0.0014, 0.004), V2(0.0004, 0.0067), V2(0, 0.0072)]
            for row in 0..<2 {
                for i in 0..<teeth {
                    let t = Float(i) / Float(teeth - 1)
                    let x = (t - 0.5) * 0.047
                    let zc: Float = 0.0215 + 0.0085 * sqrt(max(0, 1 - (x / 0.0282) * (x / 0.0282))) + 0.0003
                    let big: Float = (i % 2 == 0) ? 1.0 : 0.62 + rng.float(0...0.18)
                    let up = row == 1
                    let y: Float = up ? -0.0605 : -0.0462
                    let tooth = Prim.lathe(cone, segments: l == 0 ? 8 : 5, seamTile: 1, material: white)
                    let tilt = simd_quatf(angle: -x * 5, axis: V3(0, 0, 1))
                    let flip = up ? simd_quatf(angle: 0, axis: V3(1, 0, 0)) : simd_quatf(angle: .pi, axis: V3(1, 0, 0))
                    m.add(tooth, Xform(translation: V3(x, y, zc - 0.0035), rotation: tilt * flip, scale: V3(1, big, 1)))
                }
            }
            // Fuzz tufts over head and body for a short-fur silhouette.
            let n = l == 0 ? 24 : 0
            for _ in 0..<n {
                let onHead = rng.chance(0.55)
                var d = simd_normalize(V3(rng.float(-1...1), rng.float(-1...1), rng.float(-1...1)))
                if onHead && d.z > 0.3 && d.y < 0.45 { d.z = -d.z }   // keep the face clear
                let p: V3 = onHead ? hc + V3(d.x * ha.x, d.y * ha.y, d.z * ha.z) : V3(d.x * 0.031, -0.0795 + d.y * 0.0215, d.z * 0.029)
                if !onHead && d.y > 0.8 { continue }
                let out = onHead ? simd_normalize(V3(d.x / ha.x, d.y / ha.y, d.z / ha.z)) : simd_normalize(V3(d.x, d.y * 0.6, d.z))
                let len = rng.float(0.0032...0.0055)
                m.add(Prim.tube([p - out * 0.0006, p + out * len * 0.5 + V3(0, -0.0006, 0), p + out * len + V3(0, -0.0016, 0)],
                                radii: [0.0007, 0.0005, 0.00008], sides: 4, seamTile: 1, material: fur, capEnd: true))
            }
            // Keyring: chrome cap and ring loop in the XY plane, origin at the loop center.
            m.add(Prim.cylinder(radius: 0.0062, height: 0.0042, bevel: 0.0014, segments: 32, bevelSegments: 2, material: chrome),
                  Xform(translation: V3(0, -0.0140, 0)))
            m.add(Prim.torus(major: 0.0085, minor: 0.0022, segments: 48, sides: 12, material: chrome),
                  Xform(rotation: simd_quatf(angle: .pi / 2, axis: V3(1, 0, 0))))
            levels.append(m)
        }
        return LODModel(levels: levels, switchDistances: [0.6])
    }
}

private extension String {
    func leftPad(_ n: Int) -> String { count >= n ? self : String(repeating: "0", count: n - count) + self }
}
