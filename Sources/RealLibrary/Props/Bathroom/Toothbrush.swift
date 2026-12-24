import simd
import Foundation

/// Manual toothbrush, 19 cm long: translucent plastic handle with a rubber thumb grip, slim angled neck and a
/// paddle head with 44 nylon bristle tufts. Lying flat along +X, head at +X, bristles up (+Y), y = 0 at the table.
public struct Toothbrush: RealAsset {
    public static let id = "toothbrush"
    public static let summary = "Toothbrush, 19 cm: blue plastic handle, rubber grip, angled neck, paddle head with 44 nylon bristle tufts."
    public static let tags = ["prop", "plastic", "rubber", "handheld", "interior"]
    public static let budget = 14_900
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 30, elevation: 32, distance: 1.1, studio: true)

    /// Handle plastic, rubber grip, bristle white and bristle accent.
    public var handle: MaterialKey = "plastic.gloss:2F7FD0"
    public var grip: MaterialKey = "rubber.silicone:15325C"
    public var bristle: MaterialKey = "plastic.matte:F4F6F8"
    public var accent: MaterialKey = "plastic.matte:2F7FD0"
    public init() {}

    private struct Station { var x: Float; var y: Float; var w: Float; var h: Float }

    /// Superellipse skin through stations (width along Z, thickness along Y); `pad` grows the skin, 0 at its ends.
    private func skin(_ st: [Station], sides: Int, pad: Float, exponent: Float, material: MaterialKey) -> Surface {
        var s = Surface(material: material)
        for (i, p) in st.enumerated() {
            let u = Float(i) / Float(st.count - 1)
            let grow = pad * sin(.pi * u)
            for k in 0...sides {
                let a = Float(k) / Float(sides) * 2 * .pi
                let ca = cos(a), sa = sin(a)
                let z = (p.w / 2 + grow) * (ca < 0 ? -1 : 1) * pow(abs(ca), 2 / exponent)
                let y = p.y + (p.h / 2 + grow) * (sa < 0 ? -1 : 1) * pow(abs(sa), 2 / exponent)
                s.add(V3(p.x, y, z), V3(0, 1, 0), V2(p.x, Float(k) / Float(sides) * 0.03))
            }
        }
        let row = UInt32(sides + 1)
        for i in 0..<(st.count - 1) { for k in 0..<sides {
            let a = UInt32(i) * row + UInt32(k)
            s.quad(a, a + 1, a + row + 1, a + row)
        }}
        s.recomputeNormals()
        s.computeTangents()
        return s
    }

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        let n = [48, 28, 14], sides = [48, 18, 10], tuftSides = [12, 8, 5]
        var levels: [Model] = []
        for l in 0..<3 {
            var m = Model(name: Self.id)
            // Centerline stations from the rounded handle end (x = 0) to the head tip (x = 0.19).
            var st: [Station] = []
            for i in 0..<n[l] {
                let u = Float(i) / Float(n[l] - 1)
                let x = u * 0.19
                // width (Z) and thickness (Y) profile along the length
                let endR = smoothstep(0, 0.012, x) , tipR = 1 - smoothstep(0.184, 0.19, x)
                var w: Float = lerp(0.0145, 0.0165, smoothstep(0.0, 0.07, x))
                w = lerp(w, 0.0075, smoothstep(0.10, 0.125, x))             // slim neck
                w = lerp(w, 0.0125, smoothstep(0.146, 0.158, x))            // paddle head
                var h: Float = lerp(0.0095, 0.0105, smoothstep(0.0, 0.06, x))
                h = lerp(h, 0.0058, smoothstep(0.10, 0.125, x))
                h = lerp(h, 0.0074, smoothstep(0.146, 0.158, x))
                // neck rises 9 mm so the head clears the table
                let y = 0.0053 + 0.009 * smoothstep(0.112, 0.150, x) + 0.0006 * sin(x * 30)
                let taper = max(0.02, sqrt(max(0, 1 - pow(1 - endR, 2))) * sqrt(max(0, 1 - pow(1 - tipR, 2))))
                st.append(Station(x: x, y: y, w: w * taper, h: h * taper))
            }
            m.add(skin(st, sides: sides[l], pad: 0, exponent: 3.2, material: handle))
            // Rubber thumb grip: sleeve over x 0.045...0.105 growing 0.9 mm.
            let gs = st.filter { $0.x >= 0.045 && $0.x <= 0.105 }
            if gs.count > 2 { m.add(skin(gs, sides: sides[l], pad: 0.0009, exponent: 3.2, material: grip)) }
            // Grip ribs: thin rings every 4 mm on the lower half of the grip.
            if false {
                var x: Float = 0.052
                while x < 0.098 {
                    let p = st.min { abs($0.x - x) < abs($1.x - x) }!
                    m.add(Prim.torus(major: 0.0001, minor: 0.0005, segments: 8, sides: 6, material: grip), Xform(translation: V3(x, p.y, 0)))
                    x += 0.004
                }
            }
            // Head tufts: 4 rows x 11 columns on the paddle top, staggered.
            let headStart: Float = 0.152, headEnd: Float = 0.1855
            let tuftR: Float = 0.0011, tuftH: Float = 0.0105
            var idx = 0
            for row in 0..<4 {
                let cols = 11
                for c in 0..<cols {
                    let tx = lerp(headStart + 0.002, headEnd - 0.002, Float(c) / Float(cols - 1))
                    let tz = (Float(row) - 1.5) * 0.0027 + (c % 2 == 0 ? 0.0005 : -0.0005)
                    // skip corner tufts on the outer rows to follow the rounded paddle
                    if (row == 0 || row == 3) && (c == 0 || c == cols - 1) { continue }
                    let p = st.min { abs($0.x - tx) < abs($1.x - tx) }!
                    let top = p.y + p.h / 2 * 0.92
                    let jx = rng.float(-0.0002...0.0002), jz = rng.float(-0.0002...0.0002)
                    let lean = Xform(translation: V3(tx + jx, top - 0.0006, tz + jz),
                                     rotation: simd_quatf(angle: rng.float(-0.06...0.06), axis: V3(1, 0, 0)) * simd_quatf(angle: rng.float(-0.06...0.06), axis: V3(0, 0, 1)))
                    let tall = tuftH * (row == 0 || row == 3 ? 0.9 : 1.0) * (c % 3 == 1 ? 1.08 : 1.0)
                    let mat = (idx % 4 == 0) ? accent : bristle
                    m.add(Prim.cylinder(radius: tuftR, height: tall, bevel: 0.0007, segments: tuftSides[l], bevelSegments: l == 0 ? 2 : 1, material: mat), lean)
                    idx += 1
                }
            }
            groundAO(&m, height: 0.008, floor: 0.75)
            let b = m.bounds
            m = m.transformed(Xform(translation: V3(-(b.min.x + b.max.x) / 2, -b.min.y, -(b.min.z + b.max.z) / 2)))
            levels.append(m)
        }
        return LODModel(levels: levels, switchDistances: [0.6, 1.8])
    }
}
