import Driving
import Foundation

/// A weight on a spring.
struct Spring: Equatable, Sendable {
  /// How hard it is pulled, in radians a second, and how soon it rests. At 1 it never goes past.
  struct Kind: Sendable {
    let pace: Float
    let rest: Float
    /// The body of the car, a thing that is fastened, and what must be exact.
    static let body = Kind(pace: 18, rest: 0.45)
    static let thing = Kind(pace: 26, rest: 0.4)
    static let exact = Kind(pace: 28, rest: 1)
  }

  private(set) var x: Float = 0
  var speed: Float = 0

  init(at x: Float = 0, speed: Float = 0) { (self.x, self.speed) = (x, speed) }

  mutating func pull(to goal: Float, _ kind: Kind, within limits: ClosedRange<Float> = -.infinity ... .infinity, step: Double) {
    // Small steps of its own, so that it is the same at any number of frames a second.
    let count = Int((min(step, 2) * 240).rounded(.up))
    guard count > 0 else { return }
    let time = Float(min(step, 2)) / Float(count)
    for _ in 0..<count {
      speed += ((goal - x) * kind.pace * kind.pace - 2 * kind.rest * kind.pace * speed) * time
      x = max(limits.lowerBound, min(limits.upperBound, x + speed * time))
    }
    if abs(goal - x) < 0.0005, abs(speed) < 0.02 { self = Spring(at: goal) }
  }
}

/// How the car stands, apart from where it is. Metres and radians. It knows nothing about what the car looks like.
struct Stance: Equatable, Sendable {
  /// What is screwed on the car, as it is now.
  struct Part: Equatable, Sendable {
    /// How far it is from its place, on the way it comes, and how far the nuts that hold it have left to turn.
    var (away, screws): (Float, Float) = (0, 0)
    /// How far it gives way where it is fastened.
    var give: Float = 0
    /// How much more it shines.
    var shine: Float = 0
    /// When it has let go: how much of the way down to the stone it is, how far out, and how far it is tipped.
    var (fallen, out, tipped): (Float, Float, Float) = (0, 0, 0)

    init(away: Float = 0, screws: Float = 0, give: Float = 0) { (self.away, self.screws, self.give) = (away, screws, give) }

    /// How much of the way it has left, from 1 to 0.
    var left: Float { away / Motion.far }
  }
  struct Gone: Equatable, Sendable {
    let change: Change
    /// The car as it was.
    let game: Game
    var part = Part()
  }

  /// The body on its springs: up, the nose down, over to the left and turned to the right. The wheels stay on the road.
  var (heave, nose, lean, yaw): (Float, Float, Float, Float) = (0, 0, 0, 0)
  /// How far the wheels hang down from it in the air, and how far those in front are turned to the right.
  var (hang, steer): (Float, Float) = (0, 0)
  /// How much the lamps at the back shine, to the left and to the right.
  var lamps = SIMD2(repeating: Motion.lamp)
  /// After a fall that Priority took some of: how much of its airbag is blown up, from 0 to 1.
  var airbag: Float = 0
  /// After a fall that Towing took: how far over the road the car hangs, in metres, and how far over the car its hook is. There is no
  /// chain without a hook.
  var (lift, hook): (Float, Float?) = (0, nil)
  var parts: [Change: Part] = [:]
  var leaving: [Gone] = []

  init(parts: [Change: Part] = [:]) { self.parts = parts }
}

/// The small movements of the car. It reads the game and never changes it. With Reduce Motion nothing swings, and what must be
/// known is told by where things are.
struct Motion: Sendable {
  /// How far away a part that is bought begins, and where the nuts take over.
  static let far: Float = 3.4
  private static let near: Float = 0.24
  /// Seconds until the nuts take over, until the part is fast, and until what fell off is gone.
  private static let comes = 0.28
  static let fast = 0.46
  private static let gone = 0.62
  /// Seconds until a car that is towed is down on the road, and how high up it hangs at first.
  private static let (lowered, hangs): (Double, Float) = (0.18, 1.1)
  /// How long a part that works shines.
  private static let shines = 0.28
  /// How much the lamps at the back shine as usual, and when they are dark and lit.
  static let lamp: Float = 0.4
  private static let (dark, lit): (Float, Float) = (0.05, 1)
  /// The body never goes further, or it would be on the road.
  private static let heaves: ClosedRange<Float> = -0.2...0.12

  private(set) var stance = Stance()
  private var (heave, nose, lean, yaw) = (Spring(), Spring(), Spring(), Spring())
  private var (hang, steer) = (Spring(), Spring())
  private var lamps = [Spring(at: lamp), Spring(at: lamp)]
  private var gives: [Change: (spring: Spring, kind: Spring.Kind)] = [:]
  /// The game in the last frame on the road, and in the workshop.
  private var driven: Game?
  private var stood: (game: Game, bench: Bench)?
  private var arrivals: [Change: Double] = [:]
  private var departures: [(gone: Stance.Gone, falls: Bool, since: Double)] = []
  /// What was touched, and how long ago.
  private var answer: (change: Change, since: Double)?
  /// What works right now, and seconds since. Below 0 it is about to.
  private var works: [Change: Double] = [:]
  private var sinceBoost = Double.infinity
  /// What took the last fall, and seconds since.
  private var helped: (by: Change, since: Double)?
  private var waited = 0.0
  /// Seconds the lamps stay lit after the car was let go.
  private var litFor = 0.0

  /// Down on its springs, in metres a second.
  private mutating func push(_ much: Float, nose tip: Float = 0) {
    heave.speed -= much
    nose.speed += tip
  }

  // MARK: On the road

  /// `thumbs` says which of them are down, while the car waits for them.
  mutating func drive(_ game: Game, thumbs: (left: Bool, right: Bool)?, step: Double, isStill: Bool) {
    stood = nil
    let last = driven ?? game
    driven = game
    let (slide, ahead) = (Float(game.slide), max(Float(game.speed), 12))
    let slip = atan2(slide, ahead)
    let isDown = game.isOnPlatform
    if !isStill {
      let hasFallen = game.tally.falls > last.tally.falls
      // The game has stopped the fall already, so what it was is what it says itself.
      let hit = hasFallen ? 15 : isDown && !last.isOnPlatform ? Float(max(game.impact, -last.climb)) : 0
      if hit > 0 { push(min(8, 0.4 * hit), nose: 0.05 * hit) }
    }

    if thumbs == nil, waited > 0 { litFor = 0.3 }
    litFor = max(0, litFor - step)
    waited = thumbs == nil ? 0 : waited + step
    // It waits for the thumbs, so nothing is still about it.
    let glow = isStill ? Self.dark : Self.dark + (Self.lamp - Self.dark) * Float(0.5 - 0.5 * cos(waited * .pi / 0.8))
    for (side, isThere) in [thumbs?.left, thumbs?.right].enumerated() {
      lamps[side].pull(to: isThere.map { $0 ? Self.lit : glow } ?? (litFor > 0 ? Self.lit : Self.lamp), .exact, step: step)
    }

    let held = SIMD2<Float>(thumbs?.left == true ? 1 : 0, thumbs?.right == true ? 1 : 0)
    heave.pull(to: isDown ? -0.01 * held.sum() : 0.05, .body, within: Self.heaves, step: step)
    nose.pull(to: -0.075 * Float(game.boosted), .body, step: step)
    // Two centimetres down at the lamp, which is half a metre out.
    lean.pull(to: 0.02 * (held.x - held.y), .body, step: step)
    hang.pull(to: isDown ? 0 : 0.13, .exact, step: step)
    yaw.pull(to: slip / 2, isStill ? .exact : Spring.Kind(pace: 16, rest: 0.8), step: step)
    steer.pull(to: max(-0.45, min(0.45, 1.1 * slip)), .exact, step: step)

    // What works on the car is seen on it.
    let open: [(Change, Bool, Float)] = [
      (.airjump, !isDown && game.airJumpsLeft == 0, 0.62), (.wings, game.isGliding, 0.24),
    ]
    for (change, isOn, far) in open where game.level(change) > 0 {
      give(change, to: isOn ? far : 0, step: step, isStill: isStill)
    }
    for change in gives.keys where !open.contains(where: { $0.0 == change }) { give(change, to: 0, step: step, isStill: isStill) }
    order(from: last, to: game, step: step, isStill: isStill)
    help(from: last, to: game, step: step, isStill: isStill)
    settle(isStill: isStill)
    stance.leaving = []
    stance.parts = gives.filter { $0.value.spring.x != 0 }.mapValues { Stance.Part(give: $0.spring.x) }
    for (change, since) in works where since > 0 { stance.parts[change, default: Stance.Part()].shine = Self.shine(since) }
  }

  /// What took a fall is seen before the car drives on. Streak at its best only shines, since it keeps what nobody sees.
  private mutating func help(from last: Game, to game: Game, step: Double, isStill: Bool) {
    if game.tally.falls > last.tally.falls, game.status == .driving {
      helped = nil
      if game.parts == last.parts, game.level(.towing) > 0 { helped = (.towing, 0) } else if game.level(.priority) > 0 { helped = (.priority, 0) }
      if game.level(.streak) > Change.highestLevel { works[.streak] = 0 }
    } else if let one = helped {
      helped = one.since > 1 ? nil : (one.by, one.since + step)
    }
    (stance.airbag, stance.lift, stance.hook) = (0, 0, nil)
    guard let helped else { return }
    let since = helped.since
    // It is lit for longer when nothing moves.
    if isStill { works[helped.by] = since < 1 ? 0.06 : Self.shines } else if since == 0 { works[helped.by] = 0 }
    guard !isStill else { return }
    if helped.by == .priority {
      stance.airbag = Float(since < 0.06 ? since / 0.06 : max(0, min(1, (0.28 - since) / 0.12)))
    } else if since < Self.lowered + 0.4 {
      let left = max(0, 1 - since / Self.lowered)
      // Down and slower towards the road, and then the hook goes up again by itself.
      (stance.lift, stance.hook) = (Self.hangs * Float(left * left), 24 * Float(max(0, since - Self.lowered)))
    }
  }

  /// What did it goes first, then what counts it, and then what it pays. So it is seen that they belong together.
  private mutating func order(from last: Game, to game: Game, step: Double, isStill: Bool) {
    works = works.mapValues { $0 + step }.filter { $0.value < Self.shines }
    sinceBoost += step
    let hasBoosted = game.tally.boosts > last.tally.boosts
    func gave(_ change: Change) -> Bool { game.tally.given[change] ?? 0 > last.tally.given[change] ?? 0 }
    var now: [(change: Change, wait: Double)] = []
    if hasBoosted, game.landings > last.landings, game.tally.skips == last.tally.skips { now.append((.piston, 0)) }
    if hasBoosted, game.airJumpsLeft < last.airJumpsLeft { now.append((.rocket, 0)) }
    // So many right after each other are told by the first alone.
    if sinceBoost > 0.6 {
      if hasBoosted { now.append((.echo, 0.09)) }
      if gave(.streak) { now.append((.streak, 0.09)) }
      if gave(.radar) { now.append((.radar, 0.18)) }
      if game.tally.mended > last.tally.mended { now.append((.dynamo, 0.18)) }
    }
    if hasBoosted { sinceBoost = 0 }
    for one in now where game.level(one.change) > 0 { works[one.change] = -one.wait }
    for (change, since) in works where !isStill && since >= 0 && since < step { nudge(change, 6.4) }
  }

  /// Ready to leap, with its lamps lit, or at rest on any other page. What it was doing when the page changed is done first.
  /// Without time it is so already, as in a picture.
  mutating func wait(isReady: Bool, step: Double, isStill: Bool) {
    (driven, stood, answer) = (nil, nil, nil)
    let (low, light): (Float, Float) = isReady ? (-0.13, Self.lit) : (0, Self.lamp)
    if step == 0 || isStill {
      self = Motion()
      (heave, lamps) = (Spring(at: low), [Spring(at: light), Spring(at: light)])
      return settle(isStill: isStill)
    }
    rest(low: low, light: light, step: step)
    fasten(step: step)
  }

  /// Back to how it stands, from whatever it did.
  private mutating func rest(low: Float = 0, light: Float = lamp, turn: Float = 0, step: Double) {
    heave.pull(to: low, .body, within: Self.heaves, step: step)
    nose.pull(to: 0, .body, step: step)
    lean.pull(to: 0, .body, step: step)
    for side in lamps.indices { lamps[side].pull(to: light, .exact, step: step) }
    hang.pull(to: 0, .exact, step: step)
    yaw.pull(to: 0, .exact, step: step)
    steer.pull(to: turn, .exact, step: step)
    for change in gives.keys { give(change, to: 0, step: step, isStill: false) }
    settle(isStill: false)
  }

  /// What is on its way to or from the car, or gives way on it.
  private mutating func fasten(shine: Float = 0, step: Double) {
    for (change, since) in arrivals {
      arrivals[change] = since + step
      guard since + step >= Self.fast else { continue }
      arrivals[change] = nil
      push(2.9)
    }
    for index in departures.indices { departures[index].since += step }
    departures.removeAll { $0.since >= ($0.falls ? Self.gone : Self.fast) }
    stance.parts = arrivals.mapValues(Self.arriving)
    for (change, one) in gives where one.spring.x != 0 { stance.parts[change, default: Stance.Part()].give = one.spring.x }
    if shine > 0 { stance.parts[.lamps, default: Stance.Part()].shine = shine }
    stance.leaving = departures.map { one in
      var gone = one.gone
      gone.part = one.falls ? Self.falling(one.since) : Self.arriving(Self.fast - one.since)
      return gone
    }
  }

  private mutating func give(_ change: Change, to goal: Float, step: Double, isStill: Bool) {
    var one = gives[change] ?? (Spring(), .thing)
    if isStill { one.spring = Spring(at: goal) } else { one.spring.pull(to: goal, one.kind, step: step) }
    gives[change] = one
  }

  private mutating func settle(isStill: Bool) {
    (stance.heave, stance.nose, stance.lean, stance.hang) = isStill ? (0, 0, 0, 0) : (heave.x, nose.x, lean.x, hang.x)
    if driven == nil { (stance.airbag, stance.lift, stance.hook, helped) = (0, 0, nil, nil) }
    (stance.yaw, stance.steer, stance.lamps) = (yaw.x, steer.x, [lamps[0].x, lamps[1].x])
  }

  // MARK: In the workshop

  /// What was on the car when the workshop opened is there already.
  mutating func stand(_ game: Game, on bench: Bench, step: Double, isStill: Bool) {
    driven = nil
    let last = stood ?? (game, bench)
    stood = (game, bench)
    guard !isStill else {
      self = Motion()
      return stood = (game, bench)
    }
    let isOther = game.changes != last.game.changes || game.levels != last.game.levels
    let isTouched = bench.selected != last.bench.selected || bench.isCarSelected != last.bench.isCarSelected
    if isOther || isTouched { finish() }
    if isOther { change(from: last.game, to: game) } else if isTouched { touch(bench, game) }

    var (shine, turn): (Float, Float) = (0, 0)
    if let answer {
      let since = answer.since + step
      self.answer = since > 0.5 ? nil : (answer.change, since)
      // They light and fade once. They never blink, since the car has no face.
      if answer.change == .lamps { shine = Self.shine(since, for: 0.46) }
      if answer.change == .steering { turn = since < 0.16 ? 0.5 : since < 0.36 ? -0.5 : 0 }
    }
    rest(turn: turn, step: step)
    fasten(shine: shine, step: step)
  }

  /// A new touch does not wait for the last one.
  private mutating func finish() {
    if !arrivals.isEmpty { push(2.9) }
    (arrivals, departures, answer) = ([:], [], nil)
  }

  private mutating func change(from old: Game, to new: Game) {
    let come = new.changes.subtracting(old.changes)
    let risen = new.changes.intersection(old.changes).filter { new.level($0) > old.level($0) }
    for change in come.isEmpty ? risen : come { arrivals[change] = 0 }
    // The wheels and the car itself stay, whatever is done to them.
    for change in old.changes.subtracting(new.changes).subtracting([.steering, .springs, .tripod]) {
      departures.append((Stance.Gone(change: change, game: old), !come.isEmpty || new.model != old.model, 0))
    }
  }

  private mutating func touch(_ bench: Bench, _ game: Game) {
    // As when somebody leans on it.
    if bench.isCarSelected { lean.speed = 0.9 }
    guard let selected = bench.selected else { return }
    // What will come off is loose already.
    if let wanted = bench.wanted {
      for change in game.changes.subtracting(wanted.changes) { nudge(change) }
      return
    }
    guard game.changes.contains(selected) else { return }
    switch selected {
    case .wings: gives[.wings] = (Spring(speed: 9), Spring.Kind(pace: 17, rest: 0.42))
    case .airjump: gives[.airjump] = (Spring(speed: 9), .thing)
    case .springs: push(3.4)
    case .lamps, .steering: answer = (selected, 0)
    case .tripod: lean.speed = -0.9
    default: nudge(selected)
    }
  }

  /// One short push where it is fastened.
  private mutating func nudge(_ change: Change, _ speed: Float = 3.2) { gives[change] = (Spring(speed: speed), Spring.Kind(pace: 34, rest: 0.22)) }

  /// It lights at once and goes out, one time.
  private static func shine(_ since: Double, for long: Double = shines) -> Float {
    Float(since < 0.06 ? since / 0.06 : pow(max(0, 1 - (since - 0.06) / (long - 0.06)), 2))
  }

  /// Fast until it is right over its place, and then as far as the nuts take it.
  private static func arriving(_ since: Double) -> Stance.Part {
    let come = 1 - pow(1 - max(0, min(1, since / comes)), 3), turned = max(0, min(1, (since - comes) / (fast - comes)))
    let left = Float(1 - turned * turned)
    return Stance.Part(away: far * Float(1 - come) + near * left * Float(come), screws: 4 * .pi * left)
  }

  /// It lets go after a moment, bounces once on the stone and slides out.
  private static func falling(_ since: Double) -> Stance.Part {
    let time = Float(max(0, since - 0.08)), lands: Float = 0.32
    let after = max(0, time - lands)
    let up = max(0, 1.4 * after - 10 * after * after)
    var part = Stance.Part()
    part.fallen = time < lands ? (time / lands) * (time / lands) : 1 - up
    (part.out, part.tipped) = (5.5 * time * time + 0.5 * time, min(0.35, 2.2 * time))
    return part
  }
}
