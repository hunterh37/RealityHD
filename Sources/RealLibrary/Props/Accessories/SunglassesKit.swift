import Foundation
import simd

/// Parametric sunglasses. One builder drives every style: the lens outline, rim cross-section, bridge,
/// hinge hardware, temple sweep and lens curvature all come from `SunglassesDesign`, so a style in the
/// catalog and a user-configured frame in the app are the same geometry path.
///
/// Worn pose: lenses face +Z, temples run back along -Z, centered on X, y = 0 at the bottom of the lens
/// frame, z = 0 at the front face of the rim. Lens centers sit at +-lensWidth/2 + bridge gap.

public enum SunglassesShape: String, CaseIterable, Sendable {
    case aviator        // teardrop, thin double-bridge wire (men, unisex)
    case wayfarer       // thick acetate trapezoid (men, unisex)
    case clubmaster     // browline: acetate top bar, wire bottom (men, unisex)
    case navigator      // squarish pilot, double bridge (men)
    case round          // thin round wire (unisex, retro)
    case hexagon        // faceted titanium hexagon (unisex)
    case catEye         // upswept outer corner (women)
    case oversized      // large squircle (women)
    case butterfly      // swept wings, oversized (women)
    case oval           // wide soft oval (women)
    case shield         // single wrapped sports pane (men)
    case rimless        // floating lenses, metal mounts (unisex)

    /// Rim construction.
    public enum Rim: Sendable {
        case wire          // thin round wire all round
        case acetate       // thick flat acetate all round
        case browline      // thick top bar, thin wire lower rim
        case half          // wire top, open bottom
        case none          // rimless, mounts only
    }

    public var rim: Rim {
        switch self {
        case .aviator, .round, .hexagon, .navigator: .wire
        case .wayfarer, .oversized: .acetate
        case .clubmaster: .browline
        case .catEye: .acetate
        case .butterfly: .acetate
        case .oval: .wire
        case .shield: .none
        case .rimless: .none
        }
    }

    /// Display name for the customizer's shape carousel.
    public var title: String {
        switch self {
        case .aviator: "Aviator"
        case .wayfarer: "Wayfarer"
        case .clubmaster: "Clubmaster"
        case .navigator: "Navigator"
        case .round: "Round"
        case .hexagon: "Hexagon"
        case .catEye: "Cat-Eye"
        case .oversized: "Oversized"
        case .butterfly: "Butterfly"
        case .oval: "Oval"
        case .shield: "Shield"
        case .rimless: "Rimless"
        }
    }

    /// Lens outline half-size (m) for the style at its default size.
    public var baseSize: (w: Float, h: Float) {
        switch self {
        case .aviator: (0.058, 0.049)
        case .wayfarer: (0.055, 0.042)
        case .clubmaster: (0.054, 0.043)
        case .navigator: (0.057, 0.044)
        case .round: (0.048, 0.048)
        case .hexagon: (0.050, 0.046)
        case .catEye: (0.056, 0.043)
        case .oversized: (0.062, 0.052)
        case .butterfly: (0.064, 0.052)
        case .oval: (0.058, 0.040)
        case .shield: (0.150, 0.044)
        case .rimless: (0.055, 0.040)
        }
    }

    /// Nose bridge gap between the inner lens edges (m).
    public var bridgeGap: Float {
        switch self {
        case .aviator, .navigator: 0.0135
        case .wayfarer, .clubmaster, .rimless: 0.0120
        case .round, .hexagon, .oval: 0.0130
        case .catEye, .oversized, .butterfly: 0.0125
        case .shield: 0
        }
    }

    /// Base curve: how far the lens centre bows forward of its edges (m). Higher = more wrap.
    public var dome: Float {
        switch self {
        case .aviator, .round, .oval, .hexagon: 0.0030
        case .wayfarer, .clubmaster, .navigator: 0.0036
        case .catEye, .oversized, .butterfly, .rimless: 0.0032
        case .shield: 0.0140
        }
    }

    /// Wire rim diameter (m) and acetate rim section (width, depth in m).
    public var wireRadius: Float {
        switch self {
        case .round: 0.00105
        case .aviator, .navigator: 0.00078
        case .hexagon: 0.00115
        case .oval: 0.00092
        case .clubmaster: 0.00080
        default: 0.00090
        }
    }
    public var acetateSection: (w: Float, d: Float) {
        switch self {
        case .wayfarer: (0.0054, 0.0062)
        case .oversized, .butterfly: (0.0050, 0.0058)
        case .catEye: (0.0048, 0.0056)
        default: (0.0048, 0.0058)
        }
    }

    /// Temple thickness at the hinge and taper at the tip.
    public var templeSection: (w: Float, h: Float) {
        switch self {
        case .wayfarer, .clubmaster: (0.0050, 0.0080)
        case .oversized, .butterfly, .catEye: (0.0042, 0.0070)
        case .aviator, .round, .navigator, .oval, .hexagon, .rimless: (0.0022, 0.0036)
        case .shield: (0.0044, 0.0068)
        }
    }

    /// Lens centre height above the frame bottom.
    public var lensCenterLift: Float { 0.0020 }

    /// Outline of one lens in its local XY plane, centered on the lens centre. `side` is -1 left, +1 right.
    public func outline(_ n: Int, side: Float, w: Float, h: Float, grow: Float = 0) -> [V2] {
        let a = w / 2 + grow, b = h / 2 + grow
        var pts: [V2] = []
        pts.reserveCapacity(n)
        for k in 0..<n {
            let t = Float(k) / Float(n) * 2 * .pi
            let c = cos(t), s = sin(t)
            var p = V2(0, 0)
            switch self {
            case .aviator:
                // Teardrop: full round top, lower half swept in and slightly narrower.
                let lo = max(0, -s)
                let x = a * c * (1 - 0.17 * pow(lo, 1.5)) - side * 0.0038 * pow(lo, 1.2)
                let y = b * (s > 0 ? pow(s, 0.88) : -pow(-s, 1.08))
                p = V2(x, y)
            case .navigator:
                let e = superellipsePoint(c, s, n: 2.35)
                let lo = max(0, -s)
                p = V2(a * e.x * (1 - 0.09 * pow(lo, 1.4)), b * e.y)
            case .wayfarer:
                let e = superellipsePoint(c, s, n: 2.95)
                p = V2(a * e.x * (1 + 0.075 * e.y), b * e.y)
            case .clubmaster:
                let e = superellipsePoint(c, s, n: 3.5)
                p = V2(a * e.x * (1 + 0.05 * e.y), b * e.y)
            case .round:
                p = V2(a * c, b * s * 0.99)
            case .oval:
                p = V2(a * c, b * s)
            case .hexagon:
                // Flat top and bottom, angled sides: hexagon with softened corners.
                let e = superellipsePoint(c, s, n: 1.55)
                p = V2(a * e.x, b * e.y)
            case .catEye:
                let e = superellipsePoint(c, s, n: 2.7)
                let wing = max(0, side * e.x) * max(0, e.y)
                p = V2(a * e.x * (1 + 0.10 * wing), b * e.y + a * 0.34 * pow(wing, 1.25))
            case .oversized:
                let e = superellipsePoint(c, s, n: 3.1)
                p = V2(a * e.x, b * e.y)
            case .butterfly:
                let e = superellipsePoint(c, s, n: 2.8)
                let wing = pow(max(0, side * e.x), 1.25) * max(0, e.y)
                p = V2(a * e.x * (1 + 0.14 * wing), b * e.y + a * 0.52 * pow(wing, 1.5))
            case .rimless:
                let e = superellipsePoint(c, s, n: 3.4)
                p = V2(a * e.x, b * e.y)
            case .shield:
                let e = superellipsePoint(c, s, n: 2.6)
                p = V2(a * e.x, b * e.y)
            }
            pts.append(p)
        }
        return pts
    }

    private func superellipsePoint(_ c: Float, _ s: Float, n: Float) -> V2 {
        func f(_ v: Float) -> Float { (v < 0 ? -1 : 1) * pow(abs(v), 2 / n) }
        return V2(f(c), f(s))
    }
}

/// Lens tint families. A gradient family is a ladder of ready-made strip materials; a flat family is a
/// single pane material. The tint name is what a style or the customizer picks.
public enum SunglassesTint: String, CaseIterable, Sendable {
    case g15          // charcoal green, the classic neutral
    case brown        // warm amber
    case blue         // cool blue-grey
    case rose         // blush
    case mirrorGold
    case mirrorSilver
    case clear

    /// Single-pane material.
    public var flat: MaterialKey {
        switch self {
        case .g15: "glass.sunglasses-charcoal"
        case .brown: "glass.sunglasses-brown"
        case .blue: "glass.sunglasses-blue"
        case .rose: "glass.sunglasses-rose"
        case .mirrorGold: "glass.sunglasses-mirror-gold"
        case .mirrorSilver: "glass.sunglasses-mirror-silver"
        case .clear: "glass.sunglasses-clear"
        }
    }

    /// Gradient ladder family, or nil for a flat tint.
    public var ladder: String? {
        switch self {
        case .g15: "glass.sg-g15"
        case .brown: "glass.sg-brown"
        case .blue: "glass.sg-blue"
        case .rose: "glass.sg-rose"
        default: nil
        }
    }

    public var title: String {
        switch self {
        case .g15: "G-15 Green"
        case .brown: "Amber"
        case .blue: "Blue Grey"
        case .rose: "Rose"
        case .mirrorGold: "Gold Mirror"
        case .mirrorSilver: "Silver Mirror"
        case .clear: "Clear"
        }
    }
}

/// Maps a tint to the strip material for one step of the fade.
enum SunglassesGradient {
    static var steps: Int { MaterialLibrary.gradientSteps }

    /// `step` 0 is the bottom of the lens (clearest), `steps - 1` the brow (densest).
    static func key(_ tint: SunglassesTint, step: Int) -> MaterialKey {
        guard let family = tint.ladder else { return tint.flat }
        return "\(family)-\(min(max(step, 0), steps - 1))"
    }
}

/// One frame configuration. Catalog styles are presets of this; the app writes user picks into it and
/// rebuilds the entity, so custom and library frames share every line of geometry.
public struct SunglassesDesign: Sendable, Hashable {
    public var shape: SunglassesShape = .aviator
    public var frame: MaterialKey = "metal.gold"
    /// Lens tint. Gradient tints build a strip ladder; flat tints build one pane.
    public var tint: SunglassesTint = .g15
    public var sleeve: MaterialKey = "plastic.acetate-black"
    public var pad: MaterialKey = "rubber.silicone-clear"
    public var hardware: MaterialKey = "metal.stainless"
    /// Lens size scale on the style's base size (0.9...1.15: a real size run).
    public var lensScale: Float = 1
    /// Extra base curve on top of the style's dome (m).
    public var wrap: Float = 0
    /// Extruded text on the temple outer face (app-side engraving preview is separate).
    public var engraving: String? = nil

    public init() {}
    public init(shape: SunglassesShape, frame: MaterialKey, tint: SunglassesTint,
                sleeve: MaterialKey = "plastic.acetate-black", pad: MaterialKey = "rubber.silicone-clear",
                hardware: MaterialKey = "metal.stainless") {
        self.shape = shape; self.frame = frame; self.tint = tint
        self.sleeve = sleeve; self.pad = pad; self.hardware = hardware
    }

    /// Design with a gradient fade; false gives a flat tint.
    public var gradient: Bool { tint.ladder != nil }
}

/// Geometry for one `SunglassesDesign`.
public enum SunglassesKit {
    /// Catmull-Rom resample of a control path, for smooth temple and bridge sweeps.
    static func smoothPath(_ pts: [V3], per: Int) -> [V3] {
        guard pts.count > 1 else { return pts }
        var out: [V3] = []
        out.reserveCapacity(pts.count * per)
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

    /// A lens pane: a closed outline extruded to `depth`, then bowed forward by `dome` so the pane wraps
    /// around the face and catches a moving highlight. Both faces are curved, edges stay thin.
    static func pane(_ outline: [V2], depth: Float, dome: Float, material: MaterialKey, a: Float, b: Float) -> Surface {
        var s = Prim.extrude(outline, depth: depth, bevel: min(depth * 0.42, 0.00035), bevelSegments: 2, caps: true, material: material)
        s.deform { p in
            let u = min(1, abs(p.x) / max(a, 1e-4))
            let v = min(1, abs(p.y) / max(b, 1e-4))
            // Elliptic base curve: full dome at the centre, flat at the silhouette.
            let k = 1 - u * u * 0.62 - v * v * 0.38
            var q = p
            q.z += dome * max(0, k)
            return q
        }
        return s
    }

    /// Clip a closed outline to y >= cut (for half rims and gradient bands).
    static func clipAbove(_ p: [V2], _ cut: Float) -> [V2] {
        var out: [V2] = []
        for i in p.indices {
            let a = p[i], b = p[(i + 1) % p.count]
            let ia = a.y >= cut, ib = b.y >= cut
            if ia { out.append(a) }
            if ia != ib {
                let t = (cut - a.y) / (b.y - a.y)
                out.append(V2(a.x + (b.x - a.x) * t, cut))
            }
        }
        return out
    }

    static func clipBelow(_ p: [V2], _ cut: Float) -> [V2] { clipAbove(p.map { V2($0.x, -$0.y) }, -cut).map { V2($0.x, -$0.y) } }

    /// The part of a closed outline between two horizontal cuts (lo < hi).
    static func stripBetween(_ p: [V2], _ lo: Float, _ hi: Float) -> [V2] {
        let upper = clipBelow(p, hi)
        guard upper.count > 2 else { return [] }
        return clipAbove(upper, lo)
    }

    public static func build(_ design: SunglassesDesign, seed: UInt64, lod: Int = 0) -> Model {
        var rng = SeededRNG(seed: seed)
        let shape = design.shape
        let base = shape.baseSize
        let w = base.w * design.lensScale, h = base.h * design.lensScale
        let lodN = [64, 44, 28][min(lod, 2)]
        let sides = [10, 8, 6][min(lod, 2)]
        let per = [4, 3, 2][min(lod, 2)]
        let hi = lod == 0

        let frameMat = design.frame
        let lensMat = design.tint.flat
        let dome = shape.dome + design.wrap
        let acetate = shape.rim == .acetate || shape.rim == .browline
        let rimSec = shape.acetateSection
        let templeSec = shape.templeSection

        let lensY = h / 2 + shape.lensCenterLift
        var m = Model(name: "sunglasses-\(shape.rawValue)")

        // MARK: shield
        if shape == .shield {
            return buildShield(design, seed: seed, m: &m)
        }

        let cx = w / 2 + shape.bridgeGap / 2
        let hingeY = h * 0.30 + shape.lensCenterLift
        let spread = rng.float(-0.012...0.012)

        for side: Float in [-1, 1] {
            let center = V3(side * cx, lensY, 0)
            let out = shape.outline(lodN, side: side, w: w, h: h)
            let rimGrow = acetate ? 0 : shape.wireRadius * 0.9
            let rimOut = shape.outline(lodN, side: side, w: w, h: h, grow: rimGrow)

            // Lens: one clean domed front surface per gradient slice, plus a matching back surface so the
            // pane has thickness at the rim without extrusion caps.
            let wall = h * (design.gradient ? 1.0 / Float(SunglassesGradient.steps) : 1.0)
            if design.gradient {
                let steps = SunglassesGradient.steps
                let cols = lod == 0 ? 18 : 12
                for i in 0..<steps {
                    let yLo = -h * 0.5 + h * Float(i) / Float(steps)
                    let yHi = yLo + wall
                    let patch = lensPatch(out, yLo: yLo, yHi: yHi, rows: 1, cols: cols, dome: dome, a: w / 2, b: h / 2,
                                          material: SunglassesGradient.key(design.tint, step: i))
                    m.add(patch, Xform(translation: center + V3(0, 0, 0.0004)))
                }
            } else {
                let patch = lensPatch(out, yLo: -h * 0.5, yHi: h * 0.5, rows: lod == 0 ? 16 : 10, cols: lod == 0 ? 22 : 14,
                                      dome: dome, a: w / 2, b: h / 2, material: lensMat)
                m.add(patch, Xform(translation: center + V3(0, 0, 0.0004)))
            }

            // Rim.
            switch shape.rim {
            case .wire:
                let prof = Shape2D.circle(shape.wireRadius, segments: sides)
                let ring = rimOut.map { V3($0.x, $0.y, cheapDome($0, w: w, h: h, dome: dome) - 0.0002) } .map { $0 + center }
                m.add(Prim.sweep(prof, along: ring, up: V3(0, 0, 1), closedPath: true, material: frameMat))
                // Rim front lip: a second thinner run so the wire reads as round metal from the front.
                if hi {
                    let lip = Shape2D.circle(shape.wireRadius * 0.55, segments: max(6, sides / 2))
                    let ring2 = ring.map { $0 + V3(0, 0, shape.wireRadius * 0.62) }
                    m.add(Prim.sweep(lip, along: ring2, up: V3(0, 0, 1), closedPath: true, material: frameMat))
                }
            case .acetate:
                let prof = Shape2D.roundedRect(rimSec.w, rimSec.d, radius: min(rimSec.w, rimSec.d) * 0.34, segments: hi ? 4 : 2)
                let ring = rimOut.map { V3($0.x, $0.y, cheapDome($0, w: w, h: h, dome: dome)) } .map { $0 + center }
                m.add(Prim.sweep(prof, along: ring, up: V3(0, 0, 1), closedPath: true, material: frameMat))
                // A slightly proud inner bevel catches the light on the inside edge.
                if hi {
                    let inner = Shape2D.offset(out, -0.0012 * (side > 0 ? 1 : 1))
                    let ring2 = inner.map { V3($0.x, $0.y, cheapDome($0, w: w, h: h, dome: dome) - rimSec.d * 0.30) }.map { $0 + center }
                    m.add(Prim.sweep(Shape2D.circle(0.0005, segments: 6), along: ring2, up: V3(0, 0, 1), closedPath: true, material: frameMat))
                }
            case .browline:
                let top = clipAbove(rimOut, h * 0.02)
                let prof = Shape2D.roundedRect(rimSec.w, rimSec.d * 1.15, radius: min(rimSec.w, rimSec.d) * 0.34, segments: hi ? 4 : 2)
                if top.count > 3 {
                    let ring = top.map { V3($0.x, $0.y, cheapDome($0, w: w, h: h, dome: dome)) }.map { $0 + center }
                    m.add(Prim.sweep(prof, along: ring, up: V3(0, 0, 1), closedPath: false, material: frameMat))
                }
                let bottom = clipBelow(rimOut, h * 0.02)
                if bottom.count > 3 {
                    let ring = bottom.map { V3($0.x, $0.y, cheapDome($0, w: w, h: h, dome: dome) - 0.0004) }.map { $0 + center }
                    m.add(Prim.sweep(Shape2D.circle(shape.wireRadius, segments: sides), along: ring, up: V3(0, 0, 1), closedPath: false, material: frameMat))
                }
            case .half, .none:
                let top = clipAbove(rimOut, h * 0.06)
                if top.count > 3 {
                    let ring = top.map { V3($0.x, $0.y, cheapDome($0, w: w, h: h, dome: dome)) }.map { $0 + center }
                    m.add(Prim.sweep(Shape2D.circle(shape.wireRadius, segments: sides), along: ring, up: V3(0, 0, 1), closedPath: false, material: frameMat))
                }
            }

            // Rimless: small metal mounts at the bridge and hinge instead of a rim.
            if shape.rim == .none {
                for (mx, my) in [(side * (w * 0.30), h * 0.30), (side * (w * 0.40), -h * 0.30)] {
                    m.add(Prim.roundedBox(V3(0.0030, 0.0042, 0.0022), radius: 0.0007, bevelSegments: hi ? 3 : 1, material: design.hardware),
                          Xform(translation: center + V3(mx, my, -0.0004)))
                }
            }

            // Hinge block + rivet at the outer edge.
            let hx = side * (cx + w / 2 + (acetate ? rimSec.w * 0.5 : 0.0011))
            m.add(Prim.roundedBox(acetate ? V3(0.0042, 0.0050, 0.0052) : V3(0.0030, 0.0040, 0.0042),
                                  radius: 0.0009, bevelSegments: hi ? 3 : 1, material: acetate ? frameMat : design.hardware),
                  Xform(translation: V3(hx + side * 0.0006, hingeY, -0.0024)))
            if hi {
                m.add(Prim.superellipsoid(V3(0.0011, 0.0011, 0.0007), exponent: 2.2, subdivisions: 8, material: design.hardware),
                      Xform(translation: V3(hx + side * 0.0006, hingeY, 0.0012)))
            }

            // Nose pad on a short angled arm from the lower inner rim. The pad tucks against the side of
            // the nose: just inboard of the inner rim edge, behind the lens plane.
            if hi {
                let innerEdge = cx - w * 0.5
                let rimIn = center + V3(-side * w * 0.44, -h * 0.14, dome * 0.24)
                let padPos = V3(side * (innerEdge + 0.0026), lensY - h * 0.30, -0.0068)
                let elbow = V3(side * (innerEdge + 0.0014), lensY - h * 0.16, -0.0022)
                let arm = smoothPath([rimIn, elbow, padPos + V3(0, 0.0036, -0.0012)], per: per * 2)
                m.add(Prim.tube(arm, radii: arm.map { _ in 0.00040 }, sides: max(6, sides / 2), seamTile: 0.25, material: frameMat))
                let tilt = simd_quatf(angle: side * -0.16, axis: V3(0, 0, 1)) * simd_quatf(angle: side * 0.34, axis: V3(0, 1, 0))
                m.add(nosePad(side, material: design.pad, lod: lod),
                      Xform(translation: padPos + V3(-side * 0.0012, -0.0024, -0.0010), rotation: tilt))
            }

            // Temple: hinge out, straight back past the ear, then down behind it.
            let ang = side * spread
            let hinge = V3(hx + side * 0.0014, hingeY, -0.0070)
            let earZ: Float = -0.0935
            let bendZ: Float = earZ + 0.012
            let tipZ: Float = -0.1455
            let pts: [V3] = [
                hinge,
                hinge + V3(-side * 0.0004 + ang * 0.02, 0, -0.028),
                V3(hinge.x - side * 0.0022, hingeY - 0.0004, bendZ),
                V3(hinge.x - side * 0.0028, hingeY - 0.0026, bendZ - 0.0125),
                V3(hinge.x - side * 0.0034, hingeY - 0.0126, earZ - 0.0075),
                V3(hinge.x - side * 0.0038, hingeY - 0.0192, tipZ),
            ]
            let path = smoothPath(pts, per: per * 2)
            let total = path.count
            func taper(_ i: Int) -> Float {
                let t = Float(i) / Float(max(1, total - 1))
                // Slight bulge at the hinge, taper to the tip, dip where it passes the ear.
                return 1.0 + 0.10 * sin(min(t, 0.22) / 0.22 * .pi / 2) - 0.34 * pow(max(0, t - 0.6) / 0.4, 1.5)
            }
            let tProf = Shape2D.roundedRect(templeSec.w, templeSec.h, radius: min(templeSec.w, templeSec.h) * 0.36, segments: hi ? 4 : 2)
            let split = total * 3 / 5
            let body = Array(path.prefix(split + 1))
            m.add(Prim.sweep(tProf, along: body, up: V3(side, 0, 0), scales: body.indices.map { taper($0) }, material: frameMat))
            let tail = Array(path.suffix(total - split))
            if tail.count >= 2 {
                m.add(Prim.sweep(tProf, along: tail, up: V3(side, 0, 0), scales: tail.indices.map { taper($0 + split) * 1.02 }, material: design.sleeve))
            }
            // Acetate temple tip cap.
            if hi, let end = path.last, let prev = path.dropLast().last {
                let dir = simd_normalize(end - prev)
                let q = simd_quatf(angle: 0, axis: V3(0, 1, 0))
                _ = q
                m.add(Prim.superellipsoid(V3(templeSec.w * 0.86, templeSec.h * 0.86, 0.0032), exponent: 2.6, subdivisions: 8, material: design.sleeve),
                      Xform(translation: end + dir * 0.0011))
            }
            // Temple hinge barrel.
            if hi {
                m.add(Prim.superellipsoid(V3(0.0016, 0.0042, 0.0016), exponent: 2, subdivisions: 8, material: design.hardware),
                      Xform(translation: V3(hx + side * 0.0008, hingeY, -0.0042)))
            }

            // Engraving: block letters cut proud of the temple outer face, just behind the hinge. Real
            // frames carry the maker's mark here; the pigment fill sits in the cut so it reads at 10 cm.
            if hi, let text = design.engraving, !text.isEmpty {
                engrave(&m, text, side: side, hingeX: hx, y: hingeY - 0.0002, z: -0.030,
                        thickness: templeSec.w, height: min(0.0018, templeSec.h * 0.34))
            }
        }

        // MARK: bridge
        let bridgeY = lensY + h * 0.20
        switch shape {
        case .aviator, .navigator:
            // Double bridge. Brow bar and nose bar each run only across the gap between the inner rim
            // edges, so they meet the rims instead of crossing the lenses.
            let gapHalf = shape.bridgeGap / 2
            let topY = lensY + h * 0.34
            let brow: [V3] = [V3(-gapHalf - 0.0016, topY, dome * 0.50), V3(-gapHalf * 0.55, topY + 0.0007, dome * 0.76),
                              V3(0, topY + 0.0014, dome * 0.90), V3(gapHalf * 0.55, topY + 0.0007, dome * 0.76),
                              V3(gapHalf + 0.0016, topY, dome * 0.50)]
            m.add(Prim.sweep(Shape2D.circle(shape.wireRadius * 1.05, segments: sides), along: smoothPath(brow, per: per * 2), up: V3(0, 0, 1), material: frameMat))
            let lowY = lensY + h * 0.04
            let low: [V3] = [V3(-gapHalf - 0.0014, lowY, dome * 0.42), V3(-gapHalf * 0.5, lowY + 0.0018, dome * 0.74),
                             V3(0, lowY + 0.0030, dome * 0.92), V3(gapHalf * 0.5, lowY + 0.0018, dome * 0.74),
                             V3(gapHalf + 0.0014, lowY, dome * 0.42)]
            m.add(Prim.sweep(Shape2D.circle(shape.wireRadius, segments: max(6, sides)), along: smoothPath(low, per: per * 2), up: V3(0, 0, 1), material: frameMat))
        case .shield, .rimless:
            let x = shape.bridgeGap / 2 + (acetate ? rimSec.w * 0.3 : 0.0012)
            let bar: [V3] = [V3(-x, bridgeY, dome * 0.3), V3(-x * 0.5, bridgeY + 0.0010, dome * 0.8),
                             V3(0, bridgeY + 0.0018, dome), V3(x * 0.5, bridgeY + 0.0010, dome * 0.8), V3(x, bridgeY, dome * 0.3)]
            m.add(Prim.sweep(Shape2D.roundedRect(0.0048, 0.0022, radius: 0.0008, segments: hi ? 4 : 2),
                             along: smoothPath(bar, per: per * 2), up: V3(0, 0, 1), material: acetate ? frameMat : design.hardware))
        default:
            // Keyhole bridge: a flat bar spanning only the gap between the inner rim edges, with a raised
            // centre that arches over the nose.
            let x = shape.bridgeGap / 2 + (acetate ? rimSec.w * 0.28 : 0.0008)
            let y0 = lensY + h * 0.24
            let bar: [V3] = [V3(-x, y0, dome * 0.26), V3(-x * 0.55, y0 + 0.0012, dome * 0.62),
                             V3(0, y0 + 0.0022, dome * 0.80), V3(x * 0.55, y0 + 0.0012, dome * 0.62), V3(x, y0, dome * 0.26)]
            let prof = acetate ? Shape2D.roundedRect(rimSec.w * 0.9, rimSec.d * 0.82, radius: rimSec.w * 0.3, segments: hi ? 4 : 2)
                               : Shape2D.circle(max(shape.wireRadius, 0.00095), segments: sides)
            m.add(Prim.sweep(prof, along: smoothPath(bar, per: per * 2), up: V3(0, 0, 1), material: frameMat))
        }

        // Center on X and rest the lowest point at y = 0.
        let b = m.bounds
        m = m.transformed(Xform(translation: V3(-(b.min.x + b.max.x) / 2, -b.min.y, 0)))
        return m
    }

    /// Block-letter engraving on the outer temple face, fitted to the flat run before the bend.
    static func engrave(_ m: inout Model, _ text: String, side: Float, hingeX: Float, y: Float, z: Float,
                        thickness: Float, height: Float) {
        let s = text.uppercased()
        let w = strokeTextWidth(s, height: height)
        guard w > 0 else { return }
        let k = min(1, 0.020 / w)                       // keep the word inside the 20 mm temple run
        let surf = strokeText(s, height: height * k, stroke: height * k * 0.16, depth: 0.00035,
                              material: "ink.engraving")
        let rot = simd_quatf(angle: side * .pi / 2, axis: V3(0, 1, 0))
        m.add(surf, Xform(translation: V3(hingeX + side * (thickness * 0.5 + 0.00018), y, z), rotation: rot))
    }

    /// Nose pad: a soft teardrop that presses in against the nose side. Local +Z faces the wearer.
    /// `side` is -1 left, +1 right. Built at the origin, caller places it.
    static func nosePad(_ side: Float, material: MaterialKey, lod: Int) -> Surface {
        var s = Prim.superellipsoid(V3(0.0028, 0.0112, 0.0062), exponent: 2.4, subdivisions: lod == 0 ? 14 : 6, material: material)
        // Taper the top (it hangs from the arm) and cup the inner face to the nose bridge.
        s.deform { p in
            let t = min(max((p.y + 0.0056) / 0.0112, 0), 1)          // 0 bottom, 1 top
            let taper = 0.72 + 0.28 * (1 - abs(t - 0.42) * 1.6)
            var q = p
            q.x *= taper
            q.z *= taper
            q.x += -side * (q.z * q.z) * 14
            return q
        }
        return s
    }

    /// The x extents of a closed outline at height `y`: min and max x of the edges that cross it.
    static func xSpan(_ pts: [V2], at y: Float) -> (Float, Float)? {
        var lo = Float.greatestFiniteMagnitude, hi = -Float.greatestFiniteMagnitude
        for i in pts.indices {
            let a = pts[i], b = pts[(i + 1) % pts.count]
            guard (a.y - y) * (b.y - y) <= 0, abs(b.y - a.y) > 1e-7 else { continue }
            let t = (y - a.y) / (b.y - a.y)
            let x = a.x + (b.x - a.x) * t
            lo = min(lo, x); hi = max(hi, x)
        }
        return hi > lo ? (lo, hi) : nil
    }

    /// Front surface of a lens, or of one horizontal slice of it, as a clean quad grid with no extrusion
    /// caps or bevels. `rows` slices span `yLo...yHi`; each vertex sits on the dome, so normals are smooth
    /// and adjacent slices tile without a seam or a z-fight.
    static func lensPatch(_ outline: [V2], yLo: Float, yHi: Float, rows: Int, cols: Int,
                          dome: Float, a: Float, b: Float, material: MaterialKey) -> Surface {
        var s = Surface(material: material)
        let r = max(1, rows), c = max(2, cols)
        // Build rows first, skipping heights the outline does not cover, then index into the built rows.
        var rowsY: [Float] = []
        var spans: [(Float, Float)] = []
        for j in 0...r {
            let y = yLo + (yHi - yLo) * Float(j) / Float(r)
            if let (x0, x1) = xSpan(outline, at: y) { rowsY.append(y); spans.append((x0, x1)) }
        }
        guard rowsY.count >= 2 else { return s }
        s.reserve(vertices: rowsY.count * (c + 1), indices: (rowsY.count - 1) * c * 6)
        for (j, y) in rowsY.enumerated() {
            let (x0, x1) = spans[j]
            for i in 0...c {
                let x = x0 + (x1 - x0) * Float(i) / Float(c)
                let z = cheapDome(V2(x, y), w: a * 2, h: b * 2, dome: dome)
                // Analytic normal of the elliptic dome, facing +Z.
                let u = min(1, abs(x) / max(a, 1e-4)), v = min(1, abs(y) / max(b, 1e-4))
                let nx = domedSlope(u, a) * (x < 0 ? -1 : 1) * dome
                let ny = domedSlope(v, b) * (y < 0 ? -1 : 1) * dome
                let n = simd_normalize(V3(-nx, -ny, 1))
                s.add(V3(x, y, z), n, V2(x, y))
            }
        }
        let row = UInt32(c + 1)
        for j in 0..<UInt32(rowsY.count - 1) { for i in 0..<UInt32(c) {
            let k = j * row + i
            s.quad(k, k + 1, k + row + 1, k + row)
        } }
        s.computeTangents()
        return s
    }

    /// d/dx of the dome profile, scaled so the analytic normal matches the deformed pane.
    private static func domedSlope(_ u: Float, _ a: Float) -> Float {
        // d/du of (1 - 0.62 u^2) = -1.24 u; chain through u = x / a.
        -1.24 * u / max(a, 1e-4)
    }

    /// Dome height at a point of the lens outline (flat silhouette, centre forward).
    static func cheapDome(_ p: V2, w: Float, h: Float, dome: Float) -> Float {
        let u = min(1, abs(p.x) / max(w / 2, 1e-4))
        let v = min(1, abs(p.y) / max(h / 2, 1e-4))
        return dome * max(0, 1 - u * u * 0.62 - v * v * 0.38)
    }

    /// Single wrapped sports pane with a brow bar and side vents.
    static func buildShield(_ design: SunglassesDesign, seed: UInt64, m: inout Model) -> Model {
        let shape = design.shape
        let base = shape.baseSize
        let w = base.w * design.lensScale, h = base.h * design.lensScale
        let dome: Float = 0.0135 + design.wrap
        let n = 96
        let out = shape.outline(n, side: 1, w: w, h: h)
        let lensY = h / 2 + 0.002
        m.add(lensPatch(out, yLo: -h * 0.5, yHi: h * 0.5, rows: 14, cols: 26, dome: dome, a: w / 2, b: h / 2, material: design.tint.flat),
              Xform(translation: V3(0, lensY, 0)))
        // Gradient fade over the pane, or a mirror flash band across the top.
        if design.gradient {
            let steps = SunglassesGradient.steps
            for i in 0..<steps {
                let a = -h * 0.50 + h * Float(i) / Float(steps)
                let b = -h * 0.50 + h * Float(i + 1) / Float(steps)
                let slice = stripBetween(out, a, b)
                guard slice.count > 3 else { continue }
                m.add(pane(slice, depth: 0.00035, dome: dome, material: SunglassesGradient.key(design.tint, step: i), a: w / 2, b: h / 2),
                      Xform(translation: V3(0, lensY, 0.0004)))
            }
        } else if design.tint == .mirrorGold || design.tint == .mirrorSilver {
            let bandOut = clipAbove(out, h * 0.02)
            if bandOut.count > 3 {
                m.add(pane(bandOut, depth: 0.0006, dome: dome, material: design.tint.flat, a: w / 2, b: h / 2),
                      Xform(translation: V3(0, lensY, 0.0006)))
            }
        }
        // Brow bar over the top edge.
        let top = clipAbove(out, h * 0.36)
        if top.count > 3 {
            let ring = top.map { V3($0.x, $0.y + lensY, cheapDome($0, w: w, h: h, dome: dome)) }
            m.add(Prim.sweep(Shape2D.roundedRect(0.0052, 0.0042, radius: 0.0016, segments: 4), along: ring, up: V3(0, 0, 1), closedPath: false, material: design.frame))
        }
        // Nose cutout and pads.
        for side: Float in [-1, 1] {
            let padPos = V3(side * 0.0110, lensY - h * 0.34, -0.0090)
            m.add(Prim.superellipsoid(V3(0.0026, 0.0100, 0.0052), exponent: 2.5, subdivisions: 10, material: design.pad),
                  Xform(translation: padPos, rotation: simd_quatf(angle: side * 0.38, axis: V3(0, 1, 0))))
            // Hinge and temple.
            let hx = side * (w / 2 - 0.004)
            let hingeY = lensY + h * 0.24
            m.add(Prim.roundedBox(V3(0.0040, 0.0046, 0.0048), radius: 0.0009, bevelSegments: 3, material: design.frame),
                  Xform(translation: V3(hx, hingeY, -0.0075)))
            let hinge = V3(hx, hingeY, -0.010)
            let pts: [V3] = [hinge, hinge + V3(0, 0, -0.030), V3(hinge.x, hingeY - 0.0012, -0.0805),
                             V3(hinge.x, hingeY - 0.0040, -0.0935), V3(hinge.x, hingeY - 0.0130, -0.1010),
                             V3(hinge.x, hingeY - 0.0196, -0.1180)]
            let path = smoothPath(pts, per: 8)
            let prof = Shape2D.roundedRect(0.0042, 0.0066, radius: 0.0016, segments: 4)
            let split = path.count * 3 / 5
            m.add(Prim.sweep(prof, along: Array(path.prefix(split + 1)), up: V3(side, 0, 0), material: design.frame))
            m.add(Prim.sweep(prof, along: Array(path.suffix(path.count - split)), up: V3(side, 0, 0), material: design.sleeve))
            if let text = design.engraving, !text.isEmpty {
                engrave(&m, text, side: side, hingeX: hx, y: hingeY - 0.0002, z: -0.030,
                        thickness: 0.0042, height: 0.0015)
            }
        }
        let b = m.bounds
        m = m.transformed(Xform(translation: V3(-(b.min.x + b.max.x) / 2, -b.min.y, 0)))
        return m
    }
}
