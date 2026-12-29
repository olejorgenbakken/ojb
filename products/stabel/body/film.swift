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
    func waits(_ row: Int) -> Ring.Figure? {
      moves.indices.contains(row) ? Ring.Figure(move: moves[row], kg: moves[row].kg) : nil
    }
    func show(_ row: Int, ring: Bool) {
      let move = moves[row]
      theatre.show(
        move, still: nil, wear: wear, in: .init(sun: 30, isRising: false, isDark: isDark),
        around: ring ? Ring.Around(next: waits(row + 1), last: waits(row - 1)) : nil)
      theatre.paint(
        Dictionary(
          uniqueKeysWithValues: move.main.map { ($0, brand) } + move.helps.map { ($0, helps) }),
        edge: [], dark: isDark)
    }
    if asks["BLUR"] != nil {
      // The same picture with one thing changed at a time, to find a blur that is seen.
      show(1, ring: true)
      for _ in 0..<240 { theatre.tick(1 / 60) }
      let optics = theatre.camera.camera!
      for (name, stop, keeps) in [
        ("off", 0.0, true), ("a-0.12", 0.12, true), ("b-0.02", 0.02, true),
        ("c-0.004", 0.004, true),
        ("d-0.0008", 0.0008, true), ("e-0.12-own", 0.12, false), ("f-0.02-own", 0.02, false),
        ("g-0.004-own", 0.004, false), ("h-0.0008-own", 0.0008, false),
      ] {
        // A new camera has SceneKit's own lens.
        let used = keeps ? optics : SCNCamera()
        if !keeps {
          (used.zNear, used.zFar) = (3, 400)
          used.fieldOfView = optics.fieldOfView
          used.focusDistance = optics.focusDistance
        }
        used.wantsDepthOfField = stop > 0
        if stop > 0 { used.fStop = CGFloat(stop) }
        theatre.camera.camera = used
        SCNTransaction.flush()
        for again in 0..<2 {
          let image = renderer.snapshot(
            atTime: Double(again), with: size, antialiasingMode: .multisampling4X
          ).cgImage(forProposedRect: nil, context: nil, hints: nil)!
          try NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])!
            .write(to: URL(filePath: "build/blur-\(name).png"))
        }
        print(name, used.fStop, used.focusDistance, used.fieldOfView, used.focalLength)
      }
      return
    }
    if asks["TIME"] != nil {
      try Self.time(theatre, renderer) { show(1, ring: $0) }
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

    for row in moves.indices {
      show(row, ring: isRing)
      for n in 0..<each * rate {
        for _ in 0..<2 { theatre.tick(1 / Double(rate * 2)) }
        SCNTransaction.flush()
        let time = CMTime(value: CMTimeValue(row * each * rate + n), timescale: CMTimeScale(rate))
        let image = renderer.snapshot(
          atTime: time.seconds, with: size, antialiasingMode: .multisampling4X
        ).cgImage(forProposedRect: nil, context: nil, hints: nil)!
        var buffer = try CVMutablePixelBuffer(look)
        buffer.accessUnsafeMutableRawPlaneBytes { planes in
          canvas(planes[0].bytes.baseAddress, wide, high, planes[0].properties.bytesPerRow)
            .draw(image, in: CGRect(origin: .zero, size: size))
        }
        try await frames.append(CVReadOnlyPixelBuffer(buffer), with: time)
        let (column, rest) = n.quotientAndRemainder(dividingBy: rate / 5)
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
  static func time(_ theatre: Theatre, _ renderer: SCNRenderer, _ show: (Bool) -> Void) throws {
    let device = renderer.device!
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
    var lines = ["\(device.name), \(wide) x \(high), milliseconds, the middle one of 60"]
    for bodies in [1, 3, 5] {
      show(bodies > 1)
      for _ in 0..<240 { theatre.tick(1 / 60) }
      if bodies == 5 {
        // Two more like the ones that wait.
        var found: [SCNNode] = []
        theatre.scene.rootNode.enumerateHierarchy { node, _ in
          if let disc = node.geometry as? SCNCylinder, Float(disc.radius) == Ring.wide,
            let statue = node.parent, abs(statue.simdPosition.z) > 1, statue.parent != nil
          {
            found.append(statue)
          }
        }
        for statue in found {
          let more = statue.clone()
          more.simdPosition.x *= 2
          statue.parent!.addChildNode(more)
        }
        lines.append("  copies made: \(found.count)")
      }
      for blur in bodies == 1 ? [false] : [false, true] {
        theatre.camera.camera!.wantsDepthOfField = blur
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
          "\(bodies) bodies, blur \(blur): \(String(format: "%.1f", times[30])), worst \(String(format: "%.1f", times.last!))"
        )
      }
    }
    let text = lines.joined(separator: "\n")
    print(text)
    try text.write(to: URL(filePath: "build/time.txt"), atomically: true, encoding: .utf8)
  }
}
