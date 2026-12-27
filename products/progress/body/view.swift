import AppKit
import SceneKit

@main struct Run {
  static func main() {
    let mode = CommandLine.arguments[1]
    let body = Body()
    let scene = SCNScene()
    scene.background.contents = NSColor(white: 0.08, alpha: 1)
    Body.light(scene)
    scene.rootNode.addChildNode(body.root)
    let hue: [NSColor] = [
      .systemRed, .systemGreen, .systemBlue, .systemOrange, .systemPurple, .systemTeal,
      .systemYellow, .systemPink, .systemBrown, .cyan,
    ]
    if mode == "map" {
      body.paint(
        Dictionary(uniqueKeysWithValues: Body.muscles.enumerated().map { ($1, hue[$0 % 10]) }))
    }
    let cam = SCNNode()
    cam.camera = SCNCamera()
    cam.camera!.usesOrthographicProjection = true
    cam.camera!.orthographicScale = 9.3
    cam.camera!.zFar = 200
    scene.rootNode.addChildNode(cam)
    let green = NSColor(srgbRed: 0.29, green: 0.84, blue: 0.43, alpha: 1)
    if mode == "stills" {
      scene.background.contents = NSColor.clear
      let r = SCNRenderer(device: MTLCreateSystemDefaultDevice(), options: nil)
      r.scene = scene
      r.pointOfView = cam
      func shoot(
        _ name: String, _ look: V3, _ size: Float, _ turn: Float, _ side: Int, _ rise: Float = 7
      ) {
        cam.camera!.orthographicScale = Double(size)
        cam.simdPosition = look + V3(sin(turn) * 40, rise, cos(turn) * 40)
        cam.simdOrientation = simd_quatf(ix: 0, iy: 0, iz: 0, r: 1)
        cam.simdLook(at: look, up: V3(0, 1, 0), localFront: V3(0, 0, -1))
        let image = r.snapshot(
          atTime: 0, with: CGSize(width: side, height: side), antialiasingMode: .multisampling4X)
        try! NSBitmapImageRep(data: image.tiffRepresentation!)!.representation(
          using: .png, properties: [:])!.write(to: URL(filePath: "../stills/\(name).png"))
      }
      let helps = green.blended(withFraction: 0.5, of: .gray)!
      for m in Move.all {
        let g = Gear(m)
        scene.rootNode.addChildNode(g.root)
        body.paint(
          Dictionary(uniqueKeysWithValues: m.main.map { ($0, green) } + m.helps.map { ($0, helps) })
        )
        body.stand(m, at: m.bench == nil ? 0.8 : 0.7, gear: g)
        shoot(
          "move-" + m.name.lowercased().replacingOccurrences(of: " ", with: "-"), m.look,
          m.size * (m.bench == nil ? 0.98 : 0.94), m.turn, 330)
        g.root.removeFromParentNode()
      }
      body.stand(.standing, at: 0)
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
      for (tone, ink) in [
        ("go", green), ("near", NSColor(srgbRed: 1, green: 0.84, blue: 0.04, alpha: 1)),
      ] {
        for (name, parts, look, size, turn) in groups {
          body.paint(
            Dictionary(uniqueKeysWithValues: parts.map { ($0, ink) }),
            skin: NSColor(white: 0.52, alpha: 1), muscle: NSColor(white: 0.42, alpha: 1))
          shoot("muscle-\(name)-\(tone)", look, size, turn, 180, 4)
        }
      }
      body.paint(["chest": green, "biceps": green, "triceps": green, "deltoids": helps])
      shoot("ready", V3(0, 4.7, 0), 4.9, 0.4, 420, 4)
      return
    }
    if mode.hasPrefix("moves") {
      cam.camera!.orthographicScale = 8
      let r = SCNRenderer(device: MTLCreateSystemDefaultDevice(), options: nil)
      r.scene = scene
      r.pointOfView = cam
      let half =
        mode == "moves1"
        ? Array(Move.all[..<4])
        : mode == "moves3" ? [.hammer, .dumbbells, .standing, .raise] : Array(Move.all[6...])
      let w = 480
      let h = 480
      let sheet = NSImage(size: NSSize(width: w * 4, height: h * 4))
      sheet.lockFocus()
      for (row, m) in half.enumerated() {
        let g = Gear(m)
        scene.rootNode.addChildNode(g.root)
        body.paint(
          Dictionary(
            uniqueKeysWithValues: m.main.map { ($0, green) }
              + m.helps.map {
                ($0, green.blended(withFraction: 0.55, of: NSColor(white: 0.5, alpha: 1))!)
              }))
        for (col, (t, a)) in [(Float(0), m.turn), (0.5, m.turn), (1, m.turn), (1, Float(1.57))]
          .enumerated()
        {
          body.stand(m, at: t, gear: g)
          let c = m.look
          cam.camera!.orthographicScale = Double(m.size)
          cam.simdPosition = c + V3(sin(a) * 40, 7, cos(a) * 40)
          cam.simdOrientation = simd_quatf(ix: 0, iy: 0, iz: 0, r: 1)
          cam.simdLook(at: c, up: V3(0, 1, 0), localFront: V3(0, 0, -1))
          r.snapshot(
            atTime: 0, with: CGSize(width: w, height: h), antialiasingMode: .multisampling4X
          ).draw(in: NSRect(x: col * w, y: (3 - row) * h, width: w, height: h))
        }
        g.root.removeFromParentNode()
      }
      sheet.unlockFocus()
      try! NSBitmapImageRep(data: sheet.tiffRepresentation!)!.representation(
        using: .png, properties: [:])!.write(to: URL(filePath: "build/\(mode).png"))
      return
    }
    let r = SCNRenderer(device: MTLCreateSystemDefaultDevice(), options: nil)
    r.scene = scene
    r.pointOfView = cam
    let w = 620
    let h = 960
    let sheet = NSImage(size: NSSize(width: w * 4, height: h))
    sheet.lockFocus()
    for (i, a) in [Float(0), 0.75, 1.57, 3.1416].enumerated() {
      cam.simdPosition = V3(sin(a) * 40, 0.55, cos(a) * 40)
      cam.simdLook(at: V3(0, 0.55, 0))
      r.snapshot(atTime: 0, with: CGSize(width: w, height: h), antialiasingMode: .multisampling4X)
        .draw(in: NSRect(x: i * w, y: 0, width: w, height: h))
    }
    sheet.unlockFocus()
    try! NSBitmapImageRep(data: sheet.tiffRepresentation!)!.representation(
      using: .png, properties: [:])!.write(to: URL(filePath: "build/\(mode).png"))
  }
}
