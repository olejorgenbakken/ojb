import AVFoundation
import AppKit
import Metal
import SceneKit
import SwiftUI

/// Films the movements it gets the names of. The clock is moved by hand, so a slow Mac gives the
/// same film as a fast one.
@main struct Film {
  static func main() async throws {
    // -wear "tee shorts" dresses the body.
    let wear = (UserDefaults.standard.string(forKey: "wear") ?? "").split(separator: " ")
      .compactMap { Wear(rawValue: String($0)) }
    let isDressed = CommandLine.arguments.dropFirst().first == "-wear"
    let names = CommandLine.arguments.dropFirst(isDressed ? 3 : 1)
    let moves = names.map(Move.named)
    guard !moves.isEmpty else {
      print("Name at least one movement: film.sh \"Squat\" \"Bench press\"")
      exit(1)
    }
    if let wrong = zip(names, moves).first(where: { $1.name == Move.standing.name }) {
      print("No movement is called \(wrong.0)")
      exit(1)
    }
    let (wide, high, rate, each, across) = (590, 960, 30, 4, 12)
    let size = CGSize(width: wide, height: high)
    let theatre = Theatre()
    let renderer = SCNRenderer(device: MTLCreateSystemDefaultDevice(), options: nil)
    renderer.scene = theatre.scene
    renderer.pointOfView = theatre.camera
    theatre.fill(
      size, free: CGRect(x: 20, y: 130, width: wide - 40, height: high - 330), above: nil)
    let brand = NSColor(Color.brand).usingColorSpace(.sRGB)!
    let helps = NSColor(Color.helping).usingColorSpace(.sRGB)!

    // RING=1 has the ones before and after standing behind, and DARK=1 is dark. TIME=1 measures.
    let asks = ProcessInfo.processInfo.environment
    // EYE="2.7 0.2 1" looks from there, as -eye does in the app.
    if let eye = asks["EYE"] { UserDefaults.standard.register(defaults: ["eye": eye]) }
    let (isRing, isDark) = (asks["RING"] != nil, asks["DARK"] != nil)
    // PLACES="0 1 2 1" is where in the session each is.
    let places = (asks["PLACES"] ?? "").split(separator: " ").compactMap { Int($0) }
    func show(_ row: Int, ring: Bool) {
      let move = moves[row]
      theatre.show(
        move, still: nil, wear: wear, in: .init(sun: 30, isRising: false, isDark: isDark),
        row: ring ? places.indices.contains(row) ? places[row] : row : nil)
      theatre.paint(
        Dictionary(
          uniqueKeysWithValues: move.main.map { ($0, brand) } + move.helps.map { ($0, helps) }),
        edge: [], dark: isDark)
    }
    // CLOSE=1 takes stills of the states of the muscles, from as near as the page on Training goes.
    if asks["CLOSE"] != nil {
      let (points, scale) = (CGSize(width: 390, height: 430), 3.0)
      let red = NSColor(srgbRed: 0.8, green: 0.16, blue: 0.15, alpha: 1)
      let violet = NSColor(srgbRed: 0.6, green: 0.545, blue: 0.8, alpha: 1)
      theatre.fill(points, free: CGRect(x: 40, y: 16, width: 310, height: 398), above: nil)
      theatre.face(0.35)
      theatre.show(nil, still: nil)
      let views: [(String, String?, Float, Float)] = [
        ("front", nil, 1, 0), ("chest", "chest", 1, 0), ("chest-near", "chest", 2.4, 0),
        ("deltoids-near", "deltoids", 2.4, 0), ("hamstring", "hamstring", 1, 0),
        ("hamstring-near", "hamstring", 2.4, -0.4),
      ]
      for shade in [false] { theatre.camera.camera!.screenSpaceAmbientOcclusionIntensity = shade ? 1.4 : 0
      for (name, part, near, up) in views {
        theatre.focus(nil)
        theatre.paint(
          [
            "chest": brand, "biceps": brand, "quadriceps": brand, "gluteal": brand,
            "deltoids": violet, "triceps": violet, "hamstring": red,
          ], edge: Swift.Set([part].compactMap(\.self)), hurt: ["hamstring"], dark: isDark)
        theatre.focus(part)
        for _ in 0..<300 { theatre.tick(1 / 60) }
        if near != 1 { theatre.zoom(by: near, most: 1) }
        for _ in 0..<300 { theatre.tick(1 / 60) }
        if up != 0 { theatre.climb(by: up) }
        for _ in 0..<300 { theatre.tick(1 / 60) }
        SCNTransaction.flush()
        let image = renderer.snapshot(
          atTime: 0, with: CGSize(width: points.width * scale, height: points.height * scale),
          antialiasingMode: .multisampling4X)
        try NSBitmapImageRep(data: image.tiffRepresentation!)!
          .representation(using: .png, properties: [:])!
          .write(to: URL(filePath: "build/close-\(name)-\(isDark ? "dark" : "light")\(shade ? "" : "-off").png"))
        theatre.reset()
      }
      }
      return
    }
    if asks["BENCH"] != nil {
      try Bench.run(theatre, renderer, moves, dark: isDark) { show($0, ring: true) }
      return
    }
    if asks["TIME"] != nil {
      try Self.time(theatre, renderer) { show($0, ring: true) }
      return
    }

    let film = URL(filePath: "build/film.mp4")
    try? FileManager.default.removeItem(at: film)
    let writer = try AVAssetWriter(url: film, fileType: .mp4)
    let input = AVAssetWriterInput(
      mediaType: .video,
      outputSettings: [
        AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: wide, AVVideoHeightKey: high,
      ])
    let look = CVPixelBufferCreationAttributes(
      pixelFormatType: .init(rawValue: kCVPixelFormatType_32ARGB),
      size: .init(width: wide, height: high))
    let frames = writer.inputPixelBufferReceiver(for: input, pixelBufferAttributes: look)
    try writer.start()
    writer.startSession(atSourceTime: .zero)

    func canvas(_ data: UnsafeMutableRawPointer?, _ wide: Int, _ high: Int, _ row: Int) -> CGContext
    {
      CGContext(
        data: data, width: wide, height: high, bitsPerComponent: 8, bytesPerRow: row,
        space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue)!
    }
    let (w, h) = (wide / 3, high / 3)
    let sheet = canvas(nil, w * across, h * moves.count, 0)
    // SECS="2 10 4" is how long each is shown.
    let secs = (asks["SECS"] ?? "").split(separator: " ").compactMap { Int($0) }
    var shot = 0

    for row in moves.indices {
      show(row, ring: isRing)
      let last = secs.indices.contains(row) ? secs[row] : each
      for n in 0..<last * rate {
        for _ in 0..<2 { theatre.tick(1 / Double(rate * 2)) }
        SCNTransaction.flush()
        let time = CMTime(value: CMTimeValue(shot), timescale: CMTimeScale(rate))
        shot += 1
        let image = renderer.snapshot(
          atTime: time.seconds, with: size, antialiasingMode: .multisampling4X
        ).cgImage(forProposedRect: nil, context: nil, hints: nil)!
        var buffer = try CVMutablePixelBuffer(look)
        buffer.accessUnsafeMutableRawPlaneBytes { planes in
          canvas(planes[0].bytes.baseAddress, wide, high, planes[0].properties.bytesPerRow)
            .draw(image, in: CGRect(origin: .zero, size: size))
        }
        try await frames.append(CVReadOnlyPixelBuffer(buffer), with: time)
        let (column, rest) = n.quotientAndRemainder(dividingBy: max(1, last * rate / across))
        if rest == 0, column < across {
          sheet.draw(
            image, in: CGRect(x: column * w, y: (moves.count - 1 - row) * h, width: w, height: h))
        }
      }
    }
    frames.finish()
    await writer.finishWriting()
    guard writer.status == .completed else { throw writer.error! }
    try NSBitmapImageRep(cgImage: sheet.makeImage()!).representation(using: .png, properties: [:])!
      .write(to: URL(filePath: "build/film.png"))
    print("body/build/film.mp4\nbody/build/film.png")
  }

  /// How long the graphics chip takes for a picture as large as a phone's screen, with one, three
  /// and five bodies, with and without blur. A Mac is not a phone, so only the ratios count.
  static func time(_ theatre: Theatre, _ renderer: SCNRenderer, _ show: (Int) -> Void) throws {
    let device = renderer.device!
    let made = Date()
    _ = Body()
    let body = -made.timeIntervalSinceNow * 1000
    let queue = device.makeCommandQueue()!
    let (wide, high) = (1206, 2622)
    func texture(_ format: MTLPixelFormat) -> MTLTexture {
      let what = MTLTextureDescriptor.texture2DDescriptor(
        pixelFormat: format, width: wide, height: high, mipmapped: false)
      what.usage = [.renderTarget, .shaderRead]
      what.storageMode = .private
      return device.makeTexture(descriptor: what)!
    }
    let (colour, depth) = (texture(.bgra8Unorm_srgb), texture(.depth32Float))
    var lines = ["\(device.name), \(wide) x \(high), milliseconds, the middle one of 60", "  a body is made in \(String(format: "%.1f", body))"]
    // Alone, and in the middle of a change, three times.
    show(0)
    for _ in 0..<120 { theatre.tick(1 / 60) }
    for round in 0..<3 {
      for bodies in [1, 2] {
        if bodies == 2 {
          let from = Date()
          show(round % 2 == 0 ? 1 : 0)
          lines.append("  made ready in \(String(format: "%.1f", -from.timeIntervalSinceNow * 1000))")
          for _ in 0..<36 { theatre.tick(1 / 60) }
        }
        SCNTransaction.flush()
        var times: [Double] = []
        for n in 0..<70 {
          let pass = MTLRenderPassDescriptor()
          pass.colorAttachments[0].texture = colour
          pass.colorAttachments[0].loadAction = .clear
          pass.colorAttachments[0].storeAction = .store
          pass.depthAttachment.texture = depth
          pass.depthAttachment.loadAction = .clear
          pass.depthAttachment.clearDepth = 1
          let work = queue.makeCommandBuffer()!
          let from = Date()
          renderer.render(
            atTime: Double(n) / 60, viewport: CGRect(x: 0, y: 0, width: wide, height: high),
            commandBuffer: work, passDescriptor: pass)
          work.commit()
          work.waitUntilCompleted()
          if n >= 10 { times.append(-from.timeIntervalSinceNow * 1000) }
        }
        times.sort()
        lines.append(
          "\(bodies) bodies: \(String(format: "%.1f", times[30])), worst \(String(format: "%.1f", times.last!))"
        )
        if bodies == 2 { for _ in 0..<120 { theatre.tick(1 / 60) } }
      }
    }
    let text = lines.joined(separator: "\n")
    print(text)
    try text.write(to: URL(filePath: "build/time.txt"), atomically: true, encoding: .utf8)
  }
}

/// What each thing costs, one at a time and all together, and how it looks.
enum Bench {
  static func walk(_ root: SCNNode, _ act: (SCNNode) -> Void) {
    act(root)
    root.childNodes.forEach { walk($0, act) }
  }
  static func run(
    _ theatre: Theatre, _ renderer: SCNRenderer, _ moves: [Move], dark: Bool, _ show: (Int) -> Void
  ) throws {
    var lines: [String] = []
    func say(_ text: String) {
      lines.append(text)
      print(text)
      try? lines.joined(separator: "\n").write(
        to: URL(filePath: "build/time.txt"), atomically: true, encoding: .utf8)
    }
    let device = renderer.device!, queue = device.makeCommandQueue()!
    probe(device, say)
    let (wide, high) = (1206, 2622)
    func target(_ format: MTLPixelFormat, _ samples: Int) -> MTLTexture {
      let what = MTLTextureDescriptor.texture2DDescriptor(
        pixelFormat: format, width: wide, height: high, mipmapped: false)
      (what.usage, what.storageMode, what.sampleCount) = (.renderTarget, .private, samples)
      what.textureType = samples > 1 ? .type2DMultisample : .type2D
      return device.makeTexture(descriptor: what)!
    }
    var targets: [Int: (MTLTexture, MTLTexture)] = [:]
    for n in [1, 2, 4] where device.supportsTextureSampleCount(n) { targets[n] = (target(.bgra8Unorm_srgb, n), target(.depth32Float, n)) }
    let flat = targets[1]!.0
    say("samples: \(targets.keys.sorted())")
    func draw(_ asked: Int) -> (gpu: Double, cpu: Double) {
      let samples = targets[asked] == nil ? 1 : asked
      let pass = MTLRenderPassDescriptor()
      pass.colorAttachments[0].texture = targets[samples]!.0
      pass.colorAttachments[0].loadAction = .clear
      pass.colorAttachments[0].storeAction = samples > 1 ? .multisampleResolve : .store
      if samples > 1 { pass.colorAttachments[0].resolveTexture = flat }
      pass.depthAttachment.texture = targets[samples]!.1
      (pass.depthAttachment.loadAction, pass.depthAttachment.clearDepth) = (.clear, 1)
      theatre.tick(1 / 60)
      SCNTransaction.flush()
      let work = queue.makeCommandBuffer()!, from = Date()
      renderer.render(
        atTime: 0, viewport: CGRect(x: 0, y: 0, width: wide, height: high), commandBuffer: work,
        passDescriptor: pass)
      let cpu = -from.timeIntervalSinceNow * 1000
      work.commit()
      work.waitUntilCompleted()
      return ((work.gpuEndTime - work.gpuStartTime) * 1000, cpu)
    }
    let camera = theatre.camera.camera!
    var key: SCNLight!
    walk(theatre.scene.rootNode) { if $0.light?.castsShadow == true { key = $0.light } }
    var samples = 4
    func shade(_ on: Bool) {
      camera.screenSpaceAmbientOcclusionRadius = on ? 1.6 : 5
      camera.screenSpaceAmbientOcclusionDepthThreshold = on ? 1 : 0.2
      camera.screenSpaceAmbientOcclusionIntensity = on ? 1.4 : 0
    }
    func shadow(_ side: Int, _ count: Int) {
      key.shadowMapSize = CGSize(width: side, height: side)
      key.shadowSampleCount = count
    }
    func sided(_ both: Bool) {
      walk(theatre.body.root) { if $0.name == "skin" { $0.geometry!.firstMaterial!.isDoubleSided = both } }
    }
    func segments(_ less: Bool) {
      walk(theatre.scene.rootNode) { node in
        switch node.geometry {
        case let g as SCNCylinder: g.radialSegmentCount = less ? 32 : 72
        case let g as SCNTube: g.radialSegmentCount = less ? 32 : 72
        case let g as SCNCapsule: (g.radialSegmentCount, g.capSegmentCount) = less ? (20, 8) : (48, 24)
        case let g as SCNTorus: (g.ringSegmentCount, g.pipeSegmentCount) = less ? (36, 12) : (72, 24)
        default: break
        }
      }
    }
    // All the equipment as one thing for each material. It cannot move, so this is only the most there is to win.
    var joined: [(SCNNode, SCNNode)] = []
    func join(_ on: Bool) {
      if on {
        let table = theatre.body.root.parent!
        for node in table.childNodes where node !== theatre.body.root && !node.isHidden {
          let one = node.flattenedClone()
          table.addChildNode(one)
          node.isHidden = true
          joined.append((node, one))
        }
      } else {
        for (node, one) in joined {
          one.removeFromParentNode()
          node.isHidden = false
        }
        joined = []
      }
    }
    let all: [(String, () -> Void, () -> Void)] = [
      ("as it is now", {}, {}),
      (
        "as it was before",
        {
          shade(true)
          shadow(2048, 32)
        },
        {
          shade(false)
          shadow(1024, 16)
        }
      ),
      ("skin on one side", { sided(false) }, { sided(true) }),
    ]
    for (i, move) in moves.enumerated() {
      show(i)
      for _ in 0..<240 { theatre.tick(1 / 60) }
      var (nodes, corners) = (0, 0)
      walk(theatre.scene.rootNode) {
        if let g = $0.geometry, !$0.isHidden {
          nodes += 1
          corners += g.elements.reduce(0) { $0 + $1.primitiveCount }
        }
      }
      say("\(move.name): \(nodes) things, \(corners) triangles, milliseconds on the chip and to ask for it")
      var found = [[(Double, Double)]](repeating: [], count: all.count + 1)
      for _ in 0..<5 {
        for (n, one) in all.enumerated() {
          one.1()
          for _ in 0..<6 { _ = draw(samples) }
          for _ in 0..<14 { found[n].append(draw(samples)) }
          one.2()
        }
      }
      func middle(_ all: [Double]) -> Double { all.sorted()[all.count / 2] }
      for (n, one) in all.enumerated() {
        say("  \(String(format: "%5.2f %5.2f", middle(found[n].map(\.0)), middle(found[n].map(\.1))))  \(one.0)")
      }
    }
    do {
      func took(_ act: () -> Void) -> Double {
        let from = Date()
        act()
        return -from.timeIntervalSinceNow * 1000
      }
      _ = Finish.material
      let read = took {
        for _ in 0..<50 {
          let one = SCNMaterial()
          one.lightingModel = .physicallyBased
          one.shaderModifiers = [.surface: Finish.surface]
          one.setValue(Float(1), forKey: "finish")
        }
      }
      let copied = took {
        for _ in 0..<50 {
          let one = Finish.material
          one.setValue(Float(1), forKey: "finish")
        }
      }
      let (a, b) = (Finish.material, Finish.material)
      a.diffuse.contents = NSColor.red
      a.setValue(Float(3), forKey: "finish")
      say(
        "50 materials: \(String(format: "%.1f", read)) read, \(String(format: "%.1f", copied)) copied. On its own: \(b.diffuse.contents as? NSColor != NSColor.red), \(b.value(forKey: "finish") as? Float ?? 0)"
      )
    }
    // What the tap waits for.
    say("The tap, milliseconds: all of it, of that the equipment, its room, five poses with the body's room, the first picture")
    for round in 0..<2 {
      for (i, move) in moves.enumerated() {
        func took(_ act: () -> Void) -> Double {
          let from = Date()
          act()
          return -from.timeIntervalSinceNow * 1000
        }
        let whole = took { show(i) }
        let first = draw(4).cpu
        var gear: Gear!
        let made = took { gear = Gear(move, kg: move.kg) }
        let holder = theatre.body.root.parent!
        let room = took { _ = gear.outline(in: holder) }
        let body = Body()
        let poses = took {
          for at in [0, 0.25, 0.5, 0.75, 1] as [Float] {
            body.stand(move, at: at)
            _ = body.outline(in: body.root)
          }
        }
        let ink = took { body.paint(["chest": NSColor(srgbRed: 1, green: CGFloat(i) / 9, blue: CGFloat(round), alpha: 1)]) }
        say(
          "  \(move.name): "
            + [whole, made, room, poses, first].map { String(format: "%.1f", $0) }.joined(separator: ", ")
            + ", colours " + String(format: "%.1f", ink))
        for _ in 0..<240 { theatre.tick(1 / 60) }
      }
    }
    // How it looks.
    for (i, move) in moves.enumerated() {
      show(i)
      for _ in 0..<270 { theatre.tick(1 / 60) }
      for (name, on, off) in [
        all[0], all[1], all[2],
      ] {
        on()
        SCNTransaction.flush()
        try save(renderer, .multisampling4X, "\(move.name) \(name)", dark)
        off()
      }
    }
  }
  static func save(
    _ renderer: SCNRenderer, _ smooth: SCNAntialiasingMode, _ name: String, _ dark: Bool
  ) throws {
    let image = renderer.snapshot(
      atTime: 0, with: CGSize(width: 1180, height: 1920), antialiasingMode: smooth)
    let file = (name + (dark ? " dark" : " light")).replacingOccurrences(of: " ", with: "-")
      .replacingOccurrences(of: ",", with: "").lowercased()
    try NSBitmapImageRep(data: image.tiffRepresentation!)!
      .representation(using: .png, properties: [:])!
      .write(to: URL(filePath: "build/bench-\(file).png"))
  }
  /// Whether numbers in a picture come out of the material as they went in.
  static func probe(_ device: MTLDevice, _ say: (String) -> Void) {
    func picture(_ value: UInt8, _ space: CFString, _ bytes: Int) -> CGImage {
      CGImage(
        width: 8, height: 8, bitsPerComponent: 8, bitsPerPixel: 8 * bytes, bytesPerRow: 8 * bytes,
        space: CGColorSpace(name: space)!,
        bitmapInfo: CGBitmapInfo(
          rawValue: (bytes == 1 ? CGImageAlphaInfo.none : .noneSkipLast).rawValue),
        provider: CGDataProvider(data: Data(repeating: value, count: 64 * bytes) as CFData)!,
        decode: nil, shouldInterpolate: true, intent: .defaultIntent)!
    }
    for slot in ["roughness", "metalness", "ambientOcclusion"] {
      for (name, space, bytes) in [
        ("three colours", CGColorSpace.sRGB, 4), ("linear grey", CGColorSpace.linearGray, 1),
      ] {
        var out: [String] = []
        for value in [51, 85, 128, 170, 230] as [UInt8] {
          let scene = SCNScene(), plane = SCNPlane(width: 4, height: 4), material = SCNMaterial()
          material.lightingModel = .physicallyBased
          (material.value(forKey: slot) as! SCNMaterialProperty).contents = picture(value, space, bytes)
          // What it is, as light that nothing else adds to.
          material.shaderModifiers = [
            .fragment: "_output.color = float4(float3(_surface.\(slot)), 1.0);"
          ]
          plane.materials = [material]
          scene.rootNode.addChildNode(SCNNode(geometry: plane))
          let eye = SCNNode()
          eye.camera = SCNCamera()
          eye.position.z = 2
          scene.rootNode.addChildNode(eye)
          let one = SCNRenderer(device: device)
          (one.scene, one.pointOfView) = (scene, eye)
          let image = one.snapshot(
            atTime: 0, with: CGSize(width: 16, height: 16), antialiasingMode: .none)
          let seen = NSBitmapImageRep(data: image.tiffRepresentation!)!.colorAt(x: 8, y: 8)!
            .usingColorSpace(.sRGB)!.redComponent
          let light = seen <= 0.04045 ? seen / 12.92 : pow((seen + 0.055) / 1.055, 2.4)
          out.append(String(format: "%.2f>%.2f", Double(value) / 255, light))
        }
        say("\(slot), \(name): " + out.joined(separator: " "))
      }
    }
  }
}
