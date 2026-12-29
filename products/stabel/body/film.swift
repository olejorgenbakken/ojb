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
          .write(to: URL(filePath: "build/close-\(name)-\(isDark ? "dark" : "light").png"))
      }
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
