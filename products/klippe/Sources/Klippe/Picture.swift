import Driving
import Foundation
import ImageIO
import Metal
import Sky
import UniformTypeIdentifiers
import World

/// Draws one frame without a window: `KlippeMac --picture out.png z=220`. `Scenario` says what can be asked
/// for, and `Preview` draws the same one for comparison. Sizes are in points of two pixels.
@MainActor
func savePicture(_ arguments: ArraySlice<String>) throws {
  let scenario = Scenario(arguments.dropFirst())
  let renderer: Renderer
  do {
    renderer = try Renderer(device: MTLCreateSystemDefaultDevice())
  } catch DrawingError.noMetal4 {
    print("No picture: this machine has no Metal 4")
    return
  }
  try renderer.load(scenario.world.meshes)

  var image: CGImage?
  // Many times, to know how long one takes when nothing waits for a screen.
  let times = 60
  let took = try ContinuousClock().measure {
    image = try renderer.image(of: scenario.frame, width: scenario.width * 2, height: scenario.height * 2, times: times)
  }
  let file = URL(fileURLWithPath: arguments.first ?? "out.png")
  guard let image, let output = CGImageDestinationCreateWithURL(file as CFURL, UTType.png.identifier as CFString, 1, nil)
  else { throw DrawingError.outOfMemory }
  CGImageDestinationAddImage(output, image, nil)
  guard CGImageDestinationFinalize(output) else { throw CocoaError(.fileWriteUnknown) }
  print("\(file.path): \(scenario.summary), \(took / times) for each frame")
}

/// A track to choose, with a sky that words can stand on in this ink.
struct Preview {
  let image: CGImage
  /// For the one that is chosen, which is higher when they lie over each other.
  let large: CGImage
  let ink: Ink
}

extension Renderer {
  /// Tracks to choose from, each seen from above its start. The meshes of the renderer are replaced.
  func previews(of games: [Game], sun: Sun, areHigh: Bool) throws -> [Preview] {
    return try games.map { game in
      var world = World(track: game.track)
      try load(world.meshes)
      let ink = Ink(isNight: world.isNight)
      @MainActor func picture(_ width: Int, _ height: Int) throws -> CGImage {
        let frame = world.frame(game, step: 0, sun: sun, shape: Float(width) / Float(height), shot: .preview)
        return try image(of: frame, width: width, height: height) { ink.prepare(&$0, width: width, height: height) }
      }
      if areHigh {
        let image = try picture(1500, 1800)
        return Preview(image: image, large: image, ink: ink)
      }
      return try Preview(image: picture(1200, 960), large: picture(1200, 1600), ink: ink)
    }
  }

  func image(of frame: Frame, width: Int, height: Int, times: Int = 1, change: (inout [UInt8]) -> Void = { _ in }) throws -> CGImage {
    let descriptor = MTLTextureDescriptor.texture2DDescriptor(
      pixelFormat: Renderer.pixelFormat, width: width, height: height, mipmapped: false)
    descriptor.usage = .renderTarget
    descriptor.storageMode = .shared
    guard let target = device.makeTexture(descriptor: descriptor) else { throw DrawingError.outOfMemory }
    for _ in 0..<times { draw(frame, into: target) }
    var pixels = [UInt8](repeating: 0, count: width * height * 4)
    target.getBytes(&pixels, bytesPerRow: width * 4, from: MTLRegionMake2D(0, 0, width, height), mipmapLevel: 0)
    change(&pixels)
    // Blue, green, red, and one that is not used.
    let order = CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipFirst.rawValue).union(.byteOrder32Little)
    guard let space = CGColorSpace(name: CGColorSpace.sRGB), let data = CGDataProvider(data: Data(pixels) as CFData),
      let image = CGImage(
        width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4, space: space,
        bitmapInfo: order, provider: data, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
    else { throw DrawingError.outOfMemory }
    return image
  }
}
