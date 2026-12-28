// Puts screenshots in Apple's product bezels: frame.swift <bezel.png> <width> <out folder> <screenshot.png>...
import AppKit

let arguments = CommandLine.arguments
let bezel = NSBitmapImageRep(data: try Data(contentsOf: URL(filePath: arguments[1])))!
let width = Int(arguments[2])!
let height = width * bezel.pixelsHigh / bezel.pixelsWide
let scale = CGFloat(width) / CGFloat(bezel.pixelsWide)

for path in arguments.dropFirst(4) {
  let source = URL(filePath: path)
  let screen = NSBitmapImageRep(data: try Data(contentsOf: source))!
  let left = (bezel.pixelsWide - screen.pixelsWide) / 2
  // The opening is the size of the screen. Anything else is the bezel of another model.
  let middle = bezel.pixelsHigh / 2
  guard bezel.colorAt(x: left, y: middle)!.alphaComponent == 0,
    bezel.colorAt(x: left - 1, y: middle)!.alphaComponent > 0
  else { fatalError("\(source.lastPathComponent) does not fit the opening of \(arguments[1])") }

  let canvas = CGContext(
    data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
    space: CGColorSpace(name: CGColorSpace.displayP3)!,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  canvas.interpolationQuality = .high
  canvas.scaleBy(x: scale, y: scale)
  canvas.draw(
    screen.cgImage!,
    in: CGRect(
      x: left, y: (bezel.pixelsHigh - screen.pixelsHigh) / 2,
      width: screen.pixelsWide, height: screen.pixelsHigh))
  canvas.draw(
    bezel.cgImage!, in: CGRect(x: 0, y: 0, width: bezel.pixelsWide, height: bezel.pixelsHigh))

  let name = source.deletingPathExtension().lastPathComponent
  let output = URL(filePath: arguments[3]).appending(path: "\(name).avif")
  let file = CGImageDestinationCreateWithURL(output as CFURL, "public.avif" as CFString, 1, nil)!
  CGImageDestinationAddImage(
    file, canvas.makeImage()!, [kCGImageDestinationLossyCompressionQuality: 0.8] as CFDictionary)
  guard CGImageDestinationFinalize(file) else { fatalError("Could not write \(output.path)") }
}
