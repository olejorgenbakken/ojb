import SceneKit
import simd

/// The room the body stands in: a studio with one large soft lamp, and a floor that takes shadows.
final class Theatre {
  let scene = SCNScene(), body = Body(), camera = SCNNode()
  private let holder = SCNNode(), pool = SCNMaterial(), key = SCNLight()
  private var glow = SCNNode(), load = 0.0, gear: Gear?, shown: String?, painted = "",
    room: [V3] = []
  private(set) var turn: Float = 0
  /// Whether light falls on the floor. A small picture has no room for it.
  var lit = true
  private var width: Float = 1, height: Float = 1, spill: Float = 0, above: Float?
  private static let ground: Float = -8.22

  init() {
    camera.camera = SCNCamera()
    camera.camera!.fieldOfView = 16
    camera.camera!.zNear = 5
    camera.camera!.zFar = 400
    camera.simdEulerAngles.x = -Self.tilt
    scene.rootNode.addChildNode(camera)
    scene.rootNode.addChildNode(holder)
    holder.addChildNode(body.root)
    scene.background.contents = Ink.clear
    scene.lightingEnvironment.contents = Self.studio
    scene.lightingEnvironment.intensity = 1.35

    key.type = .directional
    key.intensity = 950
    key.castsShadow = true
    key.shadowMapSize = CGSize(width: 2048, height: 2048)
    key.shadowRadius = 28
    key.shadowSampleCount = 32
    key.shadowColor = Ink(white: 0, alpha: 0.55)
    key.shadowBias = 4
    lamp(key, from: V3(-6, 19, 9))
    let rim = SCNLight()
    rim.type = .directional
    rim.intensity = 450
    lamp(rim, from: V3(10, 7, -13))

    pool.lightingModel = .constant
    pool.writesToDepthBuffer = false
    pool.diffuse.contents = Self.light
    glow = floor(pool, 0)
    let shade = SCNMaterial()
    shade.lightingModel = .shadowOnly
    shade.writesToDepthBuffer = false
    _ = floor(shade, 0.02)
  }
  private func lamp(_ light: SCNLight, from place: V3) {
    let node = SCNNode()
    node.light = light
    node.simdPosition = place
    node.simdLook(at: .zero)
    scene.rootNode.addChildNode(node)
  }
  private func floor(_ material: SCNMaterial, _ lift: Float) -> SCNNode {
    let plane = SCNPlane(width: 34, height: 34)
    plane.materials = [material]
    let node = SCNNode(geometry: plane)
    node.simdEulerAngles.x = -.pi / 2
    node.simdPosition.y = Self.ground + lift
    node.renderingOrder = lift > 0 ? -1 : -2
    node.castsShadow = false
    scene.rootNode.addChildNode(node)
    return node
  }

  // MARK: Framing

  private static let tilt: Float = 0.13

  /// Room is how large the picture is, and spill how far it goes outside the space it was given.
  /// The body keeps inside that space. Only light and shadow go past it.
  func fill(_ width: CGFloat, _ height: CGFloat, spill: CGFloat, above: Float?) {
    let new = (Float(width), Float(height), Float(spill), above)
    guard new != (self.width, self.height, self.spill, self.above) else { return }
    (self.width, self.height, self.spill, self.above) = new
    frame()
  }
  /// Moves the camera so everything that will be shown fits, from the side it is seen now.
  private func frame() {
    guard !room.isEmpty, width > spill * 2, height > spill * 2 else { return }
    let up = tan(Float(camera.camera!.fieldOfView) * .pi / 360)
    let side = up * width / height
    let tall = up * (1 - 2 * spill / height)
    let wide = side * (1 - 2 * spill / width)
    let view = Turn(angle: Self.tilt, axis: V3(1, 0, 0)) * Turn(angle: -turn, axis: V3(0, 1, 0))
    var (top, low, right, left) = (
      -Float.infinity, -Float.infinity, -Float.infinity, -Float.infinity
    )
    for point in room where above.map({ point.y > $0 }) ?? true {
      let p = view.act(point)
      top = max(top, p.z + p.y / tall)
      low = max(low, p.z - p.y / tall)
      right = max(right, p.z + p.x / wide)
      left = max(left, p.z - p.x / wide)
    }
    let away = max((top + low) / 2, (right + left) / 2)
    let place = V3(wide * (right - left) / 2, tall * (top - low) / 2, away)
    camera.simdPosition = Turn(angle: -Self.tilt, axis: V3(1, 0, 0)).act(place)
    // The light on the floor ends inside the picture, however narrow that is.
    let half = Float((glow.geometry as! SCNPlane).width) / 2
    let size = min(1, side * away * 0.95 / half)
    glow.simdScale = V3(size, size, 1)
  }
  /// A close look at one part, for the small pictures of muscles.
  func near(_ part: V3, size: Float) {
    room = []
    let aim = V3(0, 0, size / tan(Float(camera.camera!.fieldOfView) * .pi / 360))
    camera.simdPosition =
      Turn(angle: -turn, axis: V3(0, 1, 0)).act(part)
      + Turn(angle: -Self.tilt, axis: V3(1, 0, 0)).act(aim)
  }
  func face(_ angle: Float, over seconds: Double = 0) {
    turn = angle
    ease(seconds) {
      holder.simdEulerAngles.y = -angle
      frame()
    }
  }
  private func ease(_ seconds: Double, _ change: () -> Void) {
    SCNTransaction.begin()
    SCNTransaction.animationDuration = seconds
    #if !os(watchOS)
      SCNTransaction.animationTimingFunction = CAMediaTimingFunction(
        controlPoints: 0.22, 1, 0.36, 1)
    #endif
    change()
    SCNTransaction.commit()
  }

  // MARK: What is shown

  /// Alone means the camera keeps to that one position, as in a still picture.
  func show(_ move: Move?, still: Float?, kg: Double? = nil, alone: Bool = false) {
    let kg = kg ?? move?.kg ?? 0
    defer { load = kg }
    let key = "\(move?.name ?? "") \(still ?? -1)"
    guard key != shown else {
      if kg != load { gear?.load(kg, over: 0.45) }
      return
    }
    let first = shown == nil
    shown = key
    if let gear {
      body.stop(gear)
      gear.root.removeFromParentNode()
    }
    let next = move ?? .standing
    let tools = Gear(next, kg: kg)
    gear = tools
    holder.addChildNode(tools.root)
    let poses: [Float] = move == nil ? [0] : alone ? [still ?? 0] : [0, 0.25, 0.5, 0.75, 1]
    room = poses.flatMap { at -> [V3] in
      body.stand(next, at: at, gear: tools)
      return body.outline(in: holder) + tools.outline(in: holder)
    }
    // It turns about its own middle.
    let deep = room.map(\.z)
    let middle = move == nil ? 0 : (deep.min()! + deep.max()!) / 2
    holder.simdPivot.columns.3 = SIMD4(0, 0, middle, 1)
    room = room.map { $0 - V3(0, 0, middle) }
    ease(first || alone ? 0 : 0.7) { frame() }
    body.stand(next, at: still ?? 0, gear: tools)
    #if !os(watchOS)
      if move != nil, still == nil { body.play(next, gear: tools) }
    #endif
  }
  func step(_ move: Move, _ seconds: Double) {
    if let gear { body.stand(move, after: seconds, gear: gear) }
  }
  func paint(_ colours: [String: Ink], edge: Swift.Set<String>, dark: Bool) {
    let key = colours.map { "\($0)\($1)" }.sorted().joined() + edge.sorted().joined() + "\(dark)"
    guard key != painted else { return }
    painted = key
    pool.transparency = dark && lit ? 1 : 0
    self.key.shadowColor = Ink(white: 0, alpha: dark ? 0.55 : 0.3)
    body.paint(colours, edge: edge, dark: dark)
  }

  // MARK: Drawn once

  private static func draw(_ width: Int, _ height: Int, _ make: (CGContext) -> Void) -> CGImage {
    let context = CGContext(
      data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
      space: CGColorSpace(name: CGColorSpace.sRGB)!,
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    make(context)
    return context.makeImage()!
  }
  private static func fade(_ stops: [(CGFloat, CGFloat, CGFloat)]) -> CGGradient {
    CGGradient(
      colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
      colors: stops.map { CGColor(srgbRed: $0.0, green: $0.0, blue: $0.0, alpha: $0.1) } as CFArray,
      locations: stops.map(\.2))!
  }
  /// Light on the floor. It is gone long before the plane ends.
  private static let light = draw(512, 512) { context in
    let stops = (0...12).map { i -> (CGFloat, CGFloat, CGFloat) in
      let x = CGFloat(i) / 12
      return (0.62, 0.30 * exp(-x * x * 5.5) * (1 - x), x)
    }
    let middle = CGPoint(x: 256, y: 256)
    context.drawRadialGradient(
      fade(stops), startCenter: middle, startRadius: 0, endCenter: middle, endRadius: 250,
      options: [])
  }
  /// What the skin mirrors: a dim room, a large lamp above in front and a tall one on each side.
  private static let studio = draw(512, 256) { context in
    context.setFillColor(CGColor(srgbRed: 0.22, green: 0.22, blue: 0.22, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: 512, height: 256))
    let lamp = { (x: CGFloat, y: CGFloat, wide: CGFloat, tall: CGFloat, power: CGFloat) in
      for shift in [CGFloat(-512), 0, 512] {
        context.saveGState()
        context.translateBy(x: x + shift, y: y)
        context.scaleBy(x: wide, y: tall)
        context.drawRadialGradient(
          fade([(1, power, 0), (1, power * 0.9, 0.5), (1, 0, 1)]), startCenter: .zero,
          startRadius: 0, endCenter: .zero, endRadius: 1, options: [])
        context.restoreGState()
      }
    }
    lamp(170, 200, 90, 50, 1)
    lamp(400, 150, 26, 90, 0.8)
    lamp(20, 140, 22, 80, 0.6)
  }
}
