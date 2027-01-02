import simd

/// Movements put together from words, as in "press incline dumbbells neutral". The first word is the
/// pattern and the rest say how. A word the pattern does not know gives no movement, so nothing is
/// shown that nobody has thought through.
enum Patterns {
  static func move(_ key: String) -> Move? {
    var words = Words(key)
    guard let make = all[words.first()] else { return nil }
    let held = words.has("hold")
    let tempo = words.one(of: ["fast", "slow"], or: "")
    let paused = words.has("pause")
    guard var move = make(&words), words.isEmpty else { return nil }
    move.name = key
    move.helps.removeAll(where: move.main.contains)
    if [.goblet, .plate, .ball].contains(move.kit) {
      // Too thick to close the hands around.
      if move.from.fist > 0.5 { move.from.fist = 0.52 }
      if move.to.fist > 0.5 { move.to.fist = 0.52 }
      for i in move.keys.indices where move.keys[i].1.fist > 0.5 { move.keys[i].1.fist = 0.52 }
      for i in move.back.indices where move.back[i].1.fist > 0.5 { move.back[i].1.fist = 0.52 }
    }
    if move.from.arm.hand == crossed.hand, move.from.arm.near,
      move.from.right.first?.arm.hand ?? crossed.hand == crossed.hand
    {
      // One forearm lies over the other.
      move.from.other { $0.arm.hand! += V3(0.4, -0.8, 0.9) }
      move.to.other { $0.arm.hand! += V3(0.4, -0.8, 0.9) }
    }
    if let load = kept(move, key) {
      let keep = { (pose: inout Pose) in
        pose.clear = load
        for i in pose.right.indices { pose.right[i].clear = load }
      }
      keep(&move.from)
      keep(&move.to)
      for i in move.keys.indices { keep(&move.keys[i].1) }
      for i in move.back.indices { keep(&move.back[i].1) }
    }
    if held {
      // Nobody is quite still: the back lifts a little with each breath.
      move.from = move.to
      (move.keys, move.back, move.loops) = ([], [], false)
      if move.bench == nil { move.to.bend -= 1.2 }
      move.to.head += 1
      (move.lower, move.lift) = (2, 2.4)
    }
    if tempo == "fast" { (move.lower, move.lift) = (move.lower * 0.6, move.lift * 0.6) }
    if tempo == "slow" { (move.lower, move.lift) = (4, 3) }
    if paused { move.stay = 1.4 }
    return move
  }
  /// What has to be kept out of the legs and the head. A bar on the hips lies there on purpose.
  static func kept(_ move: Move, _ key: String) -> (kit: Kit, size: Float)? {
    guard !move.carries, !["bridge", "thrust"].contains(key.prefix { $0 != " " }) else {
      return nil
    }
    switch move.kit {
    case .dumbbell, .dumbbells: return (move.kit, 0.86 * Float(cbrt(max(move.kg, 1) / 36)))
    case .kettlebell, .kettlebells:
      return (move.kit, 0.95 * Float(cbrt(max(move.kg, 4) / 16)))
    case .barbell, .curved, .stick: return (move.kit, 0.15)
    case .none:
      let bar = move.parts.contains {
        if case .roll = $0.form, case .hands = $0.on { true } else { false }
      }
      let cord = move.parts.contains {
        guard case .stick(let radius, _, _) = $0.form, radius < 0.1 else { return false }
        switch $0.on {
        case .hand, .hands: return true
        default: return false
        }
      }
      return cord ? (bar ? .stick : .none, 0.15) : nil
    default: return nil
    }
  }
  typealias Make = @MainActor (inout Words) -> Move?
  static let all: [String: Make] = upper.merging(lower) { a, _ in a }
    .merging(core) { a, _ in a }.merging(cardio) { a, _ in a }.merging(jumps) { a, _ in a }.merging(
      power
    ) { a, _ in a }.merging(stretches) { a, _ in a }.merging(straps) { a, _ in a }
    .merging(gym) { a, _ in a }.merging(variants) { a, _ in a }

  /// The words of a name, used up one by one.
  struct Words {
    private var left: [Substring]
    init(_ key: String) { left = key.split(separator: " ") }
    var isEmpty: Bool { left.isEmpty }
    mutating func first() -> String { left.isEmpty ? "" : String(left.removeFirst()) }
    mutating func has(_ word: String) -> Bool {
      guard let i = left.firstIndex(where: { $0 == word }) else { return false }
      left.remove(at: i)
      return true
    }
    mutating func one(of words: [String], or other: String) -> String {
      for word in words where has(word) { return word }
      return other
    }
  }

  /// Where the body is while the arms work.
  struct Base {
    var pose = Pose()
    var parts: [Part] = []
    var bench: Float?
    var turn: Float = 0.7
    var sides = [Side(turn: 1.5)]

    func move(_ from: Arm, _ to: Arm, _ main: [String], _ helps: [String]) -> Move {
      var (a, b) = (pose, pose)
      a.arm = from
      b.arm = to
      return move(a, b, main, helps)
    }
    func move(_ from: Pose, _ to: Pose, _ main: [String], _ helps: [String]) -> Move {
      var m = Move(name: "", from: from, to: to, bench: bench, main: main, helps: helps, turn: turn)
      m.parts = parts
      m.more = sides
      return m
    }
  }
}

extension Arm {
  /// Hangs beside the body with a loose hand.
  static let loose = Arm(
    upper: V3(0.22, -1, -0.02), fore: V3(0.12, -1, 0.22), elbow: V3(0.3, 0, -1),
    grip: V3(0.04, -1, 0.14), palm: V3(-1, -0.1, -0.1))
  /// Held at a place that follows the chest.
  static func near(_ hand: V3, elbow: V3, grip: V3, palm: V3, along: V3? = nil) -> Arm {
    var arm = Arm.at(hand, elbow: elbow, grip: grip, palm: palm, onChest: true, along: along)
    arm.near = true
    return arm
  }
}

extension Pose {
  /// The same with left and right swapped.
  var mirrored: Pose {
    var (p, l) = (self, self)
    l.right = []
    if let r = right.first {
      (p.arm, p.fist, p.foot, p.knee, p.toe, p.ball, p.out, p.leg) =
        (r.arm, r.fist, r.foot, r.knee, r.toe, r.ball, r.out, r.leg)
    }
    p.right = right.isEmpty ? [] : [l]
    (p.twist, p.side, p.yaw, p.roll, p.look) = (-twist, -side, -yaw, -roll, -look)
    p.tilt = -tilt
    p.hips.x = -hips.x
    return p
  }
  /// The other side gets its own arm or leg.
  mutating func other(_ change: (inout Pose) -> Void) {
    var r = right.first ?? self
    r.right = []
    change(&r)
    right = [r]
  }

  /// Straight from the ankles up, at this slope.
  static func plank(ankle: V3, lean: Float) -> Pose {
    var p = Pose()
    p.lean = lean
    let (hip, foot) = (V3(0, 1.31, 0.07), V3(1.96, -7.46, 0.19))
    let turned = about(V3(1, 0, 0), lean).act(V3(0, foot.y, foot.z) - hip)
    p.hips = V3(0, ankle.y, ankle.z) - hip - turned
    p.foot = ankle
    p.knee = about(V3(1, 0, 0), lean).act(V3(0, 0, 1))
    return p
  }
  /// The same from the knees up, with the shins along the floor.
  static func kneeling(knee: V3, lean: Float) -> Pose {
    var p = Pose()
    p.lean = lean
    let (hip, joint) = (V3(0, 1.31, 0.07), V3(1.05, 0.95, 0))
    let up = V3(knee.x - joint.x, 0, 0)
    let drop = (Room.thigh * Room.thigh - simd_length_squared(up)).squareRoot()
    let turned = about(V3(1, 0, 0), lean).act(V3(0, joint.y - drop, joint.z) - hip)
    p.hips = V3(0, knee.y, knee.z) - hip - turned
    p.foot = knee + V3(0, -0.12, -4.24)
    p.knee = V3(0, -1, 0.4)
    p.toe = 172
    return p
  }
}

// MARK: What stands in the room

extension Room {
  /// A part the other way round: what stood in front stands to the left.
  static func aside(_ parts: [Part]) -> [Part] {
    let turn = { (v: V3) in V3(v.z, v.y, -v.x) }
    return parts.flatMap { part in
      (part.pair ? [Float(1), -1] : [1]).map { side in
        let own = { (v: V3) in turn(V3(v.x * side, v.y, v.z)) }
        var new = part
        new.pair = false
        if case .weight = part.on { new.at = turn(part.at) } else { new.at = own(part.at) }
        new.yaw = part.yaw * side + 90
        switch part.form {
        case .beam(let thick, let end): new.form = .beam(thick, to: own(end))
        case .stick(let thick, .room, let end): new.form = .stick(thick, to: .room, own(end))
        default: break
        }
        return new
      }
    }
  }
  /// A tower of weights whose cable comes out at this height, in front of the body or to its left.
  /// Minus is behind it.
  static func tower(ahead: Float = 0, left: Float = 0, y: Float, steep: Bool = false)
    -> ([Part], V3)
  {
    let away = left != 0 ? left : ahead
    let sign: Float = away < 0 ? -1 : 1
    var (parts, end): ([Part], V3)
    if y > 5 {
      parts = high(away + 2.6 * sign, top: y + 0.5, over: away, slack: -1)
      end = V3(0, y, away)
    } else {
      (parts, end) = under(
        away + 1.05 * sign, top: max(y + 2.5, 0), y: y, out: -sign, steep: steep, slack: -1)
    }
    guard left != 0 else { return (parts, end) }
    return (aside(parts), V3(end.z, end.y, -end.x))
  }
  /// A post that an elastic is tied to.
  static func post(ahead: Float = 0, left: Float = 0, y: Float) -> ([Part], V3) {
    let away = left != 0 ? left : ahead
    let sign: Float = away < 0 ? -1 : 1
    let z = away + 0.4 * sign
    var parts = [beam(V3(0, low, z), V3(0, max(y + 1, -2), z), 0.5, far: true), foot(z)]
    parts[1].far = true
    parts.append(beam(V3(0, low, z - 1), V3(0, low, z + 1), far: true))
    let end = V3(0, y, away + 0.2 * sign)
    return left != 0 ? (aside(parts), V3(end.z, end.y, 0)) : (parts, end)
  }
  /// A pole on each side to tie an elastic to.
  static func poles(_ at: V3) -> [Part] {
    [
      beam(V3(at.x, low, at.z - 0.3), V3(at.x, at.y + 1, at.z - 0.3), 0.4, pair: true, far: true),
      beam(V3(at.x - 1, low, at.z - 0.3), V3(at.x + 1, low, at.z - 0.3), pair: true, far: true),
      beam(V3(at.x, low, at.z - 1.3), V3(at.x, low, at.z + 1), pair: true, far: true),
    ]
  }
  /// What is held, and the cable or elastic from it.
  static func held(_ grip: String, to end: V3, band: Bool = false) -> [Part] {
    let (thick, look): (Float, Part.Look) = band ? (0.09, .band) : (0.05, .steel)
    func cord(_ on: Part.Spot, pair: Bool) -> Part {
      Part(form: .stick(thick, to: .room, end), on: on, at: .zero, look: look, pair: pair)
    }
    switch grip {
    case "bar":
      return [
        Part(form: .roll(Grip.radius, 5.4), on: .hands, at: .zero, look: .steel),
        cord(.hands, pair: false),
      ]
    case "rope": return rope(to: end)
    case "one":
      var handle = handles
      handle.pair = false
      return [
        Part(
          form: .stick(0.15, to: .fist, V3(-0.75, 0, 0)), on: .fist, at: V3(0.75, 0, 0),
          look: .frame), cord(.hand, pair: false),
      ]
    case "close":
      return [
        handles,
        Part(
          form: .stick(0.12, to: .hands, .zero), on: .fist, at: V3(0.7, 0, 0), look: .steel,
          pair: true), cord(.hands, pair: false),
      ]
    default: return [handles, cord(.hand, pair: true)]
    }
  }
  /// Two towers with a pulley at this height, one on each side, or only the left one.
  /// With `far` off the picture is made small enough to show them.
  static func flanks(x: Float, z: Float, y: Float, one: Bool = false, far: Bool = true) -> [Part] {
    let top = max(y + 1, 0)
    return [-0.95, 0.95].flatMap { d in
      [
        beam(V3(x, low, z + d), V3(x, top, z + d), pair: !one, far: far),
        beam(V3(x - 1.5, low, z + d), V3(x + 1.5, low, z + d), pair: !one, far: far),
      ]
    } + [
      beam(V3(x, top, z - 0.95), V3(x, top, z + 0.95), pair: !one, far: far),
      beam(V3(x, low, z - 0.95), V3(x, low, z + 0.95), pair: !one, far: far),
      beam(V3(x, y, z - 0.95), V3(x, y, z + 0.95), pair: !one, far: far),
    ]
  }
  /// The bar of a rig with its posts.
  static func rig(_ y: Float, z: Float = 0) -> [Part] {
    [
      Part(
        form: .stick(Grip.radius, to: .room, V3(-7.2, y, z)), at: V3(7.2, y, z), look: .steel),
      beam(V3(7.2, low, z), V3(7.2, y + 0.4, z), 0.5, pair: true, far: true),
      beam(V3(7.2, low, z - 4.5), V3(7.2, low, z + 4.5), pair: true, far: true),
    ]
  }
  /// The posts of a bar that only goes straight up and down.
  static func guides(_ z: Float, back: Float = -5) -> [Part] {
    var rod = Part(
      form: .stick(0.14, to: .room, V3(5.6, 13, z)), at: V3(5.6, low, z), look: .steel, pair: true)
    rod.far = true
    return [
      rod,
      beam(V3(5.6, 13, z), V3(5.6, 13, z + back), 0.4, pair: true, far: true),
      beam(V3(5.6, low, z + back), V3(5.6, 13, z + back), 0.5, pair: true, far: true),
      beam(V3(-5.6, 13, z + back), V3(5.6, 13, z + back), 0.4, far: true),
      beam(V3(5.6, low, z - 5.5), V3(5.6, low, z + 5.5), 0.5, pair: true, far: true),
      beam(V3(-5.6, low, z + back), V3(5.6, low, z + back), 0.4, far: true),
    ].map {
      var part = $0
      part.axle = true
      return part
    }
  }
  static func box(_ size: V3, _ at: V3) -> Part {
    Part(form: .box(size), at: V3(at.x, floor + size.y / 2, at.z), look: .frame)
  }
  static func mat(_ from: Float, _ to: Float) -> Part {
    Part(form: .box(V3(6, 0.08, to - from)), at: V3(0, floor - 0.02, (from + to) / 2))
  }
  /// Two straps from one place above, with a handle in each hand.
  static func straps(_ z: Float, y: Float = 13, x: Float = 0.35) -> [Part] {
    [
      handles,
      Part(
        form: .stick(0.07, to: .room, V3(x, y, z)), on: .hand, at: .zero, look: .band,
        pair: true),
    ] + rig(y, z: z)
  }
}
