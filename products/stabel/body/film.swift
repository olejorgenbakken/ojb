import AVFoundation
import AppKit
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

    for (row, move) in moves.enumerated() {
      theatre.show(move, still: nil, wear: wear, in: .init(sun: 30, isRising: false, isDark: false))
      theatre.paint(
        Dictionary(
          uniqueKeysWithValues: move.main.map { ($0, brand) } + move.helps.map { ($0, helps) }),
        edge: [], dark: false)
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
}
