import simd
import Foundation

/// 2026 concept smart glasses, 147 mm across the hinge pods and 132 mm from hinge to temple tip, worn pose:
/// lenses in the XY plane facing +Z, temples running back along -Z, centered on X, y = 0 at the bottom of the lens frame,
/// z = 0 at the middle of the front rim. Satin titanium squircle frames, clear waveguide lenses with a lit grating patch
/// at the upper outer corner, hinge pods with a camera window and privacy LED on one side and a three-dot depth sensor
/// array on the other, a bridge with silicone nose pads, and tapered temples that carry the battery with a pear mark
/// inlaid on the outer face.
public struct PearSmartGlasses: RealAsset {
    public static let id = "pear-smart-glasses"
    public static let summary = "2026 concept smart glasses, 15 cm wide: satin titanium squircle frame, waveguide lenses with a lit display patch, camera and depth sensor pods, silicone nose pads and battery temples with a pear mark."
    public static let tags = ["prop", "electronics", "glass", "metal", "headwear", "worn"]
    public static let budget = 14_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 26, elevation: 12, distance: 0.42, studio: true)

    /// Frame metal.
    public var frame: MaterialKey = "metal.titanium-satin"
    /// Lens glass.
    public var lens: MaterialKey = "glass.waveguide"
    /// Display grating patch.
    public var display: MaterialKey = "emissive.hud-cyan"
    /// Pods and sensor windows.
    public var window: MaterialKey = "screen.off"
    /// Nose pads and ear tips.
    public var silicone: MaterialKey = "rubber.silicone:D6D9DD"
    /// Pear mark inlay.
    public var mark: MaterialKey = "plastic.gloss:F2F2F0"
    /// Lens width and height (m).
    public var lensWidth: Float = 0.0545
    public var lensHeight: Float = 0.0425
    public init() {}

    /// Pear silhouette in the XY plane, `height` meters tall, centered on its bounds. Star-shaped around the waist, so
    /// each outline point is the zero of a smooth union of the head and body circles along one ray.
    static func pearOutline(_ n: Int, height: Float) -> [V2] {
        let c1 = V2(0, 0.30), r1: Float = 0.27, c2 = V2(0, -0.12), r2: Float = 0.44, k: Float = 0.2
        func sdf(_ p: V2) -> Float {
            let a = simd_length(p - c1) - r1, b = simd_length(p - c2) - r2
            let h = max(k - abs(a - b), 0) / k
            return min(a, b) - h * h * k * 0.25
        }
        let origin = V2(0, 0.06)
        var pts: [V2] = []
        for i in 0..<n {
            let a = Float(i) / Float(n) * 2 * .pi
            let d = V2(cos(a), sin(a))
            var lo: Float = 0, hi: Float = 1.2
            for _ in 0..<28 {
                let mid = (lo + hi) / 2
                if sdf(origin + d * mid) < 0 { lo = mid } else { hi = mid }
            }
            pts.append(origin + d * lo)
        }
        let minY = pts.map(\.y).min() ?? 0, maxY = pts.map(\.y).max() ?? 1
        let s = height / max(maxY - minY, 1e-4), cy = (minY + maxY) / 2
        return pts.map { V2($0.x * s, ($0.y - cy) * s) }
    }

    /// Leaf of the pear mark: a pointed ellipse tilted 35 degrees, centered at `center`.
    static func leafOutline(_ n: Int, length: Float, width: Float, center: V2) -> [V2] {
        let tilt: Float = 0.62
        return (0..<n).map { i in
            let a = Float(i) / Float(n) * 2 * .pi
            let x = cos(a) * length / 2
            let y = sin(a) * width / 2 * pow(abs(cos(a)), 0.35)
            return V2(x * cos(tilt) - y * sin(tilt), x * sin(tilt) + y * cos(tilt)) + center
        }
    }

    static func smoothPath(_ pts: [V3], per: Int) -> [V3] {
        var out: [V3] = []
        for i in 0..<(pts.count - 1) {
            let p0 = pts[max(0, i - 1)], p1 = pts[i], p2 = pts[i + 1], p3 = pts[min(pts.count - 1, i + 2)]
            for k in 0..<per {
                let t = Float(k) / Float(per), t2 = t * t, t3 = t2 * t
                let c0: V3 = 2 * p1
                let c1: V3 = p2 - p0
                let c2: V3 = 2 * p0 - 5 * p1 + 4 * p2 - p3
                let c3: V3 = 3 * p1 - p0 - 3 * p2 + p3
                out.append(0.5 * (c0 + c1 * t + c2 * t2 + c3 * t3))
            }
        }
        out.append(pts[pts.count - 1])
        return out
    }

    public func build(seed: UInt64) -> LODModel {
        var rng = SeededRNG(seed: seed)
        let cx: Float = 0.0367                       // lens centers at +-cx
        let lcy = lensHeight / 2 + 0.0021            // lens center height above the frame bottom
        let rimW: Float = 0.0042, rimD: Float = 0.0058
        let templeY: Float = lcy + lensHeight * 0.30
        let hingeX = cx + lensWidth / 2 + 0.0049
        let lodN = [72, 44, 28], per = [5, 3, 2]
        let spread = rng.float(-0.012...0.012)       // slight asymmetry in temple angle (rad)
        var levels: [Model] = []
        for l in 0..<3 {
            var m = Model(name: Self.id)
            let hi = l == 0
            let rimProfile = Shape2D.roundedRect(rimD, rimW, radius: 0.0016, segments: hi ? 3 : 1)
            let rimOutline = Shape2D.superellipse(lensWidth + rimW, lensHeight + rimW, exponent: 3.4, segments: lodN[l])
            let lensOutline = Shape2D.superellipse(lensWidth, lensHeight, exponent: 3.4, segments: lodN[l])
            for side: Float in [-1, 1] {
                let center = V3(side * cx, lcy, 0)
                // Rim ring.
                let ring = rimOutline.map { V3($0.x, $0.y, 0) + center }
                m.add(Prim.sweep(rimProfile, along: ring, up: V3(0, 0, 1), closedPath: true, material: frame))
                // Waveguide lens pane, set a little behind the front of the rim.
                m.add(Prim.extrude(lensOutline, depth: 0.0016, bevel: 0.0003, bevelSegments: 1, material: lens),
                      Xform(translation: center + V3(0, 0, -0.0016)))
                // Display grating patch at the upper outer corner of the lens.
                let patch = Shape2D.roundedRect(0.0165, 0.0088, radius: 0.0022, segments: hi ? 3 : 1)
                m.add(Prim.extrude(patch, depth: 0.0004, bevel: 0.00012, bevelSegments: 1, material: display),
                      Xform(translation: center + V3(side * 0.0098, lensHeight * 0.30, -0.0010)))
                // Hinge pod on the outer rim at temple height.
                let podX = side * (hingeX - 0.0004)
                m.add(Prim.roundedBox(V3(0.0098, 0.0128, 0.0158), radius: 0.0026, bevelSegments: hi ? 3 : 1, material: frame),
                      Xform(translation: V3(podX, templeY, -0.0046)))
                // Temple: tapered battery arm that bends down behind the ear.
                let ang = side * spread
                let hinge = V3(side * hingeX, templeY, -0.0125)
                let pts: [V3] = [hinge, hinge + V3(-side * 0.0004 + ang * 0.02, 0.0002, -0.034),
                                 V3(hinge.x - side * 0.0010, templeY, -0.092),
                                 V3(hinge.x - side * 0.0016, templeY - 0.0006, -0.1215),
                                 V3(hinge.x - side * 0.0020, templeY - 0.0070, -0.1385),
                                 V3(hinge.x - side * 0.0022, templeY - 0.0165, -0.1450)]
                let path = Self.smoothPath(pts, per: per[l] * 2)
                let m1 = path.count
                func taper(_ i: Int) -> Float {
                    let t = Float(i) / Float(m1 - 1)
                    return 1.06 - 0.42 * pow(t, 1.5) + 0.07 * sin(t * .pi)
                }
                let tProfile = Shape2D.roundedRect(0.0064, 0.0108, radius: 0.0024, segments: hi ? 3 : 1)
                let cut = m1 * 7 / 12
                let body = Array(path.prefix(cut + 1))
                m.add(Prim.sweep(tProfile, along: body, up: V3(side, 0, 0), scales: body.indices.map { taper($0) }, material: frame))
                let tail = Array(path.suffix(m1 - cut))
                m.add(Prim.sweep(tProfile, along: tail, up: V3(side, 0, 0), scales: tail.indices.map { taper($0 + cut) * 1.03 }, material: silicone))
            }
            // Bridge: a flat bar across the top of the nose, lifted slightly at the center.
            let bridgeY = lcy + lensHeight * 0.16
            let bridge: [V3] = [V3(-cx + lensWidth * 0.46, bridgeY, 0), V3(-0.0052, bridgeY + 0.0014, 0.0006),
                                V3(0, bridgeY + 0.0020, 0.0009), V3(0.0052, bridgeY + 0.0014, 0.0006), V3(cx - lensWidth * 0.46, bridgeY, 0)]
            m.add(Prim.sweep(Shape2D.roundedRect(rimD, 0.0058, radius: 0.0018, segments: hi ? 3 : 1), along: Self.smoothPath(bridge, per: per[l] * 2),
                             up: V3(0, 0, 1), material: frame))
            if l < 2 {
                for side: Float in [-1, 1] {
                    // Nose pad on a short titanium arm from the lower inner rim.
                    let rimIn = V3(side * (cx - lensWidth * 0.46), lcy - lensHeight * 0.18, 0)
                    let pad = V3(side * 0.0098, lcy - lensHeight * 0.30, -0.0088)
                    let arm = Self.smoothPath([rimIn, V3(side * 0.0125, lcy - lensHeight * 0.26, -0.0036), pad], per: per[l] * 2)
                    m.add(Prim.sweep(Shape2D.circle(0.00052, segments: 8), along: arm, up: V3(0, 0, 1), material: frame))
                    let tilt = simd_quatf(angle: side * -0.32, axis: V3(0, 0, 1)) * simd_quatf(angle: side * 0.42, axis: V3(0, 1, 0))
                    m.add(Prim.superellipsoid(V3(0.0028, 0.0112, 0.0060), exponent: 2.6, subdivisions: hi ? 10 : 5, material: silicone),
                          Xform(translation: pad + V3(side * 0.0006, -0.0006, -0.0008), rotation: tilt))
                    // Pear mark on the outer face of the temple, mid-length.
                    if l == 0 {
                        let z: Float = -0.060
                        let tx = side * (hingeX - 0.0009) + side * 0.0036
                        let rot = simd_quatf(angle: side * .pi / 2, axis: V3(0, 1, 0))
                        let body = Self.pearOutline(40, height: 0.0120)
                        m.add(Prim.extrude(body, depth: 0.0007, bevel: 0.0002, bevelSegments: 1, material: mark),
                              Xform(translation: V3(tx, templeY - 0.0004, z), rotation: rot))
                        let leaf = Self.leafOutline(18, length: 0.0058, width: 0.0030, center: V2(0.0022, 0.0078))
                        m.add(Prim.extrude(leaf, depth: 0.0007, bevel: 0.00015, bevelSegments: 1, material: mark),
                              Xform(translation: V3(tx, templeY - 0.0004, z), rotation: rot))
                    }
                }
            }
            // Right pod front: camera window in a titanium ring and a privacy LED above it.
            let frontZ: Float = -0.0046 + 0.0158 / 2
            let rp = V3(hingeX - 0.0004, templeY, frontZ)
            m.add(Prim.extrude(Shape2D.circle(0.0030, segments: hi ? 40 : 16), depth: 0.0006, bevel: 0.00015, bevelSegments: 1, material: frame),
                  Xform(translation: rp + V3(0, -0.0008, 0.0002)))
            m.add(Prim.extrude(Shape2D.circle(0.0021, segments: hi ? 40 : 16), depth: 0.0008, bevel: 0.0002, bevelSegments: 1, material: window),
                  Xform(translation: rp + V3(0, -0.0008, 0.0006)))
            m.add(Prim.extrude(Shape2D.circle(0.0007, segments: hi ? 20 : 8), depth: 0.0006, bevel: 0.0001, bevelSegments: 1, material: "emissive.led-green"),
                  Xform(translation: rp + V3(0, 0.0043, 0.0002)))
            // Left pod front: three-dot depth sensor array.
            let lp = V3(-(hingeX - 0.0004), templeY, frontZ)
            for i in 0..<3 {
                m.add(Prim.extrude(Shape2D.circle(0.0011, segments: hi ? 24 : 10), depth: 0.0007, bevel: 0.00015, bevelSegments: 1, material: window),
                      Xform(translation: lp + V3(0, Float(1 - i) * 0.0036, 0.0003)))
            }
            let b = m.bounds
            m = m.transformed(Xform(translation: V3(-(b.min.x + b.max.x) / 2, -b.min.y, 0)))
            levels.append(m)
        }
        return LODModel(levels: levels, switchDistances: [0.7, 2.0])
    }
}
