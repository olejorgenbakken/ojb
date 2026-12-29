import Foundation
import ImageIO
import Metal
import UniformTypeIdentifiers

/// Draws one frame without a window: `Sketch --picture out.png z=220`. `Scenario` says what can be asked
/// for, and `Preview` draws the same one for comparison. Sizes are in points of two pixels.
@MainActor
func savePicture(_ arguments: ArraySlice<String>) throws {
  let scenario = Scenario(arguments.dropFirst())
  let renderer: Renderer
  do {
    renderer = try Renderer(device: MTLCreateSystemDefaultDevice())
  } catch SketchError.noMetal4 {
    print("No picture: this machine has no Metal 4")
    return
  }
  try renderer.load(scenario.world.meshes)

  let (width, height) = (scenario.width * 2, scenario.height * 2)
  let descriptor = MTLTextureDescriptor.texture2DDescriptor(
    pixelFormat: Renderer.pixelFormat, width: width, height: height, mipmapped: false)
  descriptor.usage = .renderTarget
  descriptor.storageMode = .shared
  guard let target = renderer.device.makeTexture(descriptor: descriptor)
  else { throw SketchError.outOfMemory }
  // Many times, to know how long one takes when nothing waits for a screen.
  let times = 60
  let took = ContinuousClock().measure {
    for _ in 0..<times { renderer.draw(scenario.frame, into: target) }
  }

  var pixels = [UInt8](repeating: 0, count: width * height * 4)
  target.getBytes(
    &pixels, bytesPerRow: width * 4, from: MTLRegionMake2D(0, 0, width, height), mipmapLevel: 0)
  let file = URL(fileURLWithPath: arguments.first ?? "out.png")
  // Blue, green, red, and one that is not used.
  let order = CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipFirst.rawValue)
    .union(.byteOrder32Little)
  guard let space = CGColorSpace(name: CGColorSpace.sRGB),
    let data = CGDataProvider(data: Data(pixels) as CFData),
    let image = CGImage(
      width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4,
      space: space, bitmapInfo: order, provider: data, decode: nil, shouldInterpolate: false,
      intent: .defaultIntent),
    let output = CGImageDestinationCreateWithURL(
      file as CFURL, UTType.png.identifier as CFString, 1, nil)
  else { throw SketchError.outOfMemory }
  CGImageDestinationAddImage(output, image, nil)
  guard CGImageDestinationFinalize(output) else { throw CocoaError(.fileWriteUnknown) }
  print("\(file.path): \(scenario.summary), \(took / times) for each frame")
}
