import simd
import Foundation

/// Tissue box, 24 x 12 x 12 cm: printed cardboard carton with a lid opening cut as an oval, plastic film window
/// with a slit, and two pulled tissues with soft folds fanning out of the slit. Base y = 0, centered on X/Z,
/// opening on top (+Y), long side along X.
public struct TissueBox: RealAsset {
    public static let id = "tissue-box"
    public static let summary = "Tissue box, 24 x 12 x 12 cm: printed cardboard cube with oval opening, plastic film window, pulled tissue with soft folds."
    public static let tags = ["prop", "paper", "plastic", "handheld", "interior"]
    public static let budget = 11_500
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 30, elevation: 28, distance: 0.8, studio: true)

    /// Carton size in meters (x length, y height, z depth). The pulled tissue rises about 9 cm above it.
    public var size = V3(0.24, 0.12, 0.12)
    /// Half axes of the lid opening (m).
    public var opening = V2(0.078, 0.026)
    /// Carton print, wave band print, tissue and film materials.
    public var carton: MaterialKey = "paper.sheet:6FB7D9"
    public var band: MaterialKey = "paper.sheet:2E6FA8"
    public var label: MaterialKey = "paper.sheet:FFFFFF"
    public var tissue: MaterialKey = "paper.sheet:FFFFFF"
    public var film: MaterialKey = "plastic.pvc-clear"
    public init() {}

    /// Flat ring between a superellipse outer loop and an ellipse inner loop (matched by angle), facing +Y at height y.
    private func annulus(outer: V2, outerExp: Float, inner: V2, innerExp: Float, y: Float, dropInner: Float, n: Int, material: MaterialKey) -> Surface {
        func pt(_ h: V2, _ e: Float, _ a: Float) -> V2 {
            let c = cos(a), s = sin(a)
            func sp(_ v: Float) -> Float { (v < 0 ? -1 : 1) * pow(abs(v), 2 / e) }
            return V2(sp(c) * h.x, sp(s) * h.y)
        }
        let rings: [[V3]] = (0..<4).map { i in
            (0..<n).map { k -> V3 in
                let a = Float(k) / Float(n) * 2 * .pi
                let o = pt(outer, outerExp, a), q = pt(inner, innerExp, a)
                let p = i < 2 ? o : (i == 2 ? q : q * 0.97)
                return V3(p.x, y - (i == 3 ? dropInner : 0), -p.y)
            }
        }
        var s = Prim.loft(rings, material: material)
        s.uvs = s.positions.map { V2($0.x, $0.z) }
        s.computeTangents()
        return s
    }

    /// Pulled tissue: a double-sided sheet gathered at the slit, fanning out and falling forward with fold waves.
    private func sheet(seed: Float, lean: Float, height: Float, width: Float, nu: Int, nv: Int, shift: V3, yaw: Float) -> Surface {
        var top = Surface(material: tissue)
        var back = Surface(material: tissue)
        func pos(_ iu: Int, _ iv: Int) -> V3 {
            let u = Float(iu) / Float(nu) * 2 - 1, v = Float(iv) / Float(nv)
            let fan = 0.018 + (width * 0.5 - 0.018) * pow(v, 0.8)
            let folds = (0.0045 * sin(u * 9 + seed + v * 3) + 0.0025 * sin(u * 21 + seed * 2 - v * 5)) * (0.3 + v)
            let hem = 0.006 * sin(u * 5.5 + seed) * smoothstep(0.85, 1, v) + 0.004 * sin(u * 14 + seed * 3) * smoothstep(0.9, 1, v)
            let x = u * fan
            let y = v * height + hem - 0.006 * u * u * v
            let z = lean * v * v + folds + 0.012 * sin(v * 3 + seed) * v * 0.5
            let c = cos(yaw), sn = sin(yaw)
            return V3(x * c - z * sn, y, x * sn + z * c) + shift
        }
        for iv in 0...nv { for iu in 0...nu {
            let p = pos(iu, iv)
            top.add(p, V3(0, 0, 1), V2(p.x, p.y)); back.add(p, V3(0, 0, -1), V2(p.x, p.y))
        }}
        let row = UInt32(nu + 1)
        for iv in 0..<UInt32(nv) { for iu in 0..<UInt32(nu) {
            let a = iv * row + iu
            top.quad(a, a + 1, a + row + 1, a + row)
            back.quad(a, a + row, a + row + 1, a + 1)
        }}
        top.recomputeNormals(); back.recomputeNormals()
        back.deform { $0 }
        var all = top
        all.append(back.transformed(Xform(translation: .zero)))
        all.computeTangents()
        return all
    }

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        func level(_ lod: Int) -> Model {
            var m = Model(name: Self.id)
            let H = size.y, hx = size.x / 2, hz = size.z / 2
            let n = [64, 36, 20][lod]
            m.add(Prim.roundedBox(V3(size.x, H - 0.003, size.z), radius: 0.004, bevelSegments: [3, 2, 1][lod], material: carton), Xform(translation: V3(0, (H - 0.003) / 2, 0)))
            // Lid with oval opening, dropping into a rolled cardboard lip.
            m.add(annulus(outer: V2(hx - 0.0035, hz - 0.0035), outerExp: 12, inner: opening, innerExp: 2, y: H - 0.0006, dropInner: 0.0016, n: n, material: carton))
            // Plastic film with a slit, sitting just under the lid.
            m.add(annulus(outer: opening * 1.12, outerExp: 2, inner: V2(0.052, 0.0045), innerExp: 2, y: H - 0.0034, dropInner: 0, n: n, material: film))
            // Printed panels: white label and wave band on both long faces and the ends.
            for side: Float in [-1, 1] {
                m.add(Prim.extrude(Shape2D.roundedRect(0.17, 0.062, radius: 0.012, segments: 4), depth: 0.0004, bevel: 0.00012, bevelSegments: 1, material: label),
                      Xform(translation: V3(0, H * 0.5 + 0.003, side * (hz + 0.0001))))
                m.add(Prim.extrude(Shape2D.roundedRect(0.226, 0.014, radius: 0.004, segments: 3), depth: 0.0004, bevel: 0.00012, bevelSegments: 1, material: band),
                      Xform(translation: V3(0, 0.014, side * (hz + 0.0001))))
                m.add(Prim.extrude(Shape2D.roundedRect(0.11, 0.014, radius: 0.004, segments: 3), depth: 0.0004, bevel: 0.00012, bevelSegments: 1, material: band),
                      Xform(translation: V3(0, H - 0.014, side * (hz + 0.0001))))
            }
            let tn = [(36, 26), (20, 14), (12, 8)][lod]
            let slitZ = rng.float(-0.001...0.001)
            m.add(sheet(seed: 1.3, lean: 0.045, height: 0.105, width: 0.15, nu: tn.0, nv: tn.1, shift: V3(0.006, H - 0.012, slitZ), yaw: 0.12))
            m.add(sheet(seed: 4.1, lean: -0.03, height: 0.075, width: 0.13, nu: tn.0, nv: tn.1, shift: V3(-0.012, H - 0.012, slitZ - 0.001), yaw: -0.2))
            groundAO(&m)
            return m
        }
        return LODModel(levels: [level(0), level(1), level(2)], switchDistances: [0.7, 2])
    }
}
