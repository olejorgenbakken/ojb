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
      return "move-" + move.name.lowercased().replacingOccurrences(of: " ", with: "-")
    }
    let names = CommandLine.arguments.dropFirst()
    if names.first == "-time" {
      for plain in [false, true, false, true] {
        for name in ["press seated machine", "Squat"] {
          theatre.show(.standing, still: 0, alone: true)
          _ = pose(Move.named(name))
          if plain {
            theatre.scene.rootNode.enumerateHierarchy { node, _ in
              if let m = node.geometry?.firstMaterial, m.shaderModifiers?[.surface]?.contains("finishNoise") == true {
                m.shaderModifiers = m.shaderModifiers!.filter { $0.key != .surface }
              }
            }
          }
          var took: [Double] = []
          for i in 0..<70 {
            let from = Date()
            _ = renderer.snapshot(atTime: Double(i) / 60, with: CGSize(width: 1206, height: 2622), antialiasingMode: .multisampling4X)
            took.append(Date().timeIntervalSince(from) * 1000)
          }
          let sorted = took.dropFirst(10).sorted()
          print(name, plain ? "without texture" : "with texture", sorted[30], "worst", sorted.last!)
        }
      }
      return
    }
    // -kit takes the equipment alone, light and dark.
    if names.first == "-kit" {
      theatre.show(nil, still: 0, calm: true)
      theatre.body.root.isHidden = true
      let turn: Float = 0.7
      theatre.face(turn)
      for (name, make) in Things.all {
        for dark in [false, true] {
          let thing = make(theatre.body)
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
    let groups: [(String, [String], V3, Float, Float)] = [
      ("Chest", ["chest"], V3(0, 5, 0), 2.9, 0.25),
      ("Shoulders", ["deltoids"], V3(0.3, 5.6, 0), 3.2, 0.5),
      ("Biceps", ["biceps"], V3(2.2, 4.6, 0), 2.1, 0.5),
      ("Triceps", ["triceps"], V3(2.3, 4.7, 0), 2.2, 2.5),
      ("Forearms", ["forearm"], V3(2.75, 2.3, 0), 2.2, 0.5),
      ("Back", ["upper-back"], V3(0, 4.1, 0), 3.4, 2.8),
      ("Traps", ["trapezius"], V3(0, 5.4, 0), 2.9, 2.8),
      ("Lower back", ["lower-back"], V3(0, 2.0, 0), 2.3, 2.8),
      ("Abs", ["abs"], V3(0, 2.4, 0), 2.7, 0.3),
      ("Obliques", ["obliques"], V3(0.3, 2.2, 0), 2.6, 0.8),
      ("Quads", ["quadriceps"], V3(0, -1.2, 0), 3.2, 0.35),
      ("Hamstrings", ["hamstring"], V3(0, -1.5, 0), 3.0, 2.8),
      ("Glutes", ["gluteal"], V3(0, 0.6, 0), 2.6, 2.7),
      ("Calves", ["calves"], V3(0, -5.0, 0), 3.0, 2.8),
      ("Inner thighs", ["adductors"], V3(0, -0.6, 0), 2.6, 0.15),
      ("Knees", ["knees", "quadriceps"], V3(1.5, -3.0, 0), 1.8, 0.4),
    ]
    for (tone, ink) in [("go", brand), ("near", near)] {
      for (name, parts, middle, size, turn) in groups {
        paint(parts, ink)
        theatre.face(turn)
        theatre.near(middle, size: size)
        shoot("muscle-\(name)-\(tone)", 180)
      }
    }
    paint(["chest", "biceps", "triceps"], brand, ["deltoids"])
    theatre.face(0.4)
    theatre.near(V3(0, 4.7, 0), size: 4.9)
    shoot("ready", 420)
  }
}
