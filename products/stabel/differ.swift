// differ <before.png> <after.png>: ends with 1 when a person could see a difference, and 0 when not.
import AppKit

func pixels(_ path: String) -> (width: Int, bytes: [UInt8]) {
  guard let data = FileManager.default.contents(atPath: path),
    let image = NSBitmapImageRep(data: data)?.cgImage
  else {
    print("Cannot read \(path)")
    exit(2)
  }
  var bytes = [UInt8](repeating: 0, count: image.width * image.height * 4)
  bytes.withUnsafeMutableBytes {
    CGContext(
      data: $0.baseAddress, width: image.width, height: image.height, bitsPerComponent: 8,
      bytesPerRow: image.width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
      .draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
  }
  return (image.width, bytes)
}
let before = pixels(CommandLine.arguments[1])
let after = pixels(CommandLine.arguments[2])
guard before.width == after.width, before.bytes.count == after.bytes.count else { exit(1) }
// The status bar belongs to the system: the top 62 points, at three pixels each.
let row = before.width * 4
var (differing, top, bottom) = (0, 0, 0)
for at in stride(from: 186 * row, to: before.bytes.count, by: 4) {
  // Light on the body can differ by a shade. One new digit is some hundred pixels.
  guard (0..<3).contains(where: { abs(Int(before.bytes[at + $0]) - Int(after.bytes[at + $0])) > 12 })
  else { continue }
  if differing == 0 { top = at / row }
  (differing, bottom) = (differing + 1, at / row)
}
print("\(differing) pixels differ, from row \(top) to \(bottom)")
exit(differing > 100 ? 1 : 0)
