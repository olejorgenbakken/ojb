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

extension Renderer {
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
