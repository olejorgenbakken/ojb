import CoreGraphics
import CoreText
import Driving
import MetalKit
import SwiftUI
import World

/// How one plate is held: where, how it is turned, and what the light does. Sizes are in points, y down.
struct PlatePose: Equatable {
  /// The middle of it, and how wide it is.
  var centre = CGPoint.zero
  var width = 0.0
  /// Around the upright and the level axis, in radians. At half a round the back is seen.
  var yaw = 0.0
  var pitch = 0.0
  /// What the light and the depth follow, from -1 to 1.
  var tilt = SIMD2<Float>.zero
  /// 0 on the wall and 1 open.
  var open = 1.0
  /// How far the bolts are turned, in radians, and where the light on the edge is, or nothing.
  var bolts = 0.0
  var run: Double?
  var isKeyDown = false
  var isNight = false

  /// How much of the hidden pattern is seen. None when it is level.
  fileprivate var pattern: Float { Float(open) * 0.95 * max(0, min(1, (Float(tilt.x * tilt.x + tilt.y * tilt.y).squareRoot() - 0.1) / 0.4)) }
}

/// Draws the number plates: each is seven pictures made once, and one shader that is the same for all of them.
@MainActor
final class PlatePress {
  /// Nothing on a machine without Metal.
  static let shared = try? PlatePress()
  /// Where the ticket is on the back, how it is turned, and its button from the middle of it.
  static let ticket = (at: CGPoint(x: 153.5, y: 70), size: CGSize(width: 72, height: 42), turn: 0.045)
  static let key = CGRect(x: -31.5, y: 1, width: 64, height: 16.5)

  let device: any MTLDevice
  private let queue: any MTLCommandQueue
  private let pipeline: any MTLRenderPipelineState
  private let art: PlateArt
  private static let format = MTLPixelFormat.bgra8Unorm
  private static let space = CGColorSpace(name: CGColorSpace.sRGB)!

  private init() throws {
    guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue(),
      let file = Bundle.klippe.url(forResource: "plates", withExtension: "json")
    else { throw DrawingError.outOfMemory }
    (self.device, self.queue) = (device, queue)
    art = try JSONDecoder().decode(PlateArt.self, from: Data(contentsOf: file))
    let library = try device.makeLibrary(source: shader, options: nil)
    let drawing = MTLRenderPipelineDescriptor()
    drawing.vertexFunction = library.makeFunction(name: "plateVertex")
    drawing.fragmentFunction = library.makeFunction(name: "plateFragment")
    let colour = drawing.colorAttachments[0]!
    colour.pixelFormat = Self.format
    colour.isBlendingEnabled = true
    (colour.sourceRGBBlendFactor, colour.sourceAlphaBlendFactor) = (.one, .one)
    (colour.destinationRGBBlendFactor, colour.destinationAlphaBlendFactor) = (.oneMinusSourceAlpha, .oneMinusSourceAlpha)
    pipeline = try device.makeRenderPipelineState(descriptor: drawing)
  }

  // MARK: One plate

  /// What is seen of an achievement, and all that is drawn once for it.
  struct Pressed {
    enum Side { case front, hidden, empty }
    let side: Side
    fileprivate var plate: Plate
    fileprivate let layers: [any MTLTexture]
  }

  /// `scale` is how many pixels there are for each of the 200 units it is wide.
  func press(_ achievement: Achievement, _ find: Wall.Find?, scale: Double) -> Pressed? {
    let side: Pressed.Side = find != nil ? .front : achievement.fact.before == .hidden ? .hidden : .empty
    let layers = art.layers(of: achievement, in: find?.place)
    var plate = Plate()
    plate.alloy = Float(achievement.fact.rarity.rawValue - 1)
    plate.seed = Float((Double(Achievement.allCases.firstIndex(of: achievement)!) * 0.37).truncatingRemainder(dividingBy: 1))
    (plate.sky0, plate.sky1, plate.deep) = (Self.colour(layers.sky[0]), Self.colour(layers.sky[1]), Self.colour(layers.deep))
    plate.sun = SIMD2<Float>(layers.sun)
    plate.biome = Float(find?.place.flatMap { place in [.canyon, .desert, .forest, .peaks, .sea, .roofs].firstIndex(of: place) } ?? 0)
    plate.dirt = Self.colour(Self.dirt(of: find?.place))
    plate.rain = find?.isWet == true ? 1 : 0
    plate.tab = -12
    let (ticket, key) = (Self.ticket, Self.key)
    plate.key = SIMD4<Float>(
      Float(ticket.at.x + key.midX - key.midY * ticket.turn), Float(ticket.at.y + key.midY + key.midX * ticket.turn), Float(key.width), Float(key.height))
    plate.keyTurn = Float(ticket.turn)

    func picture(_ draw: (CGContext) -> Void) -> (any MTLTexture)? {
      texture(width: 232, height: 134, scale: scale) { context in
        context.translateBy(x: 16, y: 16)
        draw(context)
      }
    }
    let blank = texture(width: 1, height: 1, scale: 1) { _ in }
    let isFront = side == .front
    let word = isFront ? find?.place?.title : nil
    if let word { plate.tab = Float(Lettering(word, size: 8.8).width / 2 + 8) }
    let all = [
      isFront ? picture { Self.fill($0, layers.far, of: layers) } : blank,
      isFront ? picture { Self.fill($0, layers.mid, of: layers) } : blank,
      isFront ? picture { Self.front($0, of: layers) } : blank,
      isFront ? picture { Self.fill($0, layers.hero, of: layers) } : blank,
      side == .hidden ? blank : texture(width: 200, height: 70, scale: scale * 1.2) { Self.words($0, achievement.title, word, scale: scale * 1.2) },
      isFront ? texture(width: 200, height: 100, scale: scale * 1.2) { self.sticker($0, find) } : blank,
      isFront && find?.day == nil ? texture(width: 200, height: 100, scale: 2) { Self.clean($0) } : blank,
    ].compactMap(\.self)
    guard all.count == 7, let commands = queue.makeCommandBuffer(), let blit = commands.makeBlitCommandEncoder() else { return nil }
    for one in all where one.mipmapLevelCount > 1 { blit.generateMipmaps(for: one) }
    blit.endEncoding()
    commands.commit()
    return Pressed(side: side, plate: plate, layers: all)
  }

  // MARK: Drawing it

  /// On something that can be seen through, which is as large as `size` in points.
  private func draw(_ pressed: Pressed, _ pose: PlatePose, size: CGSize, into target: any MTLTexture, with commands: any MTLCommandBuffer) {
    let pass = MTLRenderPassDescriptor()
    pass.colorAttachments[0].texture = target
    (pass.colorAttachments[0].loadAction, pass.colorAttachments[0].storeAction) = (.clear, .store)
    pass.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
    guard let encoder = commands.makeRenderCommandEncoder(descriptor: pass) else { return }
    encoder.setRenderPipelineState(pipeline)
    for (index, layer) in pressed.layers.enumerated() { encoder.setFragmentTexture(layer, index: index) }

    var plate = pressed.plate
    let isHidden = pressed.side == .hidden
    (plate.tilt, plate.night, plate.pattern) = (pose.tilt, pose.isNight ? 1 : 0, pose.pattern)
    (plate.bolts, plate.run, plate.press) = (Float(pose.bolts), Float(pose.run ?? -1), pose.isKeyDown ? 1 : 0)
    plate.ink = Self.colour(pose.open > 0.5 || pose.isNight ? Brand.paleStone : Brand.deepWater)
    func draw(_ side: Float, at depth: Double, open: Double, isMirrored: Bool = false, down: Double = 0) {
      (plate.side, plate.open) = (side, Float(open))
      plate.place = Self.place(pose, depth: depth, size: size)
      if isMirrored { plate.place.columns.0 *= -1 }
      plate.place.columns.3.y -= Float(down * 2 / size.height)
      encoder.setVertexBytes(&plate, length: MemoryLayout<Plate>.stride, index: 0)
      encoder.setFragmentBytes(&plate, length: MemoryLayout<Plate>.stride, index: 0)
      encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
    }
    // Its shadow falls further down the more it comes out. An empty frame has none.
    if pressed.side != .empty { draw(5, at: 0, open: pose.open, down: (2.2 + 10.8 * pose.open) / 100 * pose.width) }
    let open = isHidden ? 0 : pose.open
    let isBack = cos(pose.yaw) * cos(pose.pitch) < 0
    let isOut = pose.open > 0.02
    if isOut {
      for step in 0...8 { draw(pressed.side == .empty ? 4.2 : 4, at: (Double(step) / 8 - 0.5) * (isBack ? -0.05 : 0.05), open: open) }
    }
    if isBack {
      // Seen from behind it is turned around, so that the words on it can be read.
      plate.tilt.x *= -1
      draw(3, at: -0.026, open: open, isMirrored: true)
    } else {
      draw(isHidden ? 1 : pressed.side == .empty ? 2 : 0, at: isOut ? 0.026 : 0, open: open)
    }
    encoder.endEncoding()
  }

  /// Straight to the screen, in a view that is as large as `size`.
  func draw(_ pressed: Pressed, _ pose: PlatePose, in view: MTKView) {
    guard let drawable = view.currentDrawable, let commands = queue.makeCommandBuffer() else { return }
    draw(pressed, pose, size: view.bounds.size, into: drawable.texture, with: commands)
    commands.present(drawable)
    commands.commit()
  }

  /// How high the picture on the wall is for its width, with room for the shadow.
  static let wallShape = 0.55

  /// One that hangs on the wall, `width` points wide. Nothing is drawn again while the wall is still.
  func picture(of achievement: Achievement, _ find: Wall.Find?, width: Double, scale: Double, isNight: Bool) -> CGImage? {
    let size = CGSize(width: width, height: width * Self.wallShape)
    let (wide, high) = (Int((size.width * scale).rounded()), Int((size.height * scale).rounded()))
    guard wide > 0, high > 0, let pressed = press(achievement, find, scale: max(1.5, width * scale / 200)) else { return nil }
    let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: Self.format, width: wide, height: high, mipmapped: false)
    (descriptor.usage, descriptor.storageMode) = (.renderTarget, .shared)
    guard let target = device.makeTexture(descriptor: descriptor), let commands = queue.makeCommandBuffer() else { return nil }
    draw(pressed, Self.hanging(achievement, in: CGRect(origin: .zero, size: size), isNight: isNight), size: size, into: target, with: commands)
    commands.commit()
    commands.waitUntilCompleted()
    var pixels = [UInt8](repeating: 0, count: wide * high * 4)
    target.getBytes(&pixels, bytesPerRow: wide * 4, from: MTLRegionMake2D(0, 0, wide, high), mipmapLevel: 0)
    let order = CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedFirst.rawValue).union(.byteOrder32Little)
    guard let data = CGDataProvider(data: Data(pixels) as CFData) else { return nil }
    return CGImage(
      width: wide, height: high, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: wide * 4, space: Self.space, bitmapInfo: order, provider: data,
      decode: nil, shouldInterpolate: true, intent: .defaultIntent)
  }

  /// As it hangs in its place on the wall. No two catch the light in the same way.
  static func hanging(_ achievement: Achievement, in place: CGRect, isNight: Bool) -> PlatePose {
    let index = Double(Achievement.allCases.firstIndex(of: achievement)!)
    var pose = PlatePose(centre: CGPoint(x: place.midX, y: place.minY + 0.263 * place.width), width: 0.955 * place.width, open: 0, isNight: isNight)
    pose.tilt = SIMD2(Float(0.12 * sin(index * 2.1)), Float(0.1 * cos(index * 1.3)))
    return pose
  }

  /// From the plate, where half of its width is 1, to the view. The eye is 5.2 of them away, straight in front of the middle.
  private static func place(_ pose: PlatePose, depth: Double, size: CGSize) -> simd_float4x4 {
    let (cy, sy, cx, sx) = (cos(pose.yaw), sin(pose.yaw), cos(pose.pitch), sin(pose.pitch))
    let half = pose.width / 2
    let aside = SIMD2(pose.centre.x - size.width / 2, size.height / 2 - pose.centre.y)
    func seen(_ way: SIMD3<Double>, isPlace: Bool = false) -> SIMD4<Float> {
      let away = (isPlace ? 1 : 0) - way.z / 5.2
      let at = (SIMD2(way.x, way.y) * half + aside * away) * 2 / SIMD2(size.width, size.height)
      return SIMD4(Float(at.x), Float(at.y), 0, Float(away))
    }
    return simd_float4x4(seen([cy, 0, -sy]), seen([sy * sx, cx, cy * sx]), [0, 0, 1, 0], seen(SIMD3(sy * cx, -sx, cy * cx) * depth, isPlace: true))
  }

  // MARK: The pictures it is made of

  private func texture(width: Double, height: Double, scale: Double, _ draw: (CGContext) -> Void) -> (any MTLTexture)? {
    let (wide, high) = (max(1, Int(width * scale)), max(1, Int(height * scale)))
    let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: wide, height: high, mipmapped: wide > 1)
    guard let texture = device.makeTexture(descriptor: descriptor),
      let context = CGContext(
        data: nil, width: wide, height: high, bitsPerComponent: 8, bytesPerRow: wide * 4, space: Self.space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    else { return nil }
    // Down is down, as in the data.
    context.translateBy(x: 0, y: Double(high))
    context.scaleBy(x: Double(wide) / width, y: -Double(high) / height)
    draw(context)
    guard let pixels = context.data else { return nil }
    texture.replace(region: MTLRegionMake2D(0, 0, wide, high), mipmapLevel: 0, withBytes: pixels, bytesPerRow: wide * 4)
    return texture
  }

  private static func colour(_ hex: UInt32) -> SIMD4<Float> {
    SIMD4(Float(hex >> 16 & 255), Float(hex >> 8 & 255), Float(hex & 255), 255) / 255
  }
  private static func paint(_ hex: UInt32, _ opacity: Double = 1) -> CGColor {
    let one = colour(hex)
    return CGColor(srgbRed: CGFloat(one.x), green: CGFloat(one.y), blue: CGFloat(one.z), alpha: opacity)
  }

  private static func path(_ steps: [PlateArt.Step]) -> CGPath {
    func point(_ at: SIMD2<Double>) -> CGPoint { CGPoint(x: at.x, y: at.y) }
    let path = CGMutablePath()
    for step in steps {
      switch step {
      case .move(let to): path.move(to: point(to))
      case .line(let to): path.addLine(to: point(to))
      case .bend(let by, let to): path.addQuadCurve(to: point(to), control: point(by))
      case .curve(let one, let two, let to): path.addCurve(to: point(to), control1: point(one), control2: point(two))
      case .close: path.closeSubpath()
      }
    }
    return path
  }

  private static func fill(_ context: CGContext, _ shapes: [PlateArt.Shape], of layers: PlateArt.Layers) {
    context.setMiterLimit(6)
    for shape in shapes {
      let path = path(shape.path)
      context.saveGState()
      if let opening = shape.opening {
        context.addPath(Self.path(opening))
        context.clip(using: .evenOdd)
      }
      if let colour = layers.fill(shape) {
        context.setFillColor(paint(colour, shape.opacity ?? 1))
        context.addPath(path)
        context.fillPath()
      }
      if let colour = layers.line(shape) {
        context.setStrokeColor(paint(colour, shape.opacity ?? 1))
        context.setLineWidth(shape.width ?? 1)
        if let dash = shape.dash { context.setLineDash(phase: 0, lengths: dash.map { CGFloat($0) }) }
        context.addPath(path)
        context.strokePath()
      }
      context.restoreGState()
    }
  }

  /// The ground, or a road that goes down into the dark.
  private static func front(_ context: CGContext, of layers: PlateArt.Layers) {
    if layers.isRoad {
      context.setFillColor(paint(layers.deep))
      context.fill(CGRect(x: -16, y: 66, width: 232, height: 52))
    }
    fill(context, layers.front, of: layers)
    guard layers.isRoad else { return }
    let stops = [paint(layers.deep, 0), paint(layers.deep, 0.85), paint(layers.deep)] as CFArray
    guard let dark = CGGradient(colorsSpace: space, colors: stops, locations: [0, 0.35, 1]) else { return }
    context.clip(to: CGRect(x: -16, y: 70, width: 232, height: 50))
    context.drawLinearGradient(dark, start: CGPoint(x: 0, y: 70), end: CGPoint(x: 0, y: 120), options: [])
  }

  /// The name from 0 to 34 and the place from 52 to 68. Red is its soft edge, green the letters and blue the print around them.
  private static func words(_ context: CGContext, _ name: String, _ place: String?, scale: Double) {
    context.setFillColor(CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: 200, height: 70))
    context.setBlendMode(.plusLighter)
    let letters = Lettering(name, size: 25, apart: name.count < 6 ? 1.5 : 0.4)
    let written = letters.path(at: CGPoint(x: 100, y: 21.5), .centre)
    let (red, green, blue) = (
      CGColor(srgbRed: 1, green: 0, blue: 0, alpha: 1), CGColor(srgbRed: 0, green: 1, blue: 0, alpha: 1), CGColor(srgbRed: 0, green: 0, blue: 1, alpha: 1))
    context.saveGState()
    // Written outside the picture, so that only its shadow is in it.
    context.setShadow(offset: CGSize(width: 200 * scale, height: 0), blur: 1.1 * scale, color: red)
    context.translateBy(x: -200, y: 0)
    context.setFillColor(red)
    context.addPath(written)
    context.fillPath()
    context.restoreGState()
    context.setFillColor(green)
    context.addPath(written)
    if let place { context.addPath(Lettering(place, size: 8.8).path(at: CGPoint(x: 100, y: 63), .centre)) }
    context.fillPath()
    context.setFillColor(blue)
    context.addPath(written.copy(strokingWithWidth: 4.4, lineCap: .round, lineJoin: .round, miterLimit: 6))
    context.fillPath()
    context.addPath(written)
    context.fillPath()
  }

  // MARK: The back

  private static let paper: UInt32 = 0xF2D59C
  private static let sticker = (at: CGPoint(x: 31, y: 70), radius: 21.0, turn: -0.12)

  /// What is thrown up on it from below, in each place.
  private static func dirt(of place: Biome?) -> UInt32 {
    switch place {
    case .canyon: 0xA34E38
    case .desert: 0xD2A05C
    case .forest: 0x4C3B28
    case .peaks: 0xEEF3F6
    case .sea: 0xE4E6DC
    case .roofs: 0x37323E
    case .sky: 0xE6DCE6
    case .mine: 0x3A2C2A
    case .nightCity: 0x2A2836
    case .moon: 0x7C7A82
    case .harbour: 0x3A3638
    case .beach: 0xD2B07C
    case .fjord: 0x4C5A48
    case .swamp: 0x3E3A28
    case .ruins: 0x5A4A34
    case nil: 0x6E6470
    }
  }

  /// It was torn off a roll, so one of its short sides has teeth.
  private static let ticketShape: CGPath = {
    let (path, wide, high) = (CGMutablePath(), ticket.size.width / 2, ticket.size.height / 2)
    path.move(to: CGPoint(x: -wide, y: -high))
    path.addLine(to: CGPoint(x: wide, y: -high))
    path.addLine(to: CGPoint(x: wide, y: high))
    path.addLine(to: CGPoint(x: -wide, y: high))
    for tooth in 0..<10 { path.addLine(to: CGPoint(x: -wide + (tooth.isMultiple(of: 2) ? 2 : 0), y: high - (Double(tooth) + 0.5) * ticket.size.height / 10)) }
    path.closeSubpath()
    return path
  }()

  private static func onTicket(_ context: CGContext, _ draw: () -> Void) {
    context.saveGState()
    context.translateBy(x: ticket.at.x, y: ticket.at.y)
    context.rotate(by: ticket.turn)
    draw()
    context.restoreGState()
  }

  private static func tape(_ context: CGContext) {
    context.saveGState()
    context.translateBy(x: ticket.size.width / 2 - 3, y: 1 - ticket.size.height / 2)
    context.rotate(by: 0.7)
    context.setFillColor(paint(0xF7EFD6, 0.66))
    let right = (0...6).map { CGPoint(x: 13.0 + Double($0 % 2), y: -4.5 + Double($0) * 1.5) }
    context.addLines(between: right + right.reversed().map { CGPoint(x: -$0.x, y: $0.y) })
    context.fillPath()
    context.restoreGState()
  }

  /// The metal is still clean where they sat, on one that was found before the day was saved.
  private static func clean(_ context: CGContext) {
    context.setFillColor(CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: 200, height: 100))
    context.setShadow(offset: .zero, blur: 2.8, color: CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1))
    context.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1))
    context.fillEllipse(in: CGRect(x: sticker.at.x - sticker.radius, y: sticker.at.y - sticker.radius, width: 2 * sticker.radius, height: 2 * sticker.radius))
    onTicket(context) {
      context.addPath(ticketShape)
      context.fillPath()
    }
  }

  /// A sticker from the place, with the month punched out as when a plate is made valid, and the ticket from the track.
  private func sticker(_ context: CGContext, _ find: Wall.Find?) {
    guard let find, let place = find.place, let day = find.day, let track = find.track else {
      // What is left is the tape, with a corner of the ticket under it.
      let corner = [(0, 0), (-19, 0), (-16, 2.5), (-15.5, 5), (-11, 6.5), (-10, 10), (-5, 11), (-3, 15), (0, 16.5)]
      return Self.onTicket(context) {
        context.setFillColor(Self.paint(Self.paper))
        context.addLines(between: corner.map { CGPoint(x: Self.ticket.size.width / 2 + $0.0, y: $0.1 - Self.ticket.size.height / 2) })
        context.fillPath()
        Self.tape(context)
      }
    }
    let (sticker, ticket, deep) = (Self.sticker, Self.ticket, Self.paint(Brand.deepWater))
    func disc(_ radius: Double, _ x: Double = 0, _ y: Double = 0) -> CGRect { CGRect(x: x - radius, y: y - radius, width: 2 * radius, height: 2 * radius) }

    context.saveGState()
    context.translateBy(x: sticker.at.x, y: sticker.at.y)
    context.rotate(by: sticker.turn)
    context.scaleBy(x: sticker.radius / 31, y: sticker.radius / 31)
    context.setFillColor(Self.paint(0xF7EFE2))
    context.fillEllipse(in: disc(31))
    context.saveGState()
    context.scaleBy(x: 0.53, y: 0.53)
    context.translateBy(x: -100, y: -45)
    context.addEllipse(in: disc(41, 100, 45))
    context.clip()
    let layers = art.layers(of: place)
    if let sky = CGGradient(colorsSpace: Self.space, colors: layers.sky.map { Self.paint($0) } as CFArray, locations: nil) {
      context.drawLinearGradient(sky, start: CGPoint(x: 0, y: -16), end: CGPoint(x: 0, y: 118), options: [])
    }
    Self.fill(context, layers.far + layers.mid + layers.front, of: layers)
    context.restoreGState()
    context.setStrokeColor(deep)
    context.setLineWidth(1.2)
    context.strokeEllipse(in: disc(21.7))
    context.setLineWidth(0.8)
    context.strokeEllipse(in: disc(30))
    let month = Calendar(identifier: .gregorian).component(.month, from: day)
    context.setFillColor(deep)
    for number in 1...12 where number != month {
      context.saveGState()
      context.rotate(by: Double(number - 1) * .pi / 6)
      context.addPath(Lettering("\(number)", size: 6.2, isDisplay: false).path(at: CGPoint(x: 0, y: -23.5), .centre))
      context.fillPath()
      context.restoreGState()
    }
    let name = Lettering(place.title, size: 12.5, within: 39).path(at: CGPoint(x: 0, y: 14), .centre)
    context.addPath(name.copy(strokingWithWidth: 4, lineCap: .round, lineJoin: .round, miterLimit: 6))
    context.fillPath()
    context.setFillColor(Self.paint(0xF7EFE2))
    context.addPath(name)
    context.fillPath()
    context.rotate(by: Double(month - 1) * .pi / 6)
    context.setBlendMode(.clear)
    context.fillEllipse(in: disc(3.7, 0, -25.7))
    context.restoreGState()

    Self.onTicket(context) {
      let left = 5 - ticket.size.width / 2, top = -ticket.size.height / 2
      context.setFillColor(Self.paint(Self.paper))
      context.addPath(Self.ticketShape)
      context.fillPath()
      context.setFillColor(Self.paint(0x17101F))
      context.addPath(Lettering("Track \(find.ofAll(track))", size: 8.4).path(at: CGPoint(x: left, y: top + 10.5), .left))
      context.addPath(Lettering(day.asWritten, size: 6.6, isDisplay: false).path(at: CGPoint(x: left, y: top + 18.8), .left))
      context.fillPath()
      if let code = find.code { Self.button(context, code) }
      Self.tape(context)
    }
  }

  /// The code of the run is a key that is raised, with the arrow for what starts again.
  private static func button(_ context: CGContext, _ code: String) {
    func round(_ place: CGRect, _ colour: UInt32) {
      context.setFillColor(paint(colour))
      context.addPath(CGPath(roundedRect: place, cornerWidth: 5, cornerHeight: 5, transform: nil))
      context.fillPath()
    }
    round(key.offsetBy(dx: 0, dy: 1.8), 0xB98F4E)
    round(key, Brand.deepWater)
    let pale = paint(Brand.paleStone)
    context.setFillColor(pale)
    context.setStrokeColor(pale)
    context.addPath(Lettering(code, size: 9.5, isDisplay: false, apart: 0.6, within: key.width - 23).path(at: CGPoint(x: key.minX + 5, y: key.midY + 3.3), .left))
    context.fillPath()
    let middle = CGPoint(x: key.maxX - 10, y: key.midY)
    context.setLineWidth(1.6)
    context.setLineCap(.round)
    let ring = (0...24).map { step in
      let angle = -0.2 + Double(step) / 24 * (1.62 * .pi + 0.2)
      return CGPoint(x: middle.x + 4 * cos(angle), y: middle.y + 4 * sin(angle))
    }
    context.addLines(between: ring)
    context.strokePath()
    context.addLines(between: [(0.6, -7), (0.6, -1), (5.2, -4.2)].map { CGPoint(x: middle.x + $0.0, y: middle.y + $0.1) })
    context.fillPath()
  }
}

extension Wall.Find {
  /// A run is eight tracks. After them there is no last one.
  func ofAll(_ track: Int) -> String { track > Run.tracks ? "\(track)" : "\(track) of \(Run.tracks)" }
}

extension Date {
  /// As on the ticket: 14 January 2027. The language of the game is English everywhere.
  var asWritten: String { formatted(.dateTime.day().month(.wide).year().locale(Locale(identifier: "en_GB"))) }
}

/// Words as shapes, which are drawn upright where down is down.
private struct Lettering {
  enum Side { case left, centre }
  private let line: CTLine
  let width: Double

  init(_ text: String, size: Double, isDisplay: Bool = true, apart: Double = 0, within most: Double = .infinity) {
    func made(_ size: Double) -> (CTLine, Double) {
      // 700 for the text, which is only as large as on a real ticket.
      let look: [CFString: Any] =
        isDisplay ? [kCTFontNameAttribute: "DelaGothicOne-Regular"] : [kCTFontFamilyNameAttribute: "Instrument Sans", kCTFontVariationAttribute: [0x7767_6874: 700]]
      let font = CTFontCreateWithFontDescriptor(CTFontDescriptorCreateWithAttributes(look as CFDictionary), size, nil)
      let words = NSAttributedString(string: text, attributes: [
        NSAttributedString.Key(kCTFontAttributeName as String): font, NSAttributedString.Key(kCTKernAttributeName as String): apart,
      ])
      let line = CTLineCreateWithAttributedString(words)
      return (line, CTLineGetTypographicBounds(line, nil, nil, nil))
    }
    let first = made(size)
    (line, width) = first.1 > most ? made(size * most / first.1) : first
  }

  func path(at place: CGPoint, _ side: Side) -> CGPath {
    let all = CGMutablePath()
    let start = place.x - (side == .centre ? width / 2 : 0)
    for run in CTLineGetGlyphRuns(line) as! [CTRun] {
      let count = CTRunGetGlyphCount(run)
      var (glyphs, places) = ([CGGlyph](repeating: 0, count: count), [CGPoint](repeating: .zero, count: count))
      CTRunGetGlyphs(run, CFRange(location: 0, length: 0), &glyphs)
      CTRunGetPositions(run, CFRange(location: 0, length: 0), &places)
      let attributes = CTRunGetAttributes(run) as NSDictionary
      let font = attributes[kCTFontAttributeName as String] as! CTFont
      for (glyph, at) in zip(glyphs, places) {
        guard let shape = CTFontCreatePathForGlyph(font, glyph, nil) else { continue }
        all.addPath(shape, transform: CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: start + at.x, ty: place.y - at.y))
      }
    }
    return all
  }
}

/// As `Plate` in the shader, in the same order.
private struct Plate {
  var place = matrix_identity_float4x4
  var sky0 = SIMD4<Float>.zero, sky1 = SIMD4<Float>.zero, deep = SIMD4<Float>.zero, ink = SIMD4<Float>.zero, dirt = SIMD4<Float>.zero
  var key = SIMD4<Float>.zero
  var tilt = SIMD2<Float>.zero, sun = SIMD2<Float>.zero
  var alloy: Float = 0, side: Float = 0, open: Float = 0, night: Float = 0
  var pattern: Float = 0, biome: Float = 0, run: Float = -1, tab: Float = 0
  var bolts: Float = 0, seed: Float = 0, rain: Float = 0, press: Float = 0
  var keyTurn: Float = 0, unused0: Float = 0, unused1: Float = 0, unused2: Float = 0
}

private let shader = """
  #include <metal_stdlib>
  using namespace metal;

  // One number plate, for each point of it. `p` is in the units of the plate, 200 by 100, y down. The same for all of them, on the wall and
  // open. The three metals are the ones the signs have, as they are seen on the wall of a garage.
  struct Plate {
    float4x4 place;
    float4 sky0, sky1, deep, ink, dirt;
    // The button on the ticket: its middle, and how large it is.
    float4 key;
    // What the light and the depth follow, from -1 to 1, and where the light in the sky comes from.
    float2 tilt, sun;
    // 0 painted, 1 bronze, 2 silver, 3 gold.
    float alloy;
    // 0 the front, 1 hidden, 2 not found, 3 the back, 4 its side, 4.2 the side of one that is not found, 5 its shadow.
    float side;
    // 0 on the wall and 1 open, and 1 at night.
    float open, night;
    // How much of the hidden pattern is seen, which of the six it is, where the light on the edge is, and half the width of the tab.
    float pattern, biome, run, tab;
    // How far the bolts are turned, a number of its own, whether it rained, and whether the button is pressed.
    float bolts, seed, rain, press;
    float keyTurn, unused0, unused1, unused2;

    float2 unit(float2 p) const { return (p + 16.0f) / float2(232, 134); }

    // Round for painted and bronze, cut for silver and gold.
    float outer(float2 p) const {
      float2 a = abs(p - float2(100, 50)), h = float2(100, 50);
      if (alloy < 1.5) {
        float r = alloy < 0.5 ? 8.0 : 12.0;
        float2 k = a - h + r;
        return length(max(k, float2(0.0))) + min(max(k.x, k.y), 0.0f) - r;
      }
      return max(max(a.x - h.x, a.y - h.y), (a.x + a.y - (h.x + h.y - 13)) * 0.7071f);
    }
    float wide() const { return alloy < 0.5 ? 5.0 : 6.4; }
    // What the place stands on is a part of the frame when the plate is open.
    float onTab(float2 p) const {
      float b = mix(-4.0f, 15.6f, open), s = alloy < 1.5 ? 0.3 : 0.62, x = abs(p.x - 100);
      return max(x + (p.y - b) * s - tab + 3, p.y - b);
    }
    float inner(float2 p) const {
      float i;
      if (alloy < 1.5) {
        i = outer(p) + wide();
      } else {
        float2 a = abs(p - float2(100, 50)), h = float2(100, 50) - wide();
        i = max(max(a.x - h.x, a.y - h.y), (a.x + a.y - (h.x + h.y - 9)) * 0.7071f);
      }
      return max(i, -onTab(p));
    }
    float height(float2 p) const {
      float o = -outer(p), i = inner(p);
      if (alloy < 0.5) return min(smoothstep(0.0f, 1.6f, o), smoothstep(0.0f, 1.2f, i)) * 0.7f;
      if (alloy < 1.5) return min(sqrt(clamp(o / 3.4f, 0.0f, 1.0f)), sqrt(clamp(i / 2.6f, 0.0f, 1.0f))) * 2;
      if (alloy < 2.5) return min(clamp(o / 2.2f, 0.0f, 1.0f), clamp(i / 1.8f, 0.0f, 1.0f)) * 1.7f;
      float h = min(clamp(o / 1.5f, 0.0f, 1.0f), clamp(i / 1.4f, 0.0f, 1.0f)) * 1.8f;
      return h - 1.5f * smoothstep(1.9f, 2.5f, o) * (1 - smoothstep(3.1f, 3.7f, o));
    }

    static float3 hex(int c) { return float3(float((c >> 16) & 255), float((c >> 8) & 255), float(c & 255)) / 255.0f; }
    static float3 steps(float v, float3 a, float3 b, float3 c, float3 d) {
      return v < 0.33f ? mix(a, b, v / 0.33f) : v < 0.7f ? mix(b, c, (v - 0.33f) / 0.37f) : mix(c, d, (v - 0.7f) / 0.3f);
    }
    // From the darkest to the lightest of it.
    float3 ramp(float v) const {
      v = clamp(v, 0.0f, 1.2f);
      if (alloy < 0.5) return steps(v, hex(0x8C7C8E), hex(0xC9B8B0), hex(0xF3E7D6), hex(0xFFFAF0));
      if (alloy < 1.5) return steps(v, hex(0x5A2C18), hex(0xA9613A), hex(0xE3A077), hex(0xFFE0C4));
      if (alloy < 2.5) return steps(v, hex(0x474C58), hex(0x8E95A1), hex(0xCBD0D8), hex(0xFFFFFF));
      return steps(v, hex(0x6A4608), hex(0xBC8A1E), hex(0xEEC84C), hex(0xFFF6C4));
    }
    // The back of a painted one is tin.
    float3 bare(float v) const {
      return alloy > 0.5 ? ramp(v) : steps(clamp(v, 0.0f, 1.1f), hex(0x55525F), hex(0x96929D), hex(0xC9C5CC), hex(0xFAF7F8));
    }
    // What a side of metal sees: the ground, a line of light at the edge of the sky, the sky and the sun.
    float shine(float3 n) const {
      float3 r = reflect(float3(0, 0, -1), n);
      float y = r.y + tilt.y * 0.55f, x = r.x + tilt.x * 0.7f;
      float polish = alloy < 0.5 ? 0.2 : alloy < 1.5 ? 0.5 : alloy < 2.5 ? 0.75 : 0.9;
      float s = mix(0.34f, 0.62f, smoothstep(-0.5f, 0.6f, y)) + 0.22f * n.y + 0.05f;
      float line = (y - 0.12f + 0.25f * x) / (0.42f - 0.26f * polish);
      s += polish * 0.55f * exp(-line * line);
      float3 lamp = normalize(float3(-0.42f + tilt.x * 0.8f, 0.62f - tilt.y * 0.5f, 0.66f));
      return s + polish * 0.8f * pow(max(0.0f, dot(lamp, r)), mix(8.0f, 30.0f, polish));
    }

    // The picture is a little larger on the wall.
    float2 art(float2 p) const { return float2((p.x - 100) / mix(1.06f, 0.98f, open) + 100, (p.y - mix(68.0f, 67.0f, open)) / mix(1.06f, 0.98f, open) + 57); }

    static float hash(float n) { return fract(sin(n * 127.1f) * 43758.5453f); }
    static float hash2(float2 v) { return fract(sin(dot(v, float2(127.1f, 311.7f))) * 43758.5453f); }
    static float noise(float2 v) {
      float2 i = floor(v), f = fract(v);
      f = f * f * (3.0f - 2.0f * f);
      return mix(mix(hash2(i), hash2(i + float2(1, 0)), f.x), mix(hash2(i + float2(0, 1)), hash2(i + float2(1, 1)), f.x), f.y);
    }
    static float noise1(float x) {
      float i = floor(x), f = fract(x);
      return mix(hash(i), hash(i + 1), f * f * (3 - 2 * f));
    }
    static float soft(float2 v) {
      float a = 0, share[4] = {0.5, 0.27, 0.15, 0.08};
      for (int i = 0; i < 4; i++) {
        a += noise(v) * share[i];
        v = float2(0.8f * v.x - 0.6f * v.y, 0.6f * v.x + 0.8f * v.y) * 2.02f + float(7 - 4 * i);
      }
      return a;
    }
    // Drops of dirt that dried where they hit.
    static float drops(float2 v, float have) {
      float2 c = floor(v), f = fract(v);
      float b = 0;
      for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
        float2 o = float2(x, y), q = c + o;
        if (hash2(q + 3.7f) > have) continue;
        float2 d = f - o - float2(hash2(q), hash2(q + 9.1f));
        float r = 0.10f + 0.26f * hash2(q + 5.3f);
        d.x *= 1 + 0.5f * hash2(q + 2.0f);
        b = max(b, smoothstep(r, r * 0.55f, length(d)));
      }
      return b;
    }

    static float line(float x, float w) {
      float f = abs(fract(x) - 0.5f) * 2, a = fwidth(x) * 1.5f;
      return smoothstep(1 - w - a, 1 - w + a, f);
    }
    // Layers of rock, ripples in sand, rings of a tree, ice, rings on water and roof tiles.
    float hidden(float2 p) const {
      if (biome < 0.5) return line(p.y / 6 + noise(p * float2(0.022f, 0.05f)) * 2.2f, 0.22);
      if (biome < 1.5) return line((p.y + 5 * sin(p.x * 0.07f) + 3 * sin(p.x * 0.031f + 2)) / 5, 0.24);
      if (biome < 2.5) return line(length((p - float2(150, 44)) * float2(1.0f, 1.15f)) / 5 + noise(p * 0.06f) * 0.9f, 0.24);
      if (biome < 3.5) {
        float2 a = p / 15.0f;
        return max(line(a.y, 0.1), max(line(a.x + a.y * 0.5f, 0.1), line(a.x - a.y * 0.5f, 0.1)));
      }
      if (biome < 4.5) {
        float2 flat = float2(0.6f, 1.3f);
        return line(min(length((p - float2(52, 60)) * flat), length((p - float2(150, 48)) * flat)) / 5.5f, 0.22);
      }
      float row = floor(p.y / 8);
      float2 u = float2(fract(p.x / 14 + 0.5f * (row - 2 * floor(row / 2))) * 14 - 7, fract(p.y / 8) * 8);
      return smoothstep(0.9f, 0.4f, abs(length(u * float2(1.0f, 0.95f)) - 6.6f));
    }
    // What is seen of it where the light is, from `q`, which is how far across the plate.
    float3 rainbow(float q) const { return 0.55f + 0.45f * cos(6.283f * (q * 1.1f - tilt.x * 1.3f + float3(0.02f, 0.36f, 0.66f))); }
    float lit(float q) const {
      float away = (q - tilt.x * 1.5f + tilt.y * 0.7f) / 0.42f;
      return exp(-away * away) * pattern;
    }
  };

  static float3 screen(float3 a, float3 b) { return 1.0f - (1.0f - a) * (1.0f - b); }
  static float light(float3 c) { return dot(c, float3(0.3f, 0.59f, 0.11f)); }
  static float bell(float x) { return exp(-x * x); }
  static float3 unmultiplied(float4 c) { return float3(c.x, c.y, c.z) / max(c.w, 0.001f); }

  constexpr sampler smooth(filter::linear, mip_filter::linear, address::clamp_to_edge);

  // The words are in one picture: the name from 0 to 34, and the place from 52 to 68. Red is the soft edge that makes the press, green the
  // letter, and blue the dark print under it.
  static float4 written(texture2d<float> words, float2 p, bool isPlace) {
    float2 u = isPlace ? float2(p.x, p.y - 2.6f + 52) : float2(p.x, p.y - 65);
    if (u.y < (isPlace ? 52 : 0) || u.y > (isPlace ? 68 : 34) || u.x < 0 || u.x > 200) return float4(0.0);
    return words.sample(smooth, u / float2(200, 70));
  }

  // The letters and the picture are the wrong way round and sunk on the back, since they were pressed from the front.
  static float sunk(Plate u, texture2d<float> hero, texture2d<float> words, float2 p) {
    float2 m = float2(200 - p.x, p.y);
    float n = written(words, m, false).x;
    float4 q = hero.sample(smooth, u.unit(u.art(m)), level(1.2));
    float h = (q.w * 0.62f + light(float3(q.x, q.y, q.z)) * 0.75f) * smoothstep(0.5f, -2.0f, u.inner(p));
    return -n * 1.1f - h * 0.8f * (1 - n);
  }

  struct Spot {
    float4 position [[position]];
    float2 p;
  };

  vertex Spot plateVertex(uint id [[vertex_id]], constant Plate& u [[buffer(0)]]) {
    float2 p = float2(id & 1, id >> 1) * float2(272, 172) - 36.0f;
    Spot out;
    out.position = u.place * float4((p.x - 100) / 100, (50 - p.y) / 100, 0, 1);
    out.p = p;
    return out;
  }

  fragment float4 plateFragment(
    Spot in [[stage_in]], constant Plate& given [[buffer(0)]], texture2d<float> farther [[texture(0)]], texture2d<float> middle [[texture(1)]],
    texture2d<float> front [[texture(2)]], texture2d<float> hero [[texture(3)]], texture2d<float> words [[texture(4)]],
    texture2d<float> onBack [[texture(5)]], texture2d<float> cleanMetal [[texture(6)]]
  ) {
    Plate u = given;
    float2 p = in.p;
    float o = u.outer(p), aa = fwidth(o) * 0.75f + 1e-4f;
    if (u.side > 4.5) {
      float a = smoothstep(mix(5.0f, 26.0f, u.open), mix(-3.0f, -12.0f, u.open), o);
      a = a * a * mix(0.42f, 0.6f, u.open);
      return float4(Plate::hex(0x1A1429) * a, a);
    }
    float cover = 1 - smoothstep(-aa, aa, o);
    bool isEmpty = u.side > 1.5 && u.side < 2.5, isHidden = u.side > 0.5 && u.side < 1.5, isBack = u.side > 2.5 && u.side < 3.5;
    if (cover <= 0 || (u.side > 4.1 && u.inner(p) < -0.6f)) discard_fragment();
    if (u.side > 3.5) return float4(u.ramp(0.12f + 0.2f * smoothstep(80.0f, 20.0f, p.y) + 0.1f * Plate::noise1(p.x * 1.3f)), 1) * cover;

    float i = u.inner(p), frame = smoothstep(-aa, aa, i);
    float2 e = float2(0.18f, 0), across = float2(e.x, 0), down = float2(0, e.x);
    float3 nf = normalize(float3(u.height(p - across) - u.height(p + across), u.height(p + down) - u.height(p - down), 0.55f));
    if (isBack) nf = float3(nf.x * -0.8f, nf.y * -0.8f, nf.z);
    nf = normalize(nf + float3((p.x - 100) / 100 * 0.16f, (50 - p.y) / 50 * 0.16f, 0));
    float3 metal = isBack ? u.bare(u.shine(nf) * 0.9f) : u.ramp(u.shine(nf));
    float3 col = float3(0.0);
    float alpha = 1;
    // The bolts are in the two upper corners of the picture.
    bool isPainted = u.alloy < 0.5;
    float side = p.x < 100 ? -1 : 1;
    float2 bolt = p - float2(100 + side * (isPainted ? 86.5f : 85.0f), isPainted ? 13.5f : 15.0f);
    float away = length(bolt);

    if (isHidden) {
      // The back as it was pressed, with two ribs. It tells nothing.
      float v = 0.42f + 0.14f * Plate::noise1(p.x * 2.2f + Plate::noise(p * 0.3f) * 2) + 0.18f * bell((p.x - 100 - u.tilt.x * 140 + (p.y - 50) * 0.5f) / 34);
      col = mix(Plate::hex(0x5A5864), Plate::hex(0xC9C4CC), clamp(v, 0.0f, 1.0f));
      float on = step(abs(p.x - 100), 68.0f);
      float rib = smoothstep(3.0f, 1.4f, abs(abs(p.y - 50) - 15)) * on, under = smoothstep(3.4f, 1.6f, abs(abs(p.y - 51.2f) - 15)) * on;
      col += 0.16f * rib - 0.2f * max(0.0f, under - rib);
      col *= 1 - 0.35f * smoothstep(3.5f, 0.0f, -i);
    } else if (isBack) {
      float2 q = float2(0.38f, 0), qy = float2(0, 0.38f), uv = p / float2(200, 100), m = float2(200 - p.x, p.y);
      float3 nb = normalize(float3(sunk(u, hero, words, p - q) - sunk(u, hero, words, p + q), sunk(u, hero, words, p + qy) - sunk(u, hero, words, p - qy), 0.95f));
      float dent = clamp(-sunk(u, hero, words, p), 0.0f, 1.0f);
      nb = normalize(nb + float3((p.x - 100) / 100 * 0.10f + 0.05f * (Plate::noise(p * 0.05f) - 0.5f), (50 - p.y) / 50 * 0.10f, 0));
      float brush = Plate::noise1(p.y * 3.1f + Plate::noise(p * float2(0.03f, 0.4f)) * 3);
      float glance = p.x - 100 - u.tilt.x * 150 + (p.y - 50) * 0.6f;
      float lit = u.shine(nb) + 0.10f * (brush - 0.5f) + 0.20f * bell(glance / 30);
      float4 put = onBack.sample(smooth, uv);
      float clean = cleanMetal.sample(smooth, uv).x;
      col = u.bare(lit * 0.86f - 0.10f * dent);
      // Scratches, from everything that lay on it.
      for (int k = 0; k < 7; k++) {
        float s = float(k) + floor(u.seed * 37) * 7, turn = -0.5f + Plate::hash(s + 0.7f);
        float2 w = p - float2(20 + 160 * Plate::hash(s), 14 + 72 * Plate::hash(s + 0.3f)), d = float2(cos(turn), sin(turn));
        float along = dot(w, d), aside = abs(w.x * d.y - w.y * d.x + 0.004f * along * along * (Plate::hash(s + 0.9f) - 0.5f));
        col += 0.20f * smoothstep(0.34f, 0.0f, aside) * smoothstep(4 + 16 * Plate::hash(s + 0.5f), 0.0f, abs(along));
      }
      // Each metal gets old in its own way: tin rusts, bronze goes green, silver goes dark, and gold never does.
      float grain = Plate::soft(p * 0.5f);
      float drip = smoothstep(2.6f, 0.3f, abs(bolt.x + 1.2f * (Plate::noise(float2(p.y * 0.16f, side)) - 0.5f))) * smoothstep(34.0f, 0.0f, bolt.y) * step(0.0f, bolt.y);
      float old = max(smoothstep(10.5f, 4.0f, away + 5 * grain), drip * 0.8f * (0.5f + grain)), rim = smoothstep(9.0f, 0.0f, -i + 5.5f * grain);
      if (isPainted) {
        float flaked = 0.8f * smoothstep(7.5f, 1.0f, -i + 7 * (Plate::soft(p * 0.35f + 9.0f) - 0.3f) + 2.5f * (Plate::noise(p * 3.0f) - 0.5f));
        col = mix(col, Plate::hex(0xF3E7D6) * 0.96f, flaked);
        col = mix(col, mix(Plate::hex(0x6A3018), Plate::hex(0xB4622E), grain), old * 0.86f);
      } else if (u.alloy < 1.5) {
        col = mix(col, mix(Plate::hex(0x2F6A60), Plate::hex(0x7DBBA2), grain), clamp(max(old, rim * 0.8f) + 0.5f * dent * smoothstep(0.45f, 0.75f, grain), 0.0f, 1.0f) * 0.72f);
      } else if (u.alloy < 2.5) {
        col = mix(col, mix(Plate::hex(0x2A2838), Plate::hex(0x5C5468), grain), clamp(max(old, rim) + 0.35f * dent, 0.0f, 1.0f) * 0.62f);
      }
      // Dirt from the place it was found in, thrown up from below. Rain has run through it.
      float fall = p.y + 15 * (Plate::noise(float2(p.x * 0.045f, u.seed * 9)) - 0.5f) + 26 * (Plate::soft(p * 0.09f) - 0.5f);
      float dirt = smoothstep(62.0f, 97.0f, fall) * (0.55f + 0.6f * Plate::soft(p * 0.8f));
      float spat = max(
        Plate::drops(p * 0.16f + u.seed * 50, 0.30f * smoothstep(30.0f, 80.0f, p.y)), Plate::drops(p * 0.42f + u.seed * 20, 0.55f * smoothstep(40.0f, 92.0f, p.y)));
      float ran = u.rain * smoothstep(0.62f, 0.75f, Plate::noise1(p.x * 0.42f + u.seed * 20)) * smoothstep(20.0f, 60.0f, p.y);
      dirt = clamp(max(dirt, spat * 0.92f) * (1 - 0.85f * ran) + 0.32f * dent * smoothstep(30.0f, 80.0f, p.y), 0.0f, 1.0f) * (1 - 0.86f * clean);
      col = mix(col, float3(u.dirt.x, u.dirt.y, u.dirt.z) * (0.72f + 0.5f * grain), dirt * 0.82f);
      // The hidden pattern is cut in the metal here too.
      float far = ((p.x - 100) * 0.86f + (p.y - 50) * 0.5f) / 100;
      col = screen(col, u.rainbow(far) * u.hidden(m) * u.lit(far) * 0.42f * (1 - dirt));
      // Where something sat for years the metal is clean, with a line of old glue round it.
      float glue = smoothstep(0.12f, 0.45f, clean) * (1 - smoothstep(0.55f, 0.92f, clean));
      col = mix(mix(col, min(col * 1.12f, float3(1.0)), clean * 0.8f), Plate::hex(0x5A4A3A), glue * 0.38f);
      // What was put on it.
      float shadow = onBack.sample(smooth, (p - float2(0.9f, 1.2f) - u.tilt * float2(-0.5f, 0.5f)) / float2(200, 100), level(3)).w;
      col *= 1 - 0.42f * shadow * (1 - put.w);
      float3 on = unmultiplied(put);
      float2 k = p - float2(u.key.x, u.key.y);
      k = float2(k.x * cos(u.keyTurn) + k.y * sin(u.keyTurn), k.y * cos(u.keyTurn) - k.x * sin(u.keyTurn));
      float2 corner = abs(k) - float2(u.key.z, u.key.w) * 0.5f + 5.0f;
      on = mix(on, on * 0.75f + Plate::hex(0x54486E) * 0.55f, u.press * smoothstep(0.4f, -0.4f, length(max(corner, float2(0.0))) - 5));
      col = mix(col, on + float3(1.0f, 0.97f, 0.92f) * 0.07f * bell(glance / 22), put.w);
      col *= mix(1.0f, mix(0.84f, 0.99f, put.w), u.night);
      col *= 1 - 0.35f * smoothstep(3.5f, 0.0f, -i);
    } else if (isEmpty) {
      // An empty frame, with the door behind it.
      float shadow = smoothstep(4.0f, 0.0f, -i) * 0.32f, pane = 0.93f * u.open, m = written(words, p, false).y;
      col = mix(mix(float3(u.deep.x, u.deep.y, u.deep.z) * shadow, Plate::hex(0x1D1730), pane), float3(u.ink.x, u.ink.y, u.ink.z), m);
      alpha = mix(mix(shadow, 1.0f, pane), 1.0f, m);
    } else {
      float2 t = u.tilt * float2(1, -1), a = u.art(p);
      float4 fa = farther.sample(smooth, u.unit(a - t * 5.2f)), mi = middle.sample(smooth, u.unit(a - t * 3.4f));
      float4 fr = front.sample(smooth, u.unit(a - t * 1.7f)), he = hero.sample(smooth, u.unit(a + t * 0.9f));
      float2 li = float2(1.5f, 2.0f) + u.tilt * float2(-2.4f, 2.0f);
      float overMiddle = middle.sample(smooth, u.unit(a - t * 3.4f - li), level(3.6)).w, overFront = front.sample(smooth, u.unit(a - t * 1.7f - li), level(3.6)).w;
      float overHero = hero.sample(smooth, u.unit(a + t * 0.9f - li * 1.3f), level(3.2)).w;
      // The sky is the metal, brushed out from where the light comes from. A common one has the sky of the place.
      float2 s = p - float2(u.sun.x, mix(68.0f, 67.0f, u.open) + (u.sun.y - 57) * mix(1.06f, 0.98f, u.open)) + t * 7.0f;
      float turn = atan2(s.x, -s.y), fibre = Plate::noise1(turn * 140) * 0.5f + Plate::noise1(turn * 61 + 7) * 0.3f + Plate::noise1(turn * 23) * 0.2f;
      float from = -0.62f + u.tilt.x * 1.5f + u.tilt.y * 0.6f;
      float lobe = bell(sin(turn - from) / 0.24f) + 0.6f * bell(sin(turn - from - 1.35f) / 0.16f);
      float v = 0.5f + 0.13f * (fibre - 0.5f) + 0.36f * lobe * (0.75f + 0.5f * fibre) + 0.3f * exp(-length(s) / 26) - 0.06f * u.night;
      float4 sky = mix(u.sky0, u.sky1, clamp(p.y / 58, 0.0f, 1.0f));
      float3 land = isPainted ? float3(sky.x, sky.y, sky.z) + 0.035f * lobe : u.ramp(v);
      land *= 1 - 0.16f * overMiddle - 0.1f * overFront;
      land = mix(land, unmultiplied(fa), fa.w * (1 - 0.12f * overMiddle));
      land *= 1 - 0.12f * overMiddle * (1 - mi.w);
      land = mix(land, unmultiplied(mi), mi.w);
      land *= 1 - 0.2f * overFront * (1 - fr.w);
      land = mix(land, unmultiplied(fr), fr.w);
      land *= 1 - 0.42f * overHero * (1 - he.w);
      // A light edge around the picture.
      float2 near = float2(0.45f, 0.6f);
      float edge = hero.sample(smooth, u.unit(a + t * 0.9f - near), level(0.6)).w - hero.sample(smooth, u.unit(a + t * 0.9f + near), level(0.6)).w;
      land = mix(land, unmultiplied(he) - edge * 0.34f, he.w);
      // Lacquer over the print.
      float solid = max(max(fa.w, mi.w), max(fr.w, he.w));
      land += float3(1.0f, 0.97f, 0.92f) * 0.085f * bell(((p.x - 100) * 0.8f + (p.y - 50) * 0.9f - u.tilt.x * 170 - 20) / 24) * (isPainted ? 1.0f : 1 - 0.6f * (1 - solid));
      // The lamps of a car reach it at night.
      float lamp = bell(length((p - float2(100 + u.tilt.x * 90, 46 - u.tilt.y * 40)) * float2(0.62f, 1.0f)) / 46);
      land *= mix(float3(1.0), min(float3(0.6f, 0.6f, 0.8f) + float3(0.62f, 0.52f, 0.3f) * lamp, float3(1.18f)), u.night);
      float far = ((p.x - 100) * 0.86f + (p.y - 50) * 0.5f) / 100, seen = u.lit(far);
      float3 hue = u.rainbow(far);
      hue = mix(float3(light(hue)), hue, 0.78f) * float3(1.05f, 1.0f, 1.05f);
      land = screen(land, hue * (u.hidden(p - t * 1.2f) * seen * (0.62f - 0.25f * he.w))) + hue * (0.10f * seen * (1 - he.w));
      // The name: a dark print, its shadow, and the raised metal.
      float4 name = written(words, p, false);
      land = mix(land, float3(u.deep.x, u.deep.y, u.deep.z) * mix(0.86f, 0.8f, u.night), name.z * 0.96f);
      land *= 1 - 0.5f * written(words, p - li * 0.9f, false).x * (1 - name.y);
      float2 w = float2(0.4f, 0), wy = float2(0, 0.4f);
      float3 nn = normalize(float3(
        written(words, p - w, false).x - written(words, p + w, false).x, written(words, p + wy, false).x - written(words, p - wy, false).x, 0.6f));
      float sv = u.shine(normalize(nn + float3((p.x - 100) / 100 * 0.2f, (76 - p.y) / 50 * 0.3f, 0)));
      float3 letter = isPainted ? Plate::hex(0xF6ECDD) * clamp(0.82f + 0.3f * sv, 0.84f, 1.06f) : u.ramp(max(sv * 0.8f + 0.3f, 0.6f + 0.25f * (sv - 0.4f))) * (1 - 0.1f * u.night);
      col = mix(land, letter, name.y) * (1 - 0.34f * smoothstep(3.2f, 0.0f, -i));
    }

    // The frame over it, with a light that runs along it once on a legendary one.
    float runs = 0;
    if (u.run >= 0) {
      float turn = atan2((p.y - 50) * 2, p.x - 100) - u.run * 6.2832f + 3.1416f;
      float apart = abs(turn - 6.2832f * floor(turn / 6.2832f) - 3.1416f);
      runs = exp(-apart * apart * 9);
    }
    if (isPainted && !isBack) metal = Plate::hex(0xF7EEE0) * clamp(0.62f + 0.496f * u.shine(nf), 0.6f, 1.04f);
    float onTab = smoothstep(0.6f, -0.4f, u.onTab(p)) * u.open;
    if (!isPainted) metal = mix(metal, u.ramp(max(0.74f, u.shine(nf) * 0.9f + 0.2f)), onTab * smoothstep(1.4f, 2.2f, i) * smoothstep(4.6f, 7.0f, p.y) * 0.85f);
    metal = metal * mix(1.0f, 0.86f, u.night) + runs * 0.6f;
    if (isBack) {
      metal = mix(metal, float3(u.dirt.x, u.dirt.y, u.dirt.z) * 0.8f, 0.55f * smoothstep(70.0f, 100.0f, p.y) * Plate::soft(p * 0.5f));
      if (isPainted) metal = mix(metal, Plate::hex(0xF3E7D6), 0.62f + 0.3f * (Plate::soft(p * 0.5f + 9.0f) - 0.4f));
      frame *= 0.86f;
    } else {
      metal = mix(metal, Plate::hex(0x1A1429), written(words, p, true).y * u.open * onTab);
    }
    col = mix(col, metal, frame);
    alpha = mix(alpha, 1.0f, frame);

    float r = 3.7f;
    if (away < r + 2.5f && frame < 0.99f) {
      float hole = smoothstep(r * 0.75f, r * 0.62f, away);
      if (isEmpty) {
        col = mix(col, float3(u.ink.x, u.ink.y, u.ink.z), 0.5f * hole);
        alpha = max(alpha, hole * 0.5f);
      } else if (isHidden || isBack) {
        col = mix(col, Plate::hex(0x2C2440), hole);
      } else {
        col *= 1 - 0.4f * smoothstep(r + 2.2f, r - 0.5f, length(bolt - float2(0.5f, 0.9f)));
        float sees = u.shine(normalize(float3(bolt.x, -bolt.y, 2.6f + 3 * (1 - away / r))));
        float turn = 1.05f * side + 0.5f + u.seed * 3 + u.bolts, slot = abs(dot(bolt, float2(cos(turn), sin(turn))));
        float3 head = isPainted ? Plate::hex(0xD8CDD0) * (0.55f + 0.6f * sees) : u.ramp(sees + 0.05f);
        head *= 1 - 0.72f * smoothstep(0.85f, 0.6f, slot) * step(away, r * 0.78f);
        col = mix(col, head, 1 - smoothstep(r - aa, r + aa, away));
      }
    }
    return float4(clamp(col, 0.0f, 1.2f), alpha) * cover;
  }
  """
