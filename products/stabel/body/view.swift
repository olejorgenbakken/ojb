import AppKit
import SceneKit
import SwiftUI

/// Takes the still pictures of the body, in the same room as the apps show it. With names of
/// movements after it, it takes only those: small ones, since the library has hundreds.
@main struct Run {
  static func main() {
    let theatre = Theatre()
    let renderer = SCNRenderer(device: MTLCreateSystemDefaultDevice(), options: nil)
    renderer.scene = theatre.scene
    renderer.pointOfView = theatre.camera
    let brand = NSColor(Color.brand).usingColorSpace(.sRGB)!
    let helps = NSColor(Color.helping).usingColorSpace(.sRGB)!
    let near = NSColor(Color.near).usingColorSpace(.sRGB)!

    func shoot(_ name: String, _ side: Int) {
      SCNTransaction.flush()
      let image = renderer.snapshot(
        atTime: 0, with: CGSize(width: side, height: side), antialiasingMode: .multisampling4X)
      try! NSBitmapImageRep(data: image.tiffRepresentation!)!.representation(
        using: .png, properties: [:])!.write(to: URL(filePath: "../stills/\(name).png"))
    }
    func small(_ name: String, _ side: Int, in folder: String = "moves") {
      SCNTransaction.flush()
      let image = renderer.snapshot(
        atTime: 0, with: CGSize(width: side, height: side), antialiasingMode: .multisampling4X)
      let file = CGImageDestinationCreateWithURL(
        URL(filePath: "../\(folder)/\(name).heic") as CFURL, "public.heic" as CFString, 1, nil)!
      CGImageDestinationAddImage(
        file, image.cgImage(forProposedRect: nil, context: nil, hints: nil)!,
        [kCGImageDestinationLossyCompressionQuality: 0.75] as CFDictionary)
      precondition(CGImageDestinationFinalize(file), name)
    }
    func paint(_ parts: [String], _ ink: NSColor, _ more: [String] = []) {
      theatre.paint(
        Dictionary(uniqueKeysWithValues: parts.map { ($0, ink) } + more.map { ($0, helps) }),
        edge: [], dark: true)
    }
    theatre.lit = false
    // The same picture is shown in light and dark.
    theatre.gleam = Finish.dark / 2
    theatre.fill(
      CGSize(width: 360, height: 360), free: CGRect(x: 14, y: 14, width: 332, height: 332),
      above: nil)
    func pose(_ move: Move) -> String {
      paint(move.main, brand, move.helps)
      theatre.face(move.turn)
      theatre.show(move, still: move.bench == nil ? 0.8 : 0.7, alone: true)
      Finish.grain(theatre.scene.rootNode)
      return "move-" + move.name.lowercased().replacingOccurrences(of: " ", with: "-")
    }
    let names = CommandLine.arguments.dropFirst()
    // -kit takes the equipment alone, light and dark.
    if names.first == "-kit" {
      theatre.show(nil, still: 0, calm: true)
      theatre.body.root.isHidden = true
      let turn: Float = 0.7
      theatre.face(turn)
      for (name, make) in Things.all {
        for dark in [false, true] {
          let thing = make(theatre.body)
          Finish.grain(thing)
          Finish.gleam(thing, dark ? Finish.dark : 0)
          theatre.body.root.parent!.addChildNode(thing)
          let (middle, size) = Things.place(thing, turn: turn, tilt: Side.tilt)
          theatre.near(middle, size: size)
          small(Things.file(name) + (dark ? "-dark" : ""), 300, in: "phone/kit")
          thing.removeFromParentNode()
        }
      }
      return
    }
    guard names.isEmpty else {
      for name in names { small(pose(Move.named(name)), 256) }
      return
    }
    for move in Move.all { shoot(pose(move), 360) }
    // At once, since nobody moves the clock here.
    theatre.show(nil, still: 0, calm: true)
    let groups = [
      ("Chest", ["chest"]),
      ("Shoulders", ["deltoids"]),
      ("Biceps", ["biceps"]),
      ("Triceps", ["triceps"]),
      ("Forearms", ["forearm"]),
      ("Back", ["upper-back"]),
      ("Traps", ["trapezius"]),
      ("Lower back", ["lower-back"]),
      ("Abs", ["abs"]),
      ("Obliques", ["obliques"]),
      ("Quads", ["quadriceps"]),
      ("Hamstrings", ["hamstring"]),
      ("Glutes", ["gluteal"]),
      ("Calves", ["calves"]),
      ("Inner thighs", ["adductors"]),
      ("Knees", ["knees", "quadriceps"]),
    ]
    for (tone, ink) in [("go", brand), ("near", near)] {
      for (name, parts) in groups {
        let focus = Focus.all[parts[0]]!
        paint(parts, ink)
        theatre.face(focus.turn)
        theatre.near(focus.middle, size: focus.size)
        shoot("muscle-\(name)-\(tone)", 180)
      }
    }
    paint(["chest", "biceps", "triceps"], brand, ["deltoids"])
    theatre.face(0.4)
    theatre.near(V3(0, 4.7, 0), size: 4.9)
    shoot("ready", 420)
  }
}
