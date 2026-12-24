import simd
import RealCore

/// Rainbow trout (Oncorhynchus mykiss), 0.35 m: slim fusiform body with a pink-red lateral stripe, dense black spots over back, adipose fin and tail, and a short blunt snout.
/// Articulated through the shared fish rig: tail yaw at the peduncle, lower jaw hinge; states rest, swim-left, swim-right, mouth-open.
public struct RainbowTrout: RealArticulated {
    public static let id = "rainbow-trout"
    public static let summary = "Rainbow trout (Oncorhynchus mykiss), 0.35 m: lofted spindle body, pink lateral stripe, black spots, adipose fin, gill cover, eye."
    public static let tags = ["prop", "fish", "handheld", "articulated", "outdoor", "water"]
    public static let budget = 12000
    public static let author = "realityhd"
    public static let preview = PreviewHint(azimuth: 20, elevation: 12, studio: true)

    /// Total length snout to caudal tip (m); everything scales with it.
    public var length: Float = 0.35
    /// Skin atlas material (stripe and spots live in the skin program, pattern 8).
    public var skin: MaterialKey = "fish.rainbow-trout-skin"
    /// Fin membrane material.
    public var fin: MaterialKey = "fish.trout-fin"
    /// Eye material.
    public var eye: MaterialKey = "fish.eye-dark"
    public init() {}

    /// Body plan for this species.
    public var shape: FishShape {
        var f = FishShape()
        f.length = length
        f.bodyFrac = 0.84
        f.depth = 0.2
        f.maxAt = 0.4
        f.width = 0.52
        f.peduncle = 0.34
        f.snout = 0.85
        f.arch = 0.06
        f.keel = 0.12
        f.section = 2.1
        f.mouthEnd = 0.1
        f.mouthY = -0.04
        f.mouthDrop = 0.15
        f.underbite = 0.004
        f.operculum = 0.24
        f.eyeAt = 0.07
        f.eyeY = 0.3
        f.eyeR = 0.022
        f.dorsal = FishShape.Fin(0.38, 0.52, height: 0.11, rake: 24, peak: 0.3, rays: 12)
        f.anal = FishShape.Fin(0.7, 0.8, height: 0.075, rake: 30, rays: 10)
        f.adipose = true
        f.caudal = .emarginate
        f.caudalSpread = 0.2
        f.pectoral = 0.13
        f.pelvic = 0.1
        f.pelvicAt = 0.45
        f.skin = skin; f.fin = fin; f.eye = eye
        return f
    }

    public func rig(seed: UInt64) -> Rig { FishRig.rig(id: Self.id, shape: shape, seed: seed) }
}
