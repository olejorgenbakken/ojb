import SceneKit
import simd

/// Where the body stands: in the room of a place, or in a studio with one large soft lamp and a
/// floor that takes shadows.
final class Theatre {
  let scene = SCNScene(), body = Body(), camera = SCNNode()
  /// Turns under the camera, with the body and the room on it.
  private let table = SCNNode(), holder = SCNNode(), lamps = SCNNode()
  private let pool = SCNMaterial(), key = SCNLight()
  private var glow = SCNNode(), load = 0.0, gear: Gear?, shown: String?, painted = ""
  /// Whether light falls on the floor. A small picture has no room for it.
  var lit = true
  private var above: Float?
  /// The picture, and the part of it that the body keeps inside.
  private var size = CGSize(width: 1, height: 1), free = CGRect.zero
  private static let ground = Space.ground
  private let rim = SCNLight()
  private var shadow = SCNNode()
  private var space: Space?, place: Place?

  init() {
    camera.camera = SCNCamera()
    scene.rootNode.addChildNode(camera)
    scene.rootNode.addChildNode(table)
    scene.rootNode.addChildNode(lamps)
    table.addChildNode(holder)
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
    shadow = floor(shade, 0.02)
  }
  private func lamp(_ light: SCNLight, from place: V3) {
    let node = SCNNode()
    node.light = light
    node.simdPosition = place
    node.simdLook(at: .zero)
    lamps.addChildNode(node)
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

  // MARK: The room

  /// From far away nothing is bent. In a room that would hide how deep it is.
  private static let narrow: Float = 16, wide: Float = 34
  private var sight = narrow
  /// The kind of room, and how high the sun is outside.
  struct Place: Equatable {
    var kind: Spot.Kind, sun: Double, isDark: Bool
  }
  /// Puts the body in the room of a place, or back in the studio.
  private func enter(_ place: Place?) {
    guard place != self.place else { return }
    if place?.kind != self.place?.kind {
      space?.root.removeFromParentNode()
      space = place.map { Space($0.kind) }
      if let space { table.addChildNode(space.root) }
      // The lamps belong to the room, and turn with it.
      (space == nil ? scene.rootNode : table).addChildNode(lamps)
      shadow.isHidden = space != nil
      glow.isHidden = space != nil
      sight = space == nil ? Self.narrow : Self.wide
      measure()
    }
    self.place = place
    guard let place, let space else {
      (key.intensity, key.color, rim.intensity) = (950, Ink.white, 450)
      scene.lightingEnvironment.intensity = 1.35
      return
    }
    let sun = Float(place.sun)
    let day = Space.day(sun)
    space.paint(dark: place.isDark)
    key.color = Space.warmth(max(sun, 14))
    key.intensity = CGFloat(700 + 250 * day)
    key.shadowColor = Ink(white: 0, alpha: place.isDark ? 0.6 : 0.4)
    scene.lightingEnvironment.intensity = CGFloat(0.9 + 0.3 * day)
  }

  // MARK: The camera

  /// Where it looks from: turn, tilt, the point it looks at (three numbers), how far away it is,
  /// and where in the picture that point is.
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
  /// How far it is tilted by hand, and how much closer or further away it is.
  private var lean: Float = 0, zoom: Float = 1

  /// The body keeps inside the free part of the picture. Light, shadow and the room go past it.
  func fill(_ size: CGSize, free: CGRect, above: Float?) {
    guard size != self.size || free != self.free || above != self.above else { return }
    let isNew = size != self.size || space == nil
    (self.size, self.free, self.above) = (size, free, above)
    measure()
    if isNew { jump() }
  }
  private var up: Float { tan(sight * .pi / 360) }
  private var slim: Float { Float(size.width / size.height) }
  /// Works out where the camera has to be for everything to fit, once for each side.
  private func measure() {
    guard !sides.isEmpty, free.width > 0, free.height > 0 else { return }
    let tall = up * Float(free.height / size.height)
    let wide = up * Float(free.width / size.height)
    // The middle of the free part, from the middle of the picture.
    let aside = Float(free.midX / size.width) * 2 - 1
    let lift = 1 - Float(free.midY / size.height) * 2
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
      var eye = Self.eye(
        side.turn, side.tilt, view.inverse.act(at), max((top + low) / 2, (right + left) / 2) - deep)
      (eye[6], eye[7]) = (aside, lift)
      return eye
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
    (around[6], around[7]) = (aside, lift)
  }
  @discardableResult private func look(after seconds: Float? = nil) -> Bool {
    table.simdEulerAngles.y = -eye[0]
    // Never from below the floor.
    let low = asin(max(-1, min(0, (Self.ground + 2 - eye[3]) / eye[5])))
    let tilt = space == nil ? eye[1] : max(eye[1], low)
    camera.simdEulerAngles.x = -tilt
    camera.simdPosition =
      Turn(angle: -eye[0], axis: V3(0, 1, 0)).act(V3(eye[2], eye[3], eye[4]))
      + Turn(angle: -tilt, axis: V3(1, 0, 0)).act(V3(0, 0, eye[5]))
    camera.camera!.projectionTransform = SCNMatrix4(lens)
    // The light on the floor ends inside the picture, however narrow that is.
    let half = Float((glow.geometry as! SCNPlane).width) / 2
    let size = min(1, up * slim * eye[5] * 0.95 / half)
    glow.simdScale = V3(size, size, 1)
    return gear?.clear(from: camera.simdPosition, after: seconds) ?? false
  }
  /// Moves the picture without turning the camera, so the body is not bent.
  private var lens: simd_float4x4 {
    let (near, far): (Float, Float) = (3, 400)
    return simd_float4x4(
      columns: (
        SIMD4(1 / (up * slim), 0, 0, 0), SIMD4(0, 1 / up, 0, 0),
        SIMD4(-eye[6], -eye[7], (far + near) / (near - far), -1),
        SIMD4(0, 0, 2 * far * near / (near - far), 0)
      ))
  }
  private var goal: Eye? {
    guard !places.isEmpty else { return nil }
    if let hand {
      var goal = around
      goal[0] = hand.turn
      goal[1] += lean
      goal[5] = min(goal[5] * zoom, 100)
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
    release()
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
  /// Looks from higher up or further down, and never from below the floor.
  func tilt(by angle: Float) {
    guard hand != nil else { return }
    lean = min(1.15, max(-0.1, lean + angle))
    if !places.isEmpty { (eye[1], lead[1], speed[1]) = (around[1] + lean, around[1] + lean, 0) }
  }
  /// More than one is closer.
  func zoom(by much: Float) {
    if hand == nil { hold() }
    zoom = min(1.9, max(0.4, zoom / much))
  }
  func hold() { turn(by: eye[0] - (hand?.turn ?? eye[0])) }
  /// Lets go, and the body keeps the speed of the finger until it has run out.
  func spin(_ speed: Float) { hand = (hand?.turn ?? eye[0], speed, turns) }

  private func release() {
    (hand, lean, zoom) = (nil, 0, 1)
    #if DEBUG
      // -eye "2.7 0.4 1" looks from there: turn, tilt and how far away.
      let eye = UserDefaults.standard.string(forKey: "eye")?.split(separator: " ")
      if let eye = eye?.compactMap({ Float($0) }), eye.count == 3, space != nil {
        (hand, lean, zoom) = ((eye[0], 0, 1_000_000), eye[1], eye[2])
      }
    #endif
  }

  /// Moves everything on. False when there is nothing left to move.
  @discardableResult func tick(_ seconds: Double) -> Bool {
    let seconds = min(max(seconds, 0), 0.05)
    let dt = Float(seconds)
    let plays = playing != nil && !isPaused
    if plays, let playing, let gear {
      clock += seconds
      body.stand(playing, after: clock, gear: gear)
      // Two repetitions are left for the side that was chosen by hand.
      if let hand, hand.spin == 0, turns > hand.since + 2 { release() }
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
  func show(
    _ move: Move?, still: Float?, kg: Double? = nil, alone: Bool = false, in place: Place? = nil
  ) {
    let first = shown == nil
    enter(place)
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
      // Behind a whole page nothing fades at an edge, so all of it has to fit.
      guard !side.close.isEmpty, space == nil else { return (side, room) }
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
    (playing, clock, isPaused) = (still == nil ? move : nil, 0, false)
    release()
    measure()
    if first || alone { jump() }
  }
  func paint(_ colours: [String: Ink], edge: Swift.Set<String>, dark: Bool) {
    let key = colours.map { "\($0)\($1)" }.sorted().joined() + edge.sorted().joined() + "\(dark)"
    guard key != painted else { return }
    painted = key
    pool.transparency = dark && lit ? 1 : 0
    if space == nil { self.key.shadowColor = Ink(white: 0, alpha: dark ? 0.55 : 0.3) }
    body.paint(colours, edge: edge, dark: dark)
  }

  // MARK: Drawn once

  static func draw(_ width: Int, _ height: Int, _ make: (CGContext) -> Void) -> CGImage {
    let context = CGContext(
      data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
      space: CGColorSpace(name: CGColorSpace.sRGB)!,
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    make(context)
    return context.makeImage()!
  }
  static func fade(_ stops: [(CGFloat, CGFloat, CGFloat)]) -> CGGradient {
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
