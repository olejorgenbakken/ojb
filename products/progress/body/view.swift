import AppKit
import SceneKit

/// Takes the still pictures of the body, in the same room as the apps show it.
@main struct Run {
  static func main() {
    let theatre = Theatre()
    let renderer = SCNRenderer(device: MTLCreateSystemDefaultDevice(), options: nil)
    renderer.scene = theatre.scene
    renderer.pointOfView = theatre.camera
    let green = NSColor(srgbRed: 0.29, green: 0.84, blue: 0.43, alpha: 1)
    let helps = green.blended(withFraction: 0.5, of: .gray)!
    let yellow = NSColor(srgbRed: 1, green: 0.84, blue: 0.04, alpha: 1)

    func shoot(_ name: String, _ side: Int) {
      SCNTransaction.flush()
      let image = renderer.snapshot(
        atTime: 0, with: CGSize(width: side, height: side), antialiasingMode: .multisampling4X)
      try! NSBitmapImageRep(data: image.tiffRepresentation!)!.representation(
        using: .png, properties: [:])!.write(to: URL(filePath: "../stills/\(name).png"))
    }
    func paint(_ parts: [String], _ ink: NSColor, _ more: [String] = []) {
      theatre.paint(
        Dictionary(uniqueKeysWithValues: parts.map { ($0, ink) } + more.map { ($0, helps) }),
        edge: [], dark: true)
    }
    theatre.lit = false
    theatre.fill(360, 360, spill: 14, above: nil)
    for move in Move.all {
      paint(move.main, green, move.helps)
      theatre.face(move.turn)
      theatre.show(move, still: move.bench == nil ? 0.8 : 0.7, alone: true)
      shoot("move-" + move.name.lowercased().replacingOccurrences(of: " ", with: "-"), 360)
    }
    theatre.show(nil, still: 0)
    let groups: [(String, [String], V3, Float, Float)] = [
      ("Chest", ["chest"], V3(0, 5, 0), 2.9, 0.25),
      ("Arms", ["biceps", "triceps"], V3(2.6, 4.7, 0), 2.1, 0.7),
      ("Back", ["upper-back", "trapezius", "lower-back"], V3(0, 4.1, 0), 3.7, 2.8),
      ("Low back", ["lower-back"], V3(0, 2.0, 0), 2.3, 2.8),
      ("Legs", ["quadriceps"], V3(0, -1.4, 0), 3.5, 0.35),
      ("Shoulders", ["deltoids"], V3(0.3, 5.6, 0), 3.2, 0.5),
      ("Core", ["abs", "obliques"], V3(0, 2.2, 0), 2.7, 0.3),
      ("Knees", ["knees", "quadriceps"], V3(1.5, -3.0, 0), 1.8, 0.4),
      ("Triceps", ["triceps"], V3(2.6, 4.7, 0), 2.2, 2.5),
    ]
    for (tone, ink) in [("go", green), ("near", yellow)] {
      for (name, parts, middle, size, turn) in groups {
        paint(parts, ink)
        theatre.face(turn)
        theatre.near(middle, size: size)
        shoot("muscle-\(name)-\(tone)", 180)
      }
    }
    paint(["chest", "biceps", "triceps"], green, ["deltoids"])
    theatre.face(0.4)
    theatre.near(V3(0, 4.7, 0), size: 4.9)
    shoot("ready", 420)
  }
}
