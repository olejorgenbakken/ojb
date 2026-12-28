// sheet.swift <out.png> <in.png>...: puts pictures side by side, at most 1500 pixels high.
import AppKit

let paths = CommandLine.arguments.dropFirst().map { URL(filePath: $0) }
let images = try paths.dropFirst().map { NSBitmapImageRep(data: try Data(contentsOf: $0))! }
let gap = 20
let tallest = images.map(\.pixelsHigh).max()!
let scale = min(1, 1500 / Double(tallest))
let sizes = images.map {
  (width: Int(Double($0.pixelsWide) * scale), height: Int(Double($0.pixelsHigh) * scale))
}
let height = sizes.map(\.height).max()!
let sheet = NSBitmapImageRep(
  bitmapDataPlanes: nil, pixelsWide: sizes.map { $0.width + gap }.reduce(-gap, +),
  pixelsHigh: height, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
  colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: sheet)
var x = 0
for (image, size) in zip(images, sizes) {
  image.draw(in: NSRect(x: x, y: height - size.height, width: size.width, height: size.height))
  x += size.width + gap
}
NSGraphicsContext.current!.flushGraphics()
try sheet.representation(using: .png, properties: [:])!.write(to: paths[0])
