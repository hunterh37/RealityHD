import simd
import Foundation

/// 109 m orbital station: square box truss along X (longerons, battens, diagonals) carrying four rotary joints and eight 35 x 12 m solar
/// wings (dark cell grid on the sun side, gold foil on the back), four white radiator panels, six pressurized 48-sided modules along Z
/// with gold end caps, a cupola, and two crew capsules. Origin at the centre of the central module, truss along X, nadir -Y, flight +Z.
/// Joints: `track` (-1...1) turns all eight wings (`wing0`...`wing7`) up to 180 degrees each way about the truss axis (y = 4);
/// `dock` (0...1) slides `capsule1` 12 m forward along +Z off the forward port. Call `setJoints(["track": 0.5, "dock": 1])`.
public struct SpaceStation: RealArticulated {
    public static let id = "space-station"
    public static let summary = "Space station, 109 m: box truss, 8 gold-foil cell solar wings, 4 radiators, 6 modules, 2 capsules, cupola; track and dock joints."
    public static let tags = ["prop", "vehicle", "aerospace", "outdoor", "articulated", "centered-origin"]
    public static let budget = 14_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 35, elevation: 18, distance: 1.0, studio: true)

    /// Module and capsule hull paint.
    public var hull: MaterialKey = "metal.painted:E4E6E8"
    /// Truss aluminum.
    public var truss: MaterialKey = "metal.satin-aluminum"
    /// Dark structure (rails, booms, masts).
    public var dark: MaterialKey = "metal.anodized-black"
    /// Solar cells.
    public var cells: MaterialKey = "solar.cell"
    /// Wing back foil.
    public var foil: MaterialKey = "insulation.foil-gold"
    /// Radiator panels.
    public var radiator: MaterialKey = "thermal.radiator-white"
    /// End caps and capsule service module blankets.
    public var blanket: MaterialKey = "mli.blanket"
    /// Cupola glass.
    public var glass: MaterialKey = "glass.cabin"
    public init() {}

    private let ty: Float = 4.0            // truss axis height
    private let half: Float = 54.5

    private func face(_ s: inout Surface, _ c: V3, _ right: V3, _ up: V3, _ w: Float, _ h: Float) {
        let n = simd_normalize(simd_cross(right, up)), r = right * (w / 2), u = up * (h / 2)
        let a = s.add(c - r - u, n, V2(0, 0)), b = s.add(c + r - u, n, V2(w, 0))
        let d = s.add(c + r + u, n, V2(w, h)), e = s.add(c - r + u, n, V2(0, h))
        s.quad(a, b, d, e)
    }

    private func box(_ c: V3, _ sz: V3, _ mat: MaterialKey) -> Surface {
        var s = Surface(material: mat)
        let hx = sz.x / 2, hy = sz.y / 2, hz = sz.z / 2
        face(&s, c + V3(hx, 0, 0), V3(0, 1, 0), V3(0, 0, 1), sz.y, sz.z)
        face(&s, c - V3(hx, 0, 0), V3(0, 0, 1), V3(0, 1, 0), sz.z, sz.y)
        face(&s, c + V3(0, hy, 0), V3(0, 0, 1), V3(1, 0, 0), sz.z, sz.x)
        face(&s, c - V3(0, hy, 0), V3(1, 0, 0), V3(0, 0, 1), sz.x, sz.z)
        face(&s, c + V3(0, 0, hz), V3(1, 0, 0), V3(0, 1, 0), sz.x, sz.y)
        face(&s, c - V3(0, 0, hz), V3(0, 1, 0), V3(1, 0, 0), sz.y, sz.x)
        s.computeTangents()
        return s
    }

    private func capsuleParts(_ l: Int) -> [Surface] {
        let n = [32, 20][l]
        let orbital: [V2] = [V2(0.46, 0), V2(0.5, 0.28), V2(0.7, 0.55), V2(0.98, 0.95), V2(1.1, 1.5), V2(1.0, 2.1), V2(0.8, 2.5)]
        let descent: [V2] = [V2(0.8, 2.5), V2(0.95, 2.75), V2(1.15, 3.3), V2(1.1, 3.9), V2(0.92, 4.4)]
        let service: [V2] = [V2(1.1, 4.4), V2(1.1, 6.5), V2(0.6, 7.0), V2(0.55, 7.2)]
        return [Prim.lathe(orbital, segments: n, seamTile: 0.6, material: hull),
                Prim.lathe(descent, segments: n, seamTile: 0.6, material: hull),
                Prim.lathe(service, segments: n, seamTile: 0.6, material: blanket)]
    }

    private func capsuleWings(_ l: Int) -> [Surface] {
        var c = Surface(material: cells), f = Surface(material: foil)
        for s: Float in [-1, 1] {
            let x = s * 2.9
            face(&c, V3(x, 5.5, 0.025), V3(1, 0, 0), V3(0, 1, 0), 3.4, 1.5)
            face(&f, V3(x, 5.5, 0), V3(0, 1, 0), V3(1, 0, 0), 1.5, 3.4)
        }
        c.computeTangents(); f.computeTangents()
        return [c, f]
    }

    public func rig(seed: UInt64) -> Rig {
        _ = seed
        var rig = Rig(name: Self.id, lods: 2, switchDistances: [90])
        let rotZ = simd_quatf(degrees: 90, axis: V3(1, 0, 0))     // lathe +Y -> +Z
        let rotX = simd_quatf(degrees: -90, axis: V3(0, 0, 1))    // lathe +Y -> +X
        let flip = simd_quatf(degrees: 180, axis: V3(1, 0, 0))    // lathe +Y -> -Y
        let wingX: [Float] = [-47, -31, 31, 47]
        rig.part("track", pivot: V3(0, ty, 0), joint: .hinge(axis: V3(1, 0, 0), -1...1, duration: 4))
        rig.part("dock", pivot: V3(0, 0, 18), joint: .hinge(axis: V3(0, 0, 1), 0...1, duration: 6))
        var wingNames: [String] = []
        for (k, xc) in wingX.enumerated() {
            for (j, _) in [1, -1].enumerated() {
                let name = "wing\(k * 2 + j)"; wingNames.append(name)
                rig.part(name, pivot: V3(xc, ty, 0), joint: Joint(.revolute, axis: V3(1, 0, 0), range: -180...180, mimic: .init("track", ratio: 180)))
            }
        }
        rig.part("capsule1", pivot: V3(0, 0, 18), joint: Joint(.prismatic, axis: V3(0, 0, 1), range: 0...12, mimic: .init("dock", ratio: 12)))

        // Module layout along Z: (start, length, radius).
        let mods: [(Float, Float, Float)] = [(-24, 9, 2.1), (-15, 5.5, 2.2), (-9.5, 5.5, 2.2), (-4, 8, 2.2), (4, 6, 2.2), (10, 8, 2.1)]
        for l in 0..<2 {
            let seg = [48, 24][l], tseg = [6, 4][l], bayStep = [1, 2][l], nSeg = [6, 3][l]
            // Pressurized modules.
            for (z0, len, r) in mods {
                let prof = [V2(r * 0.93, 0), V2(r, 0.14), V2(r, len - 0.14), V2(r * 0.93, len)]
                rig.base[l].add(Prim.lathe(prof, segments: seg, seamTile: 1.0, material: hull), Xform(translation: V3(0, 0, z0), rotation: rotZ))
            }
            // Gold end caps (aft of lab, forward collar of last module) and berthing collars.
            let cap: [V2] = [V2(1.95, 0), V2(1.5, 0.5), V2(1.1, 0.8), V2(0.0, 0.9)]
            rig.base[l].add(Prim.lathe(cap, segments: seg, seamTile: 0.6, material: blanket), Xform(translation: V3(0, 0, -24), rotation: simd_quatf(degrees: -90, axis: V3(1, 0, 0))))
            let collar: [V2] = [V2(1.0, 0), V2(1.0, 0.5), V2(0.85, 0.55)]
            rig.base[l].add(Prim.lathe(collar, segments: [32, 16][l], seamTile: 0.4, material: dark), Xform(translation: V3(0, 0, 18), rotation: rotZ))
            // Zenith node to truss, nadir port for capsule 2.
            rig.base[l].add(Prim.lathe([V2(0.9, 1.8), V2(0.9, 2.6)], segments: 32, seamTile: 0.6, material: hull))
            rig.base[l].add(Prim.lathe([V2(1.0, -2.2), V2(1.0, -2.8)], segments: 24, seamTile: 0.4, material: dark))

            // Box truss: 4 longerons, battens every bay, face diagonals.
            let bays = 24, bw = (2 * half) / Float(bays)
            let corners: [(Float, Float)] = [(1.5, 1.5), (1.5, -1.5), (-1.5, -1.5), (-1.5, 1.5)]
            for (cy, cz) in corners {
                rig.base[l].add(Prim.tube([V3(-half, ty + cy, cz), V3(half, ty + cy, cz)], radii: [0.1, 0.1], sides: [8, 6][l], seamTile: 0.4, material: truss))
            }
            for i in stride(from: 0, through: bays, by: bayStep) {
                let x = -half + Float(i) * bw
                for q in 0..<4 {
                    let a = corners[q], b = corners[(q + 1) % 4]
                    rig.base[l].add(Prim.tube([V3(x, ty + a.0, a.1), V3(x, ty + b.0, b.1)], radii: [0.05, 0.05], sides: 4, seamTile: 0.3, material: truss, capEnd: false))
                }
            }
            for i in stride(from: 0, to: bays, by: bayStep) {
                let x0 = -half + Float(i) * bw, x1 = x0 + bw * Float(bayStep)
                for q in 0..<4 {
                    let a = corners[q], b = corners[(q + 1) % 4]
                    let flipD = (i / bayStep) % 2 == 0
                    let p0 = flipD ? a : b, p1 = flipD ? b : a
                    rig.base[l].add(Prim.tube([V3(x0, ty + p0.0, p0.1), V3(x1, ty + p1.0, p1.1)], radii: [0.04, 0.04], sides: 4, seamTile: 0.3, material: truss, capEnd: false))
                }
            }
            // Rotary joints and wing roots.
            for xc in wingX {
                rig.base[l].add(Prim.lathe([V2(1.25, -0.8), V2(1.4, -0.7), V2(1.4, 0.7), V2(1.25, 0.8)], segments: [32, 16][l], seamTile: 0.5, material: hull),
                                Xform(translation: V3(xc, ty, 0), rotation: rotX))
            }
            // Radiators: four white panels hung under the truss.
            for rx: Float in [-22, -13, 13, 22] {
                var pan = Surface(material: radiator)
                let segs = [6, 3][l], hgt: Float = 11.0, ph = hgt / Float(segs)
                for i in 0..<segs {
                    let y = 2.4 - (Float(i) + 0.5) * ph
                    face(&pan, V3(rx, y, 0.03), V3(1, 0, 0), V3(0, 1, 0), 3.4, ph - 0.05)
                    face(&pan, V3(rx, y, -0.03), V3(0, 1, 0), V3(1, 0, 0), ph - 0.05, 3.4)
                }
                pan.computeTangents()
                rig.base[l].add(pan)
                rig.base[l].add(box(V3(rx, 2.45, 0), V3(3.6, 0.2, 0.22), dark))
                for s: Float in [-1, 1] { rig.base[l].add(box(V3(rx + s * 1.75, 2.4 - hgt / 2, 0), V3(0.07, hgt, 0.1), dark)) }
            }
            // Cupola on the nadir of module 5.
            let dome: [V2] = (0...6).map { i in let a = Float(i) / 6 * .pi / 2; return V2(1.5 * cos(a), 0.5 + 0.95 * sin(a)) }
            let cx = Xform(translation: V3(0, -2.1, 7), rotation: flip)
            rig.base[l].add(Prim.lathe([V2(1.7, 0), V2(1.5, 0.05), V2(1.5, 0.5)], segments: [32, 16][l], seamTile: 0.5, material: hull), cx)
            rig.base[l].add(Prim.lathe(dome, segments: [32, 16][l], seamTile: 0.6, material: glass), cx)
            for k in 0..<6 {
                let az = Float(k) / 6 * 2 * .pi
                let path: [V3] = (0...4).map { i in let a = Float(i) / 4 * .pi / 2; return V3(1.52 * cos(a) * cos(az), 0.5 + 0.97 * sin(a), 1.52 * cos(a) * sin(az)) }
                rig.base[l].add(Prim.tube(path, radii: path.map { _ in 0.04 }, sides: 4, seamTile: 0.2, material: hull, capEnd: false), cx)
            }
            // Capsule 2 on the nadir port of the central module (static).
            let c2 = Xform(translation: V3(0, -2.8, 0), rotation: flip)
            for s in capsuleParts(l) { rig.base[l].add(s, c2) }
            for s in capsuleWings(l) { rig.base[l].add(s, c2) }
            // Capsule 1 on the forward port (moving part).
            let c1 = Xform(translation: V3(0, 0, 18.5), rotation: rotZ)
            for s in capsuleParts(l) { rig.add(s, c1, to: "capsule1", lods: l...l) }
            for s in capsuleWings(l) { rig.add(s, c1, to: "capsule1", lods: l...l) }

            // Solar wings: 2 blankets each, segmented into panels with rails, beams and a mast.
            for (k, xc) in wingX.enumerated() {
                for (j, sy) in ([Float(1), Float(-1)]).enumerated() {
                    let name = "wing\(k * 2 + j)"
                    var c = Surface(material: cells), f = Surface(material: foil)
                    let len: Float = 35
                    let count = nSeg, segL = len / Float(count)
                    for side: Float in [-1, 1] {
                        let bx = xc + side * 3.5
                        for i in 0..<count {
                            let y = ty + sy * (2.5 + (Float(i) + 0.5) * segL)
                            face(&c, V3(bx, y, 0.02), V3(1, 0, 0), V3(0, 1, 0), 5.0, segL - 0.06)
                            face(&f, V3(bx, y, 0), V3(0, 1, 0), V3(1, 0, 0), segL - 0.06, 5.0)
                        }
                    }
                    c.computeTangents(); f.computeTangents()
                    rig.add(c, to: name, lods: l...l)
                    rig.add(f, to: name, lods: l...l)
                    var rails = box(V3(xc, ty + sy * 2.5, 0.01), V3(12.2, 0.18, 0.14), dark)
                    for side: Float in [-1, 1] {
                        rails.append(box(V3(xc + side * 3.5, ty + sy * 38.0, 0.01), V3(5.2, 0.18, 0.14), dark))
                        for e: Float in [-1, 1] {
                            rails.append(box(V3(xc + side * 3.5 + e * 2.55, ty + sy * 20.0, 0.01), V3(0.1, len, 0.12), dark))
                        }
                    }
                    rig.add(rails, to: name, lods: l...l)
                    let mast = Prim.tube([V3(xc, ty + sy * 1.3, 0), V3(xc, ty + sy * 38.0, 0)], radii: [0.15, 0.15], sides: [8, 5][l], seamTile: 0.4, material: dark)
                    rig.add(mast, to: name, lods: l...l)
                }
            }
            _ = tseg
        }
        rig.states = [RigState("rest"), RigState("track-fwd", ["track": 0.5]), RigState("track-back", ["track": -0.5]), RigState("undocked", ["dock": 1])]
        return rig
    }
}
