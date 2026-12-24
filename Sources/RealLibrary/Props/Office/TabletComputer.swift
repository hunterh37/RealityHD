import simd
import Foundation

/// 11-inch aluminum tablet lying screen up, 247.6 x 177.5 mm and 5.3 mm thick (iPad Pro 11 class).
/// Machined unibody with 10.5 mm plan corners (12 segments each) and a rolled 0.7 mm edge bevel, black
/// glass front with a 6.5 mm bezel, front camera, edge-mounted pencil strip, power button, volume
/// rocker, USB-C port and speaker slots. The display is a rounded panel with UVs 0...1 (v up toward
/// the far long edge) and has off and on states; on adds a faint fill light.
public struct TabletComputer: RealArticulated {
    public static let id = "tablet-computer"
    public static let summary = "11-inch aluminum tablet, 5.3 mm: rolled-edge unibody, black glass bezel, front camera, buttons, USB-C port and an off/on display."
    public static let tags = ["prop", "electronics", "handheld", "metal", "articulated"]
    public static let budget = 12_000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 28, elevation: 32, distance: 0.85, studio: true)

    /// Body finish: "metal.anodized" (silver) or "metal.anodized-black" (space black).
    public var finish: MaterialKey = "metal.anodized"
    public var width: Float = 0.2476
    public var depth: Float = 0.1775
    public var thickness: Float = 0.0053
    /// Bezel width around the display (m).
    public var bezel: Float = 0.0065
    public init() {}

    public func rig(seed: UInt64) -> Rig {
        var rig = Rig(name: Self.id, lods: 3, switchDistances: [2, 5])
        let W = width, D = depth, H = thickness
        let corner: Float = 0.0105
        let flat = simd_quatf(degrees: -90, axis: V3(1, 0, 0))   // extrude z -> +Y, outline y -> -Z
        let black: MaterialKey = "plastic.black"
        let seg = [12, 6, 3], bseg = [6, 3, 1]
        let glassT: Float = 0.0006
        let sw = W - 2 * bezel, sh = D - 2 * bezel

        for l in 0..<3 {
            var m = Model(name: Self.id)
            // Unibody: rolled edge on both faces.
            m.add(Prim.extrude(Shape2D.roundedRect(W, D, radius: corner, segments: seg[l]), depth: H - glassT, bevel: 0.0009 + (l == 0 ? 0.0002 : 0),
                               bevelSegments: bseg[l], material: finish),
                  Xform(translation: V3(0, (H - glassT) / 2, 0), rotation: flat))
            // Front glass: black, slightly inset from the aluminum rim.
            m.add(Prim.extrude(Shape2D.roundedRect(W - 0.0016, D - 0.0016, radius: corner - 0.0008, segments: seg[l]), depth: glassT,
                               bevel: 0.0002, bevelSegments: max(1, bseg[l] / 2), material: "screen.off"),
                  Xform(translation: V3(0, H - glassT / 2, 0), rotation: flat))
            if l < 2 {
                // Edge hardware.
                let y = (H - glassT) / 2
                m.add(Prim.roundedBox(V3(0.0102, 0.0006, 0.0014), radius: 0.0005, bevelSegments: l == 0 ? 3 : 1, material: finish),    // power button
                      Xform(translation: V3(W / 2 - 0.02, y, -D / 2 - 0.00025)))
                for dx: Float in [-0.0105, 0.0105] {
                    m.add(Prim.roundedBox(V3(0.0085, 0.0006, 0.0013), radius: 0.0005, bevelSegments: l == 0 ? 3 : 1, material: finish),  // volume
                          Xform(translation: V3(-W / 2 + 0.04 + dx, y, -D / 2 - 0.0002)))
                }
                // Pencil strip on the right long edge, USB-C port on the bottom short edge.
                m.add(Prim.roundedBox(V3(0.0003, 0.0022, 0.1), radius: 0.0001, bevelSegments: 1, material: "plastic.matte:2A2B2D"),
                      Xform(translation: V3(W / 2 + 0.00005, y, 0.0)))
                m.add(Prim.roundedBox(V3(0.0089, 0.0026, 0.0006), radius: 0.0011, bevelSegments: 2, material: black),
                      Xform(translation: V3(0, y, D / 2 + 0.00002)))
                // Speaker slots, four each at both short ends of the long edges.
                if l == 0 {
                    for sx: Float in [-1, 1] { for k in 0..<4 {
                        m.add(Prim.roundedBox(V3(0.0017, 0.0018, 0.0006), radius: 0.0007, bevelSegments: 2, material: black),
                              Xform(translation: V3(sx * (W / 2 - 0.022 - Float(k) * 0.0034), y, D / 2 + 0.00002)))
                    } }
                }
            }
            if l == 0 {
                // Front camera in the landscape top bezel.
                m.add(Prim.cylinder(radius: 0.0012, height: 0.0001, bevel: 0.00005, segments: 24, bevelSegments: 1, material: "screen.off"),
                      Xform(translation: V3(0, H + 0.0002, -D / 2 + bezel / 2)))
                m.add(Prim.torus(major: 0.0013, minor: 0.00018, segments: 48, sides: 8, material: "plastic.gloss:1A1B2E"),
                      Xform(translation: V3(0, H + 0.00025, -D / 2 + bezel / 2)))
            }
            rig.base[l] = m
        }
        // Display panel: rounded fan with planar UVs, floating 0.1 mm over the glass.
        func panel(_ mat: MaterialKey, _ l: Int) -> Surface {
            var s = Surface(material: mat)
            let outline = Shape2D.roundedRect(sw, sh, radius: 0.0055, segments: seg[l])
            let y = H + 0.0002, n = V3(0, 1, 0)
            let c = s.add(V3(0, y, 0), n, V2(0.5, 0.5))
            let ids = outline.map { s.add(V3($0.x, y, -$0.y), n, V2($0.x / sw + 0.5, $0.y / sh + 0.5)) }
            for i in ids.indices { s.tri(c, ids[i], ids[(i + 1) % ids.count]) }
            s.computeTangents()
            return s
        }
        rig.part("screen", pivot: V3(0, H, 0), joint: .fixed, options: 2)
        for l in 0..<3 {
            rig.add(panel("screen.off", l), to: "screen", lods: l...l)
            rig.add(panel("screen.ui", l), to: "screen", option: 1, lods: l...l)
        }
        rig.lights = [RigLight(name: "screen-glow", kind: .point, part: "screen", option: 1, position: V3(0, 0.22, 0.02),
                               color: V3(0.78, 0.85, 1.0), intensity: 45, attenuationRadius: 1.0)]
        groundAO(&rig, height: 0.004, floor: 0.75)
        rig.states = [RigState("off"), RigState("on", options: ["screen": 1])]
        return rig
    }
}
