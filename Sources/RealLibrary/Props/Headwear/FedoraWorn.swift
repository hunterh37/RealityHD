import simd
import Foundation

/// Felt fedora in its worn pose (57 cm head size): front +Z, +Y up, origin at the centre of the head opening
/// on the rim plane. Opening 0.19 m long x 0.165 m wide, crown 0.115 m with a centre dent and front pinches,
/// 6 cm brim snapped down at the front, grosgrain band with a bow on the wearer's left (+X), leather sweatband.
public struct FedoraWorn: RealAsset {
    public static let id = "fedora-worn"
    public static let summary = "Felt fedora in worn pose: pinched dented crown, 6 cm snap brim, grosgrain band with side bow, leather sweatband."
    public static let tags = ["prop", "headwear", "worn", "fabric", "leather"]
    public static let budget = 12500
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 40, elevation: 22, distance: 0.9, ground: false, studio: true)

    /// Felt colour (sRGB hex).
    public var feltColor: UInt32 = 0x7A6650
    /// Ribbon colour (sRGB hex).
    public var ribbonColor: UInt32 = 0x1A1B1F
    public init() {}

    public func build(seed: UInt64) -> LODModel {
        LODModel(levels: [model(lod: 0), model(lod: 1)], switchDistances: [4])
    }

    // Outer half axes at the crown base (m): opening 0.19 x 0.165 plus felt, lining and sweatband.
    static let ax: Float = 0.0875, az: Float = 0.100, crownH: Float = 0.115, wallH: Float = 0.085

    func model(lod: Int) -> Model {
        let felt = MaterialKey("fabric.felt:" + String(format: "%06X", feltColor))
        let ribbon = MaterialKey("fabric.grosgrain:" + String(format: "%06X", ribbonColor))
        let lining: MaterialKey = "fabric.grosgrain:3A2E26", leather: MaterialKey = "leather.tan"
        let ax = Self.ax, az = Self.az, H = Self.crownH, Hw = Self.wallH
        let N = lod == 0 ? 64 : 32
        var m = Model(name: Self.id)

        func sm(_ e0: Float, _ e1: Float, _ x: Float) -> Float { let t = max(0, min(1, (x - e0) / (e1 - e0))); return t * t * (3 - 2 * t) }
        func rfWall(_ y: Float) -> Float { 1 - 0.06 * pow(max(0, min(1, y / Hw)), 1.5) }
        /// Crown point: oval scaled by rf, with the front pinches and the centre dent. a = 0 is +X, front is +Z.
        func crown(_ rf: Float, _ y0: Float, _ a: Float, inset: Float = 0) -> V3 {
            var x = (ax - inset) * rf * cos(a)
            let z = -(az - inset) * rf * sin(a)
            let w = sm(0.07, 0.1, y0), front = sm(0.05, 0.95, z / az)
            x *= (1 - 0.2 * w * front) * (1 - 0.05 * front * sm(0.02, 0.08, y0))
            let dent = 0.018 * (0.65 + 0.35 * front)
            return V3(x, y0 - dent * w * exp(-pow(x / 0.017, 2)), z)
        }
        /// Outer profile (rf, y) bottom to top: tapered wall, then a boxy rounded shoulder to the flat top.
        var prof: [V2] = []
        let wRows = lod == 0 ? 8 : 4, sRows = lod == 0 ? 12 : 6
        for i in 0...wRows { let y = Hw * Float(i) / Float(wRows); prof.append(V2(rfWall(y), y)) }
        let phiMax: Float = 87.4 * .pi / 180
        for j in 1...sRows {
            let phi = phiMax * sin(Float(j) / Float(sRows) * .pi / 2)
            prof.append(V2(0.94 * pow(cos(phi), 0.667), Hw + (H - Hw) * pow(sin(phi), 0.667)))
        }
        func ringAt(_ p: V2, inset: Float) -> [V3] {
            let y = inset > 0 ? p.y - 0.0025 * sm(0.08, 0.115, p.y) : p.y
            return (0..<N).map { crown(p.x, y, 2 * .pi * Float($0) / Float(N), inset: inset) }
        }
        m.add(Prim.loft(prof.map { ringAt($0, inset: 0) }, capEnd: true, material: felt))
        m.add(Prim.loft(prof.reversed().map { ringAt($0, inset: 0.003) }, capStart: true, material: lining))

        // Brim: underside from the opening edge out, rolled edge, top back to the crown. Snapped down at the front,
        // curled up at the sides.
        func brim(_ d: Float, _ dy: Float, _ a: Float) -> V3 {
            let front = max(0, -sin(a)), back = max(0, sin(a)), side = cos(a) * cos(a)
            let s = max(0, d) / 0.06
            let y = dy + 0.009 * s * s * side - 0.027 * pow(s, 1.7) * pow(front, 1.3) + 0.005 * s * s * back
            return V3((ax + d) * cos(a), y, -(az + d) * sin(a))
        }
        var path: [(Float, Float)] = [(-0.003, -0.0013)]
        let bs = lod == 0 ? 10 : 5
        for i in 0...bs { path.append((0.06 * Float(i) / Float(bs), -0.0013)) }
        path += [(0.0606, -0.0007), (0.0611, 0), (0.0606, 0.0007)]
        for i in stride(from: bs, through: 0, by: -1) { path.append((0.06 * Float(i) / Float(bs), 0.0013)) }
        m.add(Prim.loft(path.map { p in (0..<N).map { brim(p.0, p.1, 2 * .pi * Float($0) / Float(N)) } }, material: felt))

        // Leather sweatband inside the opening, showing below the rim; grosgrain band outside.
        let sweatPath = (0..<N).map { crown(rfWall(0.006), 0.006, 2 * .pi * Float($0) / Float(N), inset: 0.0035) }
        m.add(Prim.sweep(Shape2D.roundedRect(0.032, 0.0018, radius: 0.0007, segments: 1), along: sweatPath, up: .up, closedPath: true, material: leather))
        let bandPath = (0..<N).map { crown(rfWall(0.02), 0.02, 2 * .pi * Float($0) / Float(N), inset: -0.0013) }
        m.add(Prim.sweep(Shape2D.roundedRect(0.03, 0.0016, radius: 0.0006, segments: 1), along: bandPath, up: .up, closedPath: true, material: ribbon))

        // Bow on the left side, slightly forward of centre.
        let a0: Float = -0.18
        let P = crown(rfWall(0.02), 0.02, a0, inset: -0.0013)
        let nrm = simd_normalize(V3(P.x / (ax * ax), 0, P.z / (az * az)))
        let tan = simd_normalize(simd_cross(.up, nrm))
        let r0 = facing(nrm)
        let h0 = r0.inverse.act(tan)
        let rot = r0 * simd_quatf(angle: atan2(-h0.z, h0.x), axis: .up)
        let down = rot.inverse.act(V3(0, -1, 0))
        let sz: Float = down.z > 0 ? 1 : -1
        let sub = lod == 0 ? 6 : 4
        for sx: Float in [-1, 1] {
            m.add(Prim.superellipsoid(V3(0.028, 0.0055, 0.015), exponent: 2.6, subdivisions: sub, material: ribbon),
                  Xform(translation: P + nrm * 0.0042 + rot.act(V3(sx * 0.0145, 0, 0)), rotation: rot * simd_quatf(angle: sx * 0.32, axis: .up)))
            m.add(Prim.roundedBox(V3(0.0105, 0.0022, 0.019), radius: 0.0008, bevelSegments: 1, material: ribbon),
                  Xform(translation: P + nrm * 0.0034 + rot.act(V3(sx * 0.004, 0, sz * 0.0075)), rotation: rot * simd_quatf(angle: sx * 0.22, axis: .up)))
        }
        m.add(Prim.superellipsoid(V3(0.011, 0.008, 0.013), exponent: 2.4, subdivisions: sub, material: ribbon),
              Xform(translation: P + nrm * 0.0048, rotation: rot))
        return m
    }
}
