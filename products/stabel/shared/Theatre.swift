import SceneKit
import simd

/// Where the body stands: in the room of a place, or in a studio with one large soft lamp and a
/// floor that takes shadows.
final class Theatre {
  let scene = SCNScene(), body = Body(), camera = SCNNode()
  /// Turns under the camera, with the body and the room on it. The lamps stand still, so the side
  /// that is seen is the side that is lit.
  private let table = SCNNode(), holder = SCNNode(), lamps = SCNNode()
  private let pool = SCNMaterial(), key = SCNLight()
  private var glow = SCNNode(), load = 0.0, gear: Gear?, shown: String?, painted = ""
  private var isDark = false
  /// Whether light falls on the floor. A small picture has no room for it.
  var lit = true
  private var above: Float?
  /// The picture, and the part of it that the body keeps inside.
  private var size = CGSize(width: 1, height: 1), free = CGRect.zero
  private static let ground = Space.ground
  private let rim = SCNLight()
  private var shadow = SCNNode()
  private var space: Space?, daylight: Daylight?
  private var wear: [Wear] = [], clothes: Clothes?
  /// The exercises on each side. Nil where only one is shown.
  private let ring = Ring()
  /// What stands in front, for the ring to take over when it changes.
  private var stands: Ring.Figure?
  /// Who is wanted behind. The list may change in the middle of a turn.
  private var beside: Ring.Around?
  /// The light in the studio, where it follows the time of day.
  private var hour: Daylight?

  init() {
    let optics = SCNCamera()
    #if !os(watchOS)
      // Darker where two parts meet: under an arm, behind a knee, a foot on the floor.
      optics.screenSpaceAmbientOcclusionIntensity = 1.4
      optics.screenSpaceAmbientOcclusionRadius = 1.6
      optics.screenSpaceAmbientOcclusionDepthThreshold = 1
    #endif
    camera.camera = optics
    scene.rootNode.addChildNode(camera)
    scene.rootNode.addChildNode(table)
    scene.rootNode.addChildNode(ring.root)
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
  /// Puts the body in the room, or back in the studio.
  private func enter(_ daylight: Daylight?, _ hour: Daylight?) {
    guard daylight != self.daylight || hour != self.hour else { return }
    defer { shine() }
    self.hour = hour
    if (daylight == nil) != (self.daylight == nil) {
      space?.root.removeFromParentNode()
      space = daylight == nil ? nil : Space()
      if let space { scene.rootNode.addChildNode(space.root) }
      shadow.isHidden = space != nil
      glow.isHidden = space != nil
      sight = space == nil ? Self.narrow : Self.wide
      measure()
    }
    self.daylight = daylight
    guard let daylight, let space else {
      let look = hour?.look
      key.intensity = CGFloat(look?.key ?? 950)
      key.color = look.map { Space.ink($0.lamp) } ?? Ink.white
      rim.intensity = 450
      scene.lightingEnvironment.intensity = CGFloat((look?.around ?? 1.2) * 1.125)
      return
    }
    let look = daylight.look
    space.paint(look)
    // The colour of the wall behind them.
    scene.fogColor = Space.ink(look.seen * (daylight.isDark ? 0.66 : 0.89))
    scene.fogDensityExponent = 1
    key.color = Space.ink(look.lamp)
    key.intensity = CGFloat(look.key)
    key.shadowColor = Ink(white: 0, alpha: daylight.isDark ? 0.6 : 0.4)
    scene.lightingEnvironment.intensity = CGFloat(look.around)
  }

  /// How much the edges of the equipment catch the light, when it is not as light and dark have it.
  var gleam: Float? { didSet { shine() } }
  private func shine() {
    let much = gleam ?? ((daylight?.isDark ?? isDark) ? Finish.dark : 0)
    for root in [gear?.root, ring.root] { root.map { Finish.gleam($0, much) } }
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
    table.simdEulerAngles.y = ring.angle - eye[0]
    table.simdPosition = ring.place(ring.angle)
    let view = view(eye)
    camera.simdEulerAngles.x = -view.tilt
    camera.simdPosition = view.at
    if ring.isOn {
      // The next one is one of them until it is in front.
      let seen = ring.hold(from: home.map(self.view) ?? view, to: view)
      ring.floor.opacity = ring.isTurning ? CGFloat(seen) : 1
      table.opacity = ring.floor.opacity
    }
    // Those that wait stand in a haze, which starts behind the one in front.
    let isHazy = ring.isOn && space != nil
    scene.fogStartDistance = isHazy ? CGFloat(eye[5] + 12) : 0
    scene.fogEndDistance = isHazy ? CGFloat(eye[5] + 112) : 0
    camera.camera!.projectionTransform = SCNMatrix4(lens)
    // The light on the floor ends inside the picture, however narrow that is.
    let half = Float((glow.geometry as! SCNPlane).width) / 2
    let size = min(1, up * slim * eye[5] * 0.95 / half)
    glow.simdScale = V3(size, size, 1)
    return gear?.clear(from: camera.simdPosition, after: seconds) ?? false
  }
  private func view(_ eye: Eye) -> Ring.View {
    // Never from below the floor.
    let low = asin(max(-1, min(0, (Self.ground + 2 - eye[3]) / eye[5])))
    let tilt = space == nil ? eye[1] : max(eye[1], low)
    return Ring.View(
      at: Turn(angle: -eye[0], axis: V3(0, 1, 0)).act(V3(eye[2], eye[3], eye[4]))
        + Turn(angle: -tilt, axis: V3(1, 0, 0)).act(V3(0, 0, eye[5])), tilt: tilt)
  }
  /// Those that wait stand as they are seen from the first side of the exercise.
  private var home: Eye? {
    guard ring.isTurning, let start else { return places.first }
    return ring.done < 0.5 ? start.home : eye
  }
  /// Where the camera was when a turn began, and where the first side of that exercise is seen from.
  private var start: (eye: Eye, home: Eye)?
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
    let travels = change != nil
    let circles = ring.isTurning
    if circles {
      ring.go(on: dt)
      body.fade(ring.pale)
      if !ring.isTurning, ring.settle(beside, body), let playing, let gear {
        body.stand(playing, after: clock, gear: gear)
        shine()
      }
    } else if travels {
      go(on: dt)
    } else if plays, let playing, let gear {
      clock += seconds
      body.stand(playing, after: clock, gear: gear)
      snore?.rise(from: head, after: Float(clock))
      // Two repetitions are left for the side that was chosen by hand.
      if let hand, hand.spin == 0, turns > hand.since + 2 { release() }
    }
    if let hand, hand.spin != 0 {
      let slower = abs(hand.spin) < 0.03 ? 0 : hand.spin * exp(-3.4 * dt)
      let step = hand.spin * dt
      (eye[0], lead[0]) = (eye[0] + step, lead[0] + step)
      self.hand = (hand.turn + step, slower, turns)
    }
    guard let goal else { return plays || travels || circles }
    if circles, hand == nil, let start {
      // The camera stands still, but for going back to the first side, until the next one is nearly
      // in front.
      let (back, on) = (Ring.ease(ring.done * 2), Ring.ease(ring.done * 2 - 1))
      eye = start.eye + (start.home - start.eye) * back + (goal - start.home) * on
      (lead, speed) = (eye, .zero)
      look(after: dt)
      return true
    }
    let stiff: Float = hand == nil ? 6.5 : 9
    lead += (goal - lead) * (1 - exp(-stiff * 1.6 * dt))
    speed += ((lead - eye) * stiff * stiff - speed * 2 * stiff) * dt
    eye += speed * dt
    let left = goal - eye
    let rests = (left * left).sum() < 1e-6 && (speed * speed).sum() < 1e-6
    if rests { (eye, lead, speed) = (goal, goal, .zero) }
    let opens = look(after: dt)
    return plays || travels || circles || opens || !rests || (hand?.spin ?? 0) != 0
  }

  // MARK: What is shown

  private var playing: Move?, clock = 0.0
  private var snore: Snore?
  private var head: V3 { body.bones["head"]!.simdConvertPosition(.zero, to: holder) }
  var isPaused = false
  /// How many repetitions are done. The camera goes on while the body rests between two.
  private var turns: Int { playing.map { Int((clock + $0.rest) / $0.whole) } ?? 0 }

  /// Alone means the camera keeps to that one position, as in a still picture. Calm means that
  /// one exercise is replaced by the next at once.
  func show(
    _ move: Move?, still: Float?, kg: Double? = nil, alone: Bool = false, calm: Bool = false,
    wear: [Wear] = [], in daylight: Daylight? = nil, hour: Daylight? = nil,
    around: Ring.Around? = nil
  ) {
    let first = shown == nil
    enter(daylight, hour)
    space?.root.simdPosition.y = Space.ground - (around == nil ? 0 : Ring.high)
    // The lamp reaches the others too, when they are near.
    key.orthographicScale = around == nil ? 14 : 30
    lamps.simdPosition.z = around == nil ? 0 : -12
    let kg = kg ?? move?.kg ?? 0
    defer { load = kg }
    let key = "\(move?.name ?? "") \(still ?? -1)"
    let isDressed = wear == self.wear
    (self.wear, beside) = (wear, around)
    guard key != shown else {
      if !isDressed {
        clothes?.remove()
        clothes = Clothes(wear, on: body)
      }
      if kg != load {
        change?.comes.grow(1)
        if let gear {
          ring.loads(gear) { gear.load(kg, over: 0.45) }
          gear.clear(from: camera.simdPosition)
        }
        shine()
        stands?.kg = kg
      }
      if ring.settle(around, body), let move, let gear {
        body.stand(move, at: still ?? 0, gear: gear)
        shine()
        look()
      }
      return
    }
    shown = key
    let next = move ?? .standing
    var cuts = first || alone || calm || still != nil && move != nil
    if !cuts, ring.isOn, let around, let stands, let gear {
      // The ring takes over the one in front as it is, and the next one comes round whole.
      ring.turn(
        from: stands, body, gear, side: eye[0], middle: holder.simdPivot.columns.3.z, to: next,
        around)
      self.gear = nil
      // The same places, from the side that the next one is seen from.
      let same = { (one: Eye) -> Eye in
        let turn = Turn(angle: next.sides[0].turn - one[0], axis: V3(0, 1, 0))
        let at = turn.act(V3(one[2], one[3], one[4]))
        return Eye(next.sides[0].turn, one[1], at.x, at.y, at.z, one[5], one[6], one[7])
      }
      start = (same(eye), same(places.first ?? eye))
      eye = start!.eye
      (lead, speed, cuts) = (eye, .zero, true)
    }
    change?.snore?.leave(1)
    let gone = snore
    if cuts { gone?.leave(1) }
    snore = next.sleeps ? Snore() : nil
    if let snore {
      snore.paint(dark: isDark)
      holder.addChildNode(snore.root)
    }
    let (left, stood) = (whole, Stance(body, in: holder))
    var leaves = change?.leaves ?? []
    if let comes = change?.comes ?? gear.map({ Growth($0.root) }) { leaves.append(comes) }
    if cuts { leaves.forEach { $0.root.removeFromParentNode() } }
    change?.off?.remove()
    change = nil
    let worn = clothes
    if !isDressed {
      clothes = Clothes(wear, on: body)
      if cuts { worn?.remove() }
    }
    let tools = Gear(next, kg: kg)
    if around != nil { Ring.sign(tools) }
    gear = tools
    holder.addChildNode(tools.root)
    shine()
    let poses: [Float] = move == nil ? [0] : alone ? [still ?? 0] : [0, 0.25, 0.5, 0.75, 1]
    var parts: [[String: V3]] = []
    var room = poses.flatMap { at -> [V3] in
      body.stand(next, at: at, gear: tools)
      parts.append(body.bones.mapValues { $0.simdConvertPosition(.zero, to: holder) })
      return body.outline(in: holder) + tools.outline(in: holder)
        + (next.sleeps ? Snore.room(from: head) : [])
    }
    // It turns about its own middle.
    let deep = room.map(\.z)
    let middle = V3(0, 0, move == nil ? 0 : (deep.min()! + deep.max()!) / 2)
    let from = holder.simdPivot.columns.3
    holder.simdPivot.columns.3 = SIMD4(middle, 1)
    whole = room
    room = room.map { $0 - middle }
    let shown = move == nil || alone ? [Side(turn: asked)] : next.sides
    sides = shown.map { side in
      // Behind a whole page nothing fades at an edge, so all of it has to fit.
      guard !side.close.isEmpty, space == nil else {
        return (side, room + (around == nil ? [] : [Ring.edge(side.turn)]))
      }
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
    if still != nil { snore?.rise(from: head, after: Snore.still) }
    (playing, clock, isPaused) = (still == nil ? move : nil, 0, false)
    release()
    if !cuts {
      body.keep()
      if !isDressed { clothes?.put(on: 0) }
      let comes = Growth(tools.root)
      comes.grow(0)
      let to = Stance(body, in: holder)
      // It gets down and up again the way people do, and not by floating.
      var over: Stance?
      if next.main.isEmpty, stood.isLow(body) || to.isLow(body) {
        body.stand(.crouching, at: 0)
        over = Stance(body, in: holder)
      }
      change = Change(
        leaves: leaves, comes: comes, from: stood, over: over, to: to, pivot: from,
        middle: holder.simdPivot.columns.3, sides: sides, off: isDressed ? nil : worn, snore: gone)
      // Both exercises fit until the body has arrived.
      let before = V3(from.x, from.y, from.z)
      sides = [(sides[0].side, left.map { $0 - before } + whole.map { $0 - middle })]
      go(on: 0)
    }
    measure()
    if first || alone { jump() }
    stands = move.map { Ring.Figure(move: $0, kg: kg) }
    if ring.isTurning {
      body.pale()
      ring.brings(body, tools, in: holder, middle: holder.simdPivot.columns.3.z)
      body.fade(ring.pale)
    }
    if ring.settle(around, body), let move {
      body.stand(move, at: still ?? 0, gear: tools)
      if change != nil { go(on: 0) }
      shine()
      look()
    }
  }

  // MARK: From one exercise to the next

  /// The equipment draws back into itself, the body goes where the next exercise begins, and the
  /// new equipment grows up around it. One after the other, so the body never meets any of it.
  private struct Change {
    var leaves: [Growth], comes: Growth, from: Stance, over: Stance?, to: Stance
    var pivot: SIMD4<Float>, middle: SIMD4<Float>
    /// Where the camera goes when the body has arrived.
    var sides: [(side: Side, room: [V3])]?
    /// What is taken off on the way.
    var off: Clothes?, snore: Snore?
    var clock: Float = 0
    var travel: Float { over == nil ? 0.9 : 1.8 }
    static let leave: Float = 0.5, come: Float = 0.7
  }
  private var change: Change?
  /// All the room the exercise takes.
  private var whole: [V3] = []
  private func go(on dt: Float) {
    guard var now = change else { return }
    now.clock += dt
    now.snore?.leave(min(1, now.clock / Change.leave))
    for one in now.leaves { one.grow(one.grown - dt / Change.leave) }
    now.leaves.removeAll {
      if $0.grown <= 0 { $0.root.removeFromParentNode() }
      return $0.grown <= 0
    }
    // The first and the last of the way are so slow that they may overlap with the equipment.
    let start = Change.leave * 0.8
    let x = max(0, min(1, (now.clock - start) / now.travel))
    let t = x * x * x * (10 - 15 * x + 6 * x * x)
    now.from.mix(now.to, t, over: now.over, on: body, in: holder)
    holder.simdPivot.columns.3 = simd_mix(now.pivot, now.middle, SIMD4(repeating: t))
    body.fade(1 - t)
    if let off = now.off { off.put(on: min(off.on, 1 - t)) }
    if let clothes, clothes.on < 1 { clothes.put(on: max(clothes.on, t)) }
    if t == 1 {
      now.off?.remove()
      now.off = nil
    }
    if t > 0.7, let sides = now.sides {
      (self.sides, now.sides) = (sides, nil)
      measure()
    }
    if x > 0.85 { now.comes.grow(now.comes.grown + dt / Change.come) }
    change = now.comes.grown < 1 ? now : nil
  }
  func paint(_ colours: [String: Ink], edge: Swift.Set<String>, dark: Bool) {
    let key = colours.map { "\($0)\($1)" }.sorted().joined() + edge.sorted().joined() + "\(dark)"
    guard key != painted else { return }
    painted = key
    pool.transparency = dark && lit ? 1 : 0
    if space == nil { self.key.shadowColor = Ink(white: 0, alpha: dark ? 0.55 : 0.3) }
    body.paint(colours, edge: edge, dark: dark)
    isDark = dark
    shine()
    snore?.paint(dark: dark)
    if change == nil, !ring.isTurning { body.fade(0) }
    Ring.paint(dark: dark)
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

/// How the body stands: every bone where it is now.
private struct Stance {
  var bones: [String: (turn: Turn, place: V3)], low: Float
  init(_ body: Body, in node: SCNNode) {
    bones = body.bones.mapValues { ($0.simdOrientation, $0.simdPosition) }
    low = Self.low(body, node)
  }
  private static func low(_ body: Body, _ node: SCNNode) -> Float {
    body.outline(in: node, every: 23).map(\.y).min()!
  }
  /// Sits, or lies.
  func isLow(_ body: Body) -> Bool { bones["hips"]!.place.y < body.rest["hips"]!.y - 3 }
  /// Part of the way to another one. Halfway it always stands on the floor, so it never flies.
  func mix(_ other: Stance, _ t: Float, over: Stance? = nil, on body: Body, in node: SCNNode) {
    for (name, bone) in body.bones {
      let (a, b) = (bones[name]!, other.bones[name]!)
      let far = V3(repeating: t)
      guard let c = over?.bones[name] else {
        bone.simdOrientation = simd_slerp(a.turn, b.turn, t)
        bone.simdPosition = simd_mix(a.place, b.place, far)
        continue
      }
      // Halfway it is where the other one is, and it goes there and away without stopping.
      let near = max(0, 1 - 2 * abs(t - 0.5))
      let pull = near * near * (3 - 2 * near)
      bone.simdOrientation = simd_slerp(simd_slerp(a.turn, b.turn, t), c.turn, pull)
      bone.simdPosition = simd_mix(
        simd_mix(a.place, b.place, far), c.place, V3(repeating: pull))
    }
    guard t > 0, t < 1 else { return }
    // The arms open on the way, so the hands go around the body. They leave and arrive forwards or
    // backwards, whichever side of the body they are on, and are out to the sides in between.
    let ends = (2 * t - 1) * (2 * t - 1)
    let swing = 1 - ends * ends
    let front = body.bones["chest"]!.simdConvertVector(V3(0, 0, 1), to: node)
    let places = ["L", "R"].map { body.bones["arm" + $0]!.simdConvertPosition(.zero, to: node) }
    for (side, out) in [("L", places[0] - places[1]), ("R", places[1] - places[0])] {
      let arm = body.bones["arm" + side]!
      let above = arm.parent!
      let fore = body.bones["fore" + side]!
      fore.simdOrientation = simd_slerp(
        fore.simdOrientation, Turn(angle: 0, axis: V3(0, 1, 0)), 0.6 * swing)
      let hand = body.bones["hand" + side]!.simdConvertPosition(.zero, to: above)
      let line = unit(hand - arm.simdPosition)
      let ahead = simd_dot(line, unit(above.simdConvertVector(front, from: node)))
      let lean = max(-1, min(1, 3 * ahead)) * (0.3 + 5 * ends)
      let way = unit(above.simdConvertVector(unit(out) + lean * front, from: node))
      let angle = min(1.6 * swing, acos(max(-1, min(1, simd_dot(line, way)))))
      guard angle > 0.001 else { continue }
      arm.simdOrientation =
        Turn(angle: angle, axis: unit(simd_cross(line, way))) * arm.simdOrientation
    }
    let air = (low + (other.low - low) * t - Space.ground) * (1 - 2 * t) * (1 - 2 * t)
    body.bones["hips"]!.simdPosition.y += Space.ground + air - Self.low(body, node)
  }
}

/// Equipment that grows up from the floor: bars from the middle and out, then what is on them.
/// Each part keeps inside its own shape all the way, so it never goes through anything.
private final class Growth {
  let root: SCNNode
  private(set) var grown: Float = 1
  private var parts:
    [(node: SCNNode, place: V3, scale: V3, along: V3?, shift: V3, when: ClosedRange<Float>)] = []

  init(_ root: SCNNode) {
    self.root = root
    root.enumerateHierarchy { node, _ in
      guard let shape = node.geometry, let up = node.parent else { return }
      let size = V3(shape.boundingBox.max) - V3(shape.boundingBox.min)
      let round = !(shape is SCNBox)
      // A disc and a ball grow from the middle, and everything else along its length.
      let disc = round && size.y <= size.x * 1.01
      let axis =
        round || size.y >= max(size.x, size.z)
        ? V3(0, 1, 0) : size.x > size.z ? V3(1, 0, 0) : V3(0, 0, 1)
      let half = node.simdOrientation.act(axis * node.simdScale) * simd_dot(size, axis) / 2
      let line = up.simdConvertVector(half, to: root)
      let middle = node.simdConvertPosition(.zero, to: root)
      var top = node
      while let next = top.parent, next !== root { top = next }
      let isHeld = top.childNodes.first?.name?.hasPrefix("part") != true
      // What is held grows out from its own middle, and the rest up from the floor.
      let out = simd_dot(middle - top.simdPosition, unit(line)) / simd_length(line)
      let way: Float =
        disc
        ? 0
        : isHeld
          ? abs(out) > 0.9 ? (out > 0 ? 1 : -1) : 0
          : abs(line.y) > 0.5 * simd_length(line) ? (line.y > 0 ? 1 : -1) : 0
      let begin = min(1, max(0, middle.y - Space.ground) / 20) * 0.36
      let when =
        !isHeld ? begin...(begin + 0.4) : disc ? 0.7...1 : way == 0 ? 0.3...0.6 : 0.58...0.78
      parts.append(
        (node, node.simdPosition, node.simdScale, disc ? nil : axis, -half * way, when))
    }
  }
  /// Zero is gone and one is all there.
  func grow(_ t: Float) {
    grown = max(0, min(1, t))
    for part in parts {
      let x = max(
        0, min(1, (grown - part.when.lowerBound) / (part.when.upperBound - part.when.lowerBound)))
      let size = x * x * (3 - 2 * x)
      part.node.isHidden = size < 0.002
      part.node.simdScale =
        part.scale * (part.along.map { V3(repeating: 1) - $0 * (1 - size) } ?? V3(repeating: size))
      part.node.simdPosition = part.place + part.shift * (1 - size)
    }
  }
}
