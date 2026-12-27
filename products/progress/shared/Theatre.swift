import SceneKit
import simd

/// The room the body stands in: a studio with one large soft lamp, and a floor that takes shadows.
final class Theatre {
  let scene = SCNScene(), body = Body(), camera = SCNNode()
  private let holder = SCNNode(), pool = SCNMaterial(), key = SCNLight()
  private var glow = SCNNode(), load = 0.0, gear: Gear?, shown: String?, painted = ""
  /// Whether light falls on the floor. A small picture has no room for it.
  var lit = true
  private var width: Float = 1, height: Float = 1, spill: Float = 0, above: Float?
  private static let ground: Float = -8.22

  init() {
    camera.camera = SCNCamera()
    camera.camera!.fieldOfView = 16
    camera.camera!.zNear = 5
    camera.camera!.zFar = 400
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
    key.shadowRadius = 14
    key.shadowSampleCount = 32
    key.shadowColor = Ink(white: 0, alpha: 0.55)
    key.shadowBias = 0.6
    key.automaticallyAdjustsShadowProjection = false
    key.orthographicScale = 14
    key.zNear = 1
    key.zFar = 60
    lamp(key, from: V3(-6, 19, 9))
    let rim = SCNLight()
    rim.type = .directional
    rim.intensity = 450
    rim.categoryBitMask = 1
    lamp(rim, from: V3(10, 7, -13))
    // The back is shown as often as the front, so it has a low, wide light of its own.
    let back = SCNLight()
    back.type = .directional
    back.intensity = 330
    back.categoryBitMask = 1
    lamp(back, from: V3(-7, 1, -13))

    // Lit mostly by the lamp, so the shadow falls on the light as well as on the floor around it.
    pool.lightingModel = .lambert
    pool.shaderModifiers = [.surface: "_surface.ambientOcclusion = 0.5;"]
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
    node.categoryBitMask = 2
    scene.rootNode.addChildNode(node)
    return node
  }

  // MARK: The camera

  /// Where it looks from: turn, tilt, the point it looks at (three numbers), and how far away it is.
  private typealias Eye = SIMD8<Float>
  private static func eye(_ turn: Float, _ tilt: Float, _ at: V3, _ away: Float) -> Eye {
    Eye(turn, tilt, at.x, at.y, at.z, away, 0, 0)
  }
  private var eye = Eye.zero, lead = Eye.zero, speed = Eye.zero
  /// One place for each side the exercise is shown from.
  private var sides: [(side: Side, room: [V3])] = [], places: [Eye] = []
  /// Far enough away for every side, so the body keeps its size while it is turned by hand.
  private var around = Eye.zero
  private var asked: Float = 0
  /// Turned by hand: where to, how fast it still spins, and the repetition it was let go in.
  private var hand: (turn: Float, spin: Float, since: Int)?

  /// Room is how large the picture is, and spill how far it goes outside the space it was given.
  /// The body keeps inside that space. Only light and shadow go past it.
  func fill(_ width: CGFloat, _ height: CGFloat, spill: CGFloat, above: Float?) {
    let new = (Float(width), Float(height), Float(spill), above)
    guard new != (self.width, self.height, self.spill, self.above) else { return }
    (self.width, self.height, self.spill, self.above) = new
    measure()
    jump()
  }
  private var up: Float { tan(Float(camera.camera!.fieldOfView) * .pi / 360) }
  /// Works out where the camera has to be for everything to fit, once for each side.
  private func measure() {
    guard !sides.isEmpty, width > spill * 2, height > spill * 2 else { return }
    let tall = up * (1 - 2 * spill / height)
    let wide = up * width / height * (1 - 2 * spill / width)
    let seen = { (room: [V3]) in room.filter { point in self.above.map { point.y > $0 } ?? true } }
    places = sides.map { side, room in
      let view =
        Turn(angle: side.tilt, axis: V3(1, 0, 0)) * Turn(angle: -side.turn, axis: V3(0, 1, 0))
      let points = seen(room).map { view.act($0) }
      let most = { (reach: (V3) -> Float) in points.reduce(-Float.infinity) { max($0, reach($1)) } }
      let (top, low) = (most { $0.z + $0.y / tall }, most { $0.z - $0.y / tall })
      let (right, left) = (most { $0.z + $0.x / wide }, most { $0.z - $0.x / wide })
      let deep = (most(\.z) - most { -$0.z }) / 2
      let at = V3(wide * (right - left) / 2, tall * (top - low) / 2, deep)
      return Self.eye(
        side.turn, side.tilt, view.inverse.act(at), max((top + low) / 2, (right + left) / 2) - deep)
    }
    let room = seen(sides[0].room)
    let (low, high) = (room.map(\.y).min()!, room.map(\.y).max()!)
    let middle = V3(0, (low + high) / 2, 0)
    var away: Float = 0
    for step in 0..<16 {
      let view =
        Turn(angle: Side.tilt, axis: V3(1, 0, 0))
        * Turn(angle: Float(step) * .pi / 8, axis: V3(0, 1, 0))
      for point in room {
        let p = view.act(point - middle)
        away = max(away, p.z + abs(p.x) / wide, p.z + abs(p.y) / tall)
      }
    }
    around = Self.eye(0, Side.tilt, middle, away)
  }
  @discardableResult private func look(after seconds: Float? = nil) -> Bool {
    holder.simdEulerAngles.y = -eye[0]
    camera.simdEulerAngles.x = -eye[1]
    camera.simdPosition =
      Turn(angle: -eye[0], axis: V3(0, 1, 0)).act(V3(eye[2], eye[3], eye[4]))
      + Turn(angle: -eye[1], axis: V3(1, 0, 0)).act(V3(0, 0, eye[5]))
    // The light on the floor ends inside the picture, however narrow that is.
    let half = Float((glow.geometry as! SCNPlane).width) / 2
    let size = min(1, up * width / height * eye[5] * 0.95 / half)
    glow.simdScale = V3(size, size, 1)
    return gear?.clear(from: camera.simdPosition, after: seconds) ?? false
  }
  private var goal: Eye? {
    guard !places.isEmpty else { return nil }
    if let hand {
      var goal = around
      goal[0] = hand.turn
      return goal
    }
    var goal = places[turns % places.count]
    // The short way round.
    goal[0] += ((eye[0] - goal[0]) / (2 * .pi)).rounded() * 2 * .pi
    return goal
  }
  private func jump() {
    guard let goal else { return }
    (eye, lead, speed) = (goal, goal, .zero)
    look()
  }
  /// A close look at one part, for the small pictures of muscles.
  func near(_ part: V3, size: Float) {
    (sides, places) = ([], [])
    eye = Self.eye(asked, Side.tilt, part, size / up)
    look()
  }
  /// Shows a body that stands still from this side, at once or on its way there.
  func face(_ angle: Float, glides: Bool = false) {
    asked = angle
    guard playing == nil else { return }
    hand = nil
    sides = sides.prefix(1).map { (Side(turn: angle), $0.room) }
    measure()
    if !glides { jump() }
  }
  /// Follows a finger exactly. The crown moves in steps, so there the body comes after.
  func turn(by angle: Float, exactly: Bool = true) {
    let to = (hand?.turn ?? eye[0]) + angle
    if exactly { (eye[0], lead[0], speed[0]) = (to, to, 0) }
    hand = (to, 0, turns)
  }
  func hold() { turn(by: eye[0] - (hand?.turn ?? eye[0])) }
  /// Lets go, and the body keeps the speed of the finger until it has run out.
  func spin(_ speed: Float) { hand = (hand?.turn ?? eye[0], speed, turns) }

  /// Moves everything on. False when there is nothing left to move.
  @discardableResult func tick(_ seconds: Double) -> Bool {
    let seconds = min(max(seconds, 0), 0.05)
    let dt = Float(seconds)
    let plays = playing != nil && !isPaused
    if plays, let playing, let gear {
      clock += seconds
      body.stand(playing, after: clock, gear: gear)
      // Two repetitions are left for the side that was chosen by hand.
      if let hand, hand.spin == 0, turns > hand.since + 2 { self.hand = nil }
    }
    if let hand, hand.spin != 0 {
      let slower = abs(hand.spin) < 0.03 ? 0 : hand.spin * exp(-3.4 * dt)
      let step = hand.spin * dt
      (eye[0], lead[0]) = (eye[0] + step, lead[0] + step)
      self.hand = (hand.turn + step, slower, turns)
    }
    guard let goal else { return plays }
    let stiff: Float = hand == nil ? 6.5 : 9
    lead += (goal - lead) * (1 - exp(-stiff * 1.6 * dt))
    speed += ((lead - eye) * stiff * stiff - speed * 2 * stiff) * dt
    eye += speed * dt
    let left = goal - eye
    let rests = (left * left).sum() < 1e-6 && (speed * speed).sum() < 1e-6
    if rests { (eye, lead, speed) = (goal, goal, .zero) }
    let opens = look(after: dt)
    return plays || opens || !rests || (hand?.spin ?? 0) != 0
  }

  // MARK: What is shown

  private var playing: Move?, clock = 0.0
  var isPaused = false
  /// How many repetitions are done. The camera goes on while the body rests between two.
  private var turns: Int { playing.map { Int((clock + $0.rest) / $0.whole) } ?? 0 }

  /// Alone means the camera keeps to that one position, as in a still picture.
  func show(_ move: Move?, still: Float?, kg: Double? = nil, alone: Bool = false) {
    let kg = kg ?? move?.kg ?? 0
    defer { load = kg }
    let key = "\(move?.name ?? "") \(still ?? -1)"
    guard key != shown else {
      if kg != load {
        gear?.load(kg, over: 0.45)
        gear?.clear(from: camera.simdPosition)
      }
      return
    }
    let first = shown == nil
    shown = key
    gear?.root.removeFromParentNode()
    let next = move ?? .standing
    let tools = Gear(next, kg: kg)
    gear = tools
    holder.addChildNode(tools.root)
    let poses: [Float] = move == nil ? [0] : alone ? [still ?? 0] : [0, 0.25, 0.5, 0.75, 1]
    var parts: [[String: V3]] = []
    var room = poses.flatMap { at -> [V3] in
      body.stand(next, at: at, gear: tools)
      parts.append(body.bones.mapValues { $0.simdConvertPosition(.zero, to: holder) })
      return body.outline(in: holder) + tools.outline(in: holder)
    }
    // It turns about its own middle.
    let deep = room.map(\.z)
    let middle = V3(0, 0, move == nil ? 0 : (deep.min()! + deep.max()!) / 2)
    holder.simdPivot.columns.3 = SIMD4(middle, 1)
    room = room.map { $0 - middle }
    let shown = move == nil || alone ? [Side(turn: asked)] : next.sides
    sides = shown.map { side in
      guard !side.close.isEmpty else { return (side, room) }
      return (
        side,
        parts.flatMap { part in
          side.close.flatMap { name -> [V3] in
            [V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1)].flatMap {
              [part[name]! - middle + $0 * side.air, part[name]! - middle - $0 * side.air]
            }
          }
        }
      )
    }
    body.stand(next, at: still ?? 0, gear: tools)
    (playing, clock, isPaused, hand) = (still == nil ? move : nil, 0, false, nil)
    measure()
    if first || alone { jump() }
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
