import Driving
import Foundation
import Shapes

/// What a thing beside the road does by itself. All else stands still.
enum Life: Sendable {
  /// It bends from its foot, which is so far down. What is low bends more, and all parts of one thing say the same.
  case bends(Float, isLow: Bool)
  /// It goes up and down, so high over the water, and at its own time.
  case floats(Float, phase: Double)
  /// Somebody lives behind it.
  case window(Int)
  /// It goes around where it is fastened, once in so many hours.
  case hand(hours: Double)
}

/// What gives the place life: wind, water, animals and somebody at home. The land may move by itself, and the car and the page never
/// do. At most two such things are seen at a time, and none begins right before a landing that matters. It reads the game and never
/// changes it, and with Reduce Motion nothing here moves.
struct Land: Sendable {
  struct Gust: Sendable {
    /// Where along the track it began, and seconds since.
    let from: Double
    var since = 0.0
    /// To the right above 0, and 1 for the hardest wind there is.
    let push: Double
  }
  struct Flock: Sendable {
    let at: SIMD3<Double>
    /// Seconds since the first of them flew up.
    var since: Double?
    /// Seconds since the second flew up, when the car is fast.
    var late: Double?
    var push = 1.0
  }
  /// A fish that jumps.
  struct Leap: Sendable {
    let at: SIMD3<Double>
    var since = 0.0
  }
  /// A bird that has sat down on the car.
  struct Guest: Sendable {
    var since = 0.0
    /// Seconds since it flew up again.
    var gone: Double?
  }

  /// Metres a second that a gust and what it carries go.
  static let gustSpeed = 62.0, leafSpeed = 46.0
  /// How far ahead of the car the birds fly up, and how long they are seen.
  static let flight = 40.0, flown = 3.0
  static let leap = 1.1, rings = 3.6
  /// Seconds without a touch until a bird sits down, and how long it takes to come.
  static let alone = 20.0, comes = 1.4
  private static let fishApart = 20.0
  /// Seconds that a gust is one of the two that are seen, and how long a landing that matters is left alone.
  private static let busy = 2.2, quiet = 1.6

  private(set) var gusts: [Gust] = []
  private(set) var flock: Flock?
  private(set) var fish: Leap?
  private(set) var guest: Guest?
  /// It comes once in a run, and there is one flock on a track.
  private(set) var hadGuest = false
  private var hadFlock = false
  /// Windows where it is not as it was at first.
  private(set) var switched: Set<Int> = []
  /// One is to go on or off now.
  private(set) var isSwitching = false
  /// The birds flew up in this frame.
  private(set) var isFlockUp = false
  private var (untilGust, untilWindow, sinceFish) = (2.0, 4.0, Land.fishApart)
  /// The way it blew last, and how much of the track there was when a place for the birds was looked for.
  private var (way, chosen) = (1.0, 0)
  private var random = SeededRandom(state: 0)

  init() {}

  /// On the next track of the same run.
  init(after last: Land) { (hadGuest, random) = (last.hadGuest, last.random) }

  mutating func turn(_ window: Int) { switched.formSymmetricDifference([window]) }

  /// How many of them are seen now.
  func seen(on biome: Biome) -> Int {
    let all = [
      gusts.contains { $0.since < Self.busy }, flock?.since != nil, fish.map { $0.since < Self.leap } ?? false,
      guest.map { $0.since < Self.comes || $0.gone != nil } ?? false, biome == .sea,
    ]
    return all.count { $0 }
  }

  /// `untouched` is how long nobody has touched the page, and `isHeld` that the car is turned by hand.
  mutating func follow(
    _ game: Game, step: Double, shot: Shot, isDay: Bool, areLampsLit: Bool, untouched: Double, isHeld: Bool, isStill: Bool
  ) {
    (isSwitching, isFlockUp) = (false, false)
    guard !isStill, [.driving, .workshop, .edge].contains(shot) else {
      (gusts, flock, fish, guest) = ([], nil, nil, nil)
      return
    }
    for index in gusts.indices { gusts[index].since += step }
    gusts.removeAll { $0.since > 9 }
    flock?.since? += step
    flock?.late? += step
    if flock?.since ?? 0 > Self.flown + 0.3, flock?.late ?? 0 > Self.flown + 0.3 || flock?.late == nil { flock = nil }
    fish?.since += step
    if fish?.since ?? 0 > Self.leap + Self.rings { fish = nil }
    (untilGust, untilWindow, sinceFish) = (untilGust - step, untilWindow - step, sinceFish + step)

    let biome = game.place
    if shot == .driving { choose(game, isDay: isDay) }
    receive(untouched: untouched, isDay: isDay, shot: shot, step: step)
    // They are there already, so what they do is not put off.
    if let there = flock, there.since == nil, shot == .driving, there.at.z - game.car.z < Self.flight, game.speed >= 10 {
      flock = Flock(at: there.at, since: 0, late: game.speed >= 16 ? 0.12 : nil, push: game.wind < -0.5 ? -1 : 1)
      isFlockUp = true
    }
    if var there = flock, there.since != nil, there.late == nil, game.speed >= 16 {
      there.late = 0.12
      flock = there
    }
    guard !isHeld, !game.isInTunnel, !matters(game, shot) else { return }
    let wind = shot == .driving ? game.wind : way * 2.5
    if wind * way < 0, abs(wind) > 0.5 { untilGust = min(untilGust, 0) }
    if untilGust <= 0, abs(wind) > 0.5, !gusts.contains(where: { $0.since < 2.5 }), seen(on: biome) < 2 {
      way = wind > 0 ? 1 : -1
      gusts.append(Gust(from: game.car.z - (shot == .driving ? 12 : 60), push: way * max(0.4, min(1, abs(wind) / 5))))
      untilGust = shot == .driving ? .random(in: 6...9, using: &random) : 12
    }
    if biome == .roofs, areLampsLit, untilWindow <= 0, seen(on: biome) < 2 {
      isSwitching = true
      untilWindow = .random(in: 5...9, using: &random)
    }
    // Where it is seen from a jump, and when the jump begins.
    if biome == .sea, isDay, sinceFish > Self.fishApart, shot != .driving || !game.isOnPlatform && game.climb > 0, seen(on: biome) < 2 {
      let side = Bool.random(using: &random) ? 1.0 : -1
      fish = Leap(at: [side * .random(in: 11...17, using: &random), 0, game.car.z + .random(in: 48...62, using: &random)])
      sinceFish = 0
    }
  }

  /// The next landing is on a choice or a narrow road, or with nothing left to pay for a fall, and is close.
  func matters(_ game: Game, _ shot: Shot) -> Bool {
    guard shot == .driving, game.status == .driving, let next = game.road.first(where: { $0.start > game.car.z }) else { return false }
    let isChoice = game.track.nextChoice.map { game.track.platforms[$0.leftPlatform].start <= next.start } ?? false
    guard isChoice || next.size.x < 5 || !game.canPay else { return false }
    return (next.start - game.car.z) / max(game.speed, 10) < Self.quiet
  }

  /// Two of three tracks have a flock, on a wide and straight platform with nothing on it that the car goes for.
  private mutating func choose(_ game: Game, isDay: Bool) {
    let track = game.track
    // They are not there at night.
    if !isDay, flock?.since == nil { flock = nil }
    guard !hadFlock, isDay, chosen != track.platforms.count else { return }
    chosen = track.platforms.count
    var random = SeededRandom(state: track.seed ^ 0xB12D)
    guard Double.random(in: 0..<1, using: &random) < 0.67 else { return hadFlock = true }
    let ways = track.choices.flatMap { [$0.approach, $0.leftPlatform, $0.rightPlatform, $0.middlePlatform].compactMap { $0 } }
    let all = track.platforms.indices.dropFirst(2).filter { index in
      let platform = track.platforms[index], from = platform.start...min(platform.end, platform.start + 26)
      return platform.start > game.car.z + 90 && platform.size.x >= 5 && platform.size.z > 26 && !ways.contains(index) && track.sways[index] == nil && track.tilts[index] == nil
        && !(track.bends.map { $0.start...$0.end } + track.fog + track.slopes.map(\.range) + [track.tunnel?.range].compactMap { $0 }).contains { $0.overlaps(from) }
        && !track.pickups.contains { from.contains($0.place.z) }
    }
    guard let index = all.randomElement(using: &random) else { return }
    let platform = track.platforms[index]
    hadFlock = true
    flock = Flock(at: [platform.centre.x, platform.top, platform.start + 9])
  }

  private mutating func receive(untouched: Double, isDay: Bool, shot: Shot, step: Double) {
    guard shot == .workshop else { return guest = nil }
    if var here = guest {
      if let gone = here.gone { here.gone = gone + step } else if untouched < Self.alone { here.gone = 0 }
      here.since += step
      guest = here.gone ?? 0 > Self.flown ? nil : here
    } else if !hadGuest, untouched >= Self.alone, isDay {
      (guest, hadGuest) = (Guest(), true)
    }
  }

  /// How far what stands at `z` is bent by the gusts, from about -1 to 1: quickly over, and back past the middle twice.
  func bent(at z: Double) -> Double {
    gusts.reduce(0) { sum, gust in
      let time = gust.since - (z - gust.from) / Self.gustSpeed
      guard time > 0 else { return sum }
      let after = time - 0.22
      guard after >= 0 else { return sum + gust.push * sin(time / 0.22 * .pi / 2) }
      let left: Double = max(0, 1 - pow(after / 3, 4))
      return sum + gust.push * exp(-1.5 * after) * cos(5.2 * after) * left
    }
  }
}

extension Blocks {
  static let windowLight: Float = 0.8
  static let darkWindow = SIMD3<Float>(hex: 0x4A3E5C)
  private static let ink = SIMD3<Float>(0.035, 0.03, 0.05)

  /// Moves what lives.
  func live(_ block: inout Instance, _ life: Life, _ z: Double, _ moment: Moment) {
    switch life {
    case .bends(let high, let isLow):
      // What a strong wind does all the time, and with Reduce Motion all that it does.
      let steady = moment.air.wind * (moment.isStill ? 0.4 + 0.6 * moment.air.windy : 0.6 * moment.air.windy)
      let much = Float(0.014 * steady + 0.085 * moment.land.bent(at: z)) * (isLow ? 3.5 : 1)
      guard much != 0 else { return }
      let side = moment.side * much
      block.transform.y += SIMD4(side * block.transform.y.y, 0)
      block.transform.w += SIMD4(side * high, 0)
    case .floats(let high, let phase):
      guard !moment.isStill else { return }
      let now = moment.idle * 2 * .pi / 3.1 + phase, side = moment.side * Float(0.052 * sin(now + 0.8))
      block.transform.y += SIMD4(side * block.transform.y.y, 0)
      block.transform.w += SIMD4(side * high + [0, Float(0.25 * sin(now)), 0], 0)
    case .window(let key):
      guard moment.land.switched.contains(key) else { return }
      let isLit = block.look.y > 0
      block.look.y = isLit ? 0 : Self.windowLight
      block.colour = SIMD4(isLit ? Self.darkWindow : Palette.light, block.colour.w)
    case .hand(let hours):
      let turn = Float((moment.hour / hours).truncatingRemainder(dividingBy: 1) * 2 * .pi)
      let (wide, high) = (block.transform.x.xyz.length, block.transform.y.xyz.length)
      let (across, up) = (block.transform.x.xyz.normalized, block.transform.y.xyz.normalized)
      let along = across * sin(turn) + up * cos(turn)
      block.transform.x = SIMD4((across * cos(turn) - up * sin(turn)) * wide, 0)
      block.transform.y = SIMD4(along * high, 0)
      block.transform.w += SIMD4(along * high * 0.45, 0)
    }
  }

  /// One that is near enough to be seen, and far enough that nobody looks at it.
  func window(near game: Game) -> Int? {
    let all = (sides[game.place]?.rocks[0].still ?? []).compactMap { one -> Int? in
      guard case .window(let key) = one.life, one.z > game.car.z + 25, one.z < game.car.z + 110 else { return nil }
      return key
    }
    return all.randomElement()
  }

  /// How high the ground is, as the rules count height.
  private func floor(_ x: Double, _ z: Double, in place: Biome) -> Double {
    sides[place]!.ground.height(at: path.place([x, 0, z])) - Double(path.height(at: z))
  }

  /// What a gust carries, the birds and the fish. `seat` is the highest place on the car.
  func alive(_ moment: Moment, seat: SIMD3<Float>?) -> (boxes: [Instance], rings: [Instance]) {
    let land = moment.land
    var boxes = land.gusts.flatMap { carried($0, moment) }
    if let flock = land.flock, moment.isNear(flock.at.z, ahead: 160) { boxes += birds(flock) }
    if let guest = land.guest, let seat { boxes += self.guest(guest, on: seat, turn: path.heading(at: moment.game.car.z) + 0.7) }
    guard let fish = land.fish else { return (boxes, []) }
    let jumped = self.jumped(fish, moment)
    return (boxes + jumped.boxes, jumped.rings)
  }

  private func birds(_ flock: Land.Flock) -> [Instance] {
    (0..<2).flatMap { index -> [Instance] in
      var random = SeededRandom(state: UInt64(index) &* 71 &+ 3)
      func r(_ range: ClosedRange<Double>) -> Double { .random(in: range, using: &random) }
      let seat = flock.at + [Double(index) * 0.78 - 2 + r(-0.18...0.18), 0.12, r(-0.6...0.6)]
      let (aside, ahead, turned) = (r(-1.4...1.4), r(11...15), Float(r(-1...1)))
      // One after the other, but not in a row. At rest one sits. One lifts in the middle, and both fly when it is fast.
      if index == 1, flock.late == nil { return [] }
      let begun = index == 0 ? flock.since : flock.late
      let time = begun.map { max(0, $0 - 0.055 * Double((index * 5) % 6)) } ?? 0
      guard time < Land.flown else { return [] }
      guard time > 0 else { return Self.bird(at: path.transform(at: seat, turn: turned), flying: nil) }
      let up = 1 - exp(-3 * time)
      let away: Double = flock.push * (1.2 * time + 2.6 * time * time) + aside * time
      let high: Double = 5.4 * time - 0.5 * time * time + 0.3 * up
      let way = SIMD3<Double>(away, high, ahead * time * up)
      let turn = Float(atan2(flock.push * (1.2 + 5.2 * time), 13)) * Float(min(1, 4 * time))
      return Self.bird(at: path.transform(at: seat + way, turn: turn, pitch: -0.25), flying: time + Double(index))
    }
  }

  private func jumped(_ fish: Land.Leap, _ moment: Moment) -> (boxes: [Instance], rings: [Instance]) {
    let (x, share) = (fish.at.x, fish.since / Land.leap)
    let at: SIMD3<Double> = [x, floor(x, fish.at.z, in: .sea), fish.at.z], way = x > 0 ? -1.0 : 1
    guard share < 1 else {
      let spread = Float((share - 1) * Land.leap / Land.rings), water = Palette(.sea).ground, wide = 0.6 + 5 * spread.squareRoot()
      let place = path.transform(at: at + [1.2 * way, 0.15, 0], scale: [wide, 1, wide])
      let colour = Palette.stone + (water - Palette.stone) * (0.3 + 0.7 * spread)
      return ([], [Instance(place, grey: 1, colour: colour, castsShadow: false)])
    }
    let high: Double = 10.4 * share * (1 - share) - 0.4
    let place = at + SIMD3<Double>(2.4 * (share - 0.5) * way, high, 0)
    let own = path.transform(at: place, turn: Float(way) * .pi / 2, pitch: Float(-1.1 + 2.2 * share)), back = SIMD3<Float>(hex: 0x3E5468)
    let shape: [(at: SIMD3<Float>, size: SIMD3<Float>, colour: SIMD3<Float>)] = [
      ([0, 0, 0], [0.34, 0.5, 1.1], back), ([0, 0, 0.7], [0.24, 0.32, 0.4], back), ([0, -0.17, 0.1], [0.3, 0.2, 1], Palette.stone),
      ([0, 0, -0.72], [0.16, 0.26, 0.4], back), ([0, 0.02, -1], [0.07, 0.6, 0.26], back),
    ]
    return (shape.map { Instance(own * Transform(at: $0.at, scale: $0.size), grey: 1, colour: $0.colour) }, [])
  }

  /// Leaves, sand, snow or spray, and at sea the dark water under the gust. They are never as low as where the car lands.
  private func carried(_ gust: Land.Gust, _ moment: Moment) -> [Instance] {
    let (game, time, way) = (moment.game, gust.since, gust.push > 0 ? 1.0 : -1)
    guard time < 4 else { return [] }
    let (carried, isPage) = (game.place.setting.carried, moment.shot != .driving)
    let blown = (0..<22).compactMap { index -> Instance? in
      var random = SeededRandom(state: UInt64(index) &* 131 &+ 17)
      func r(_ range: ClosedRange<Double>) -> Double { .random(in: range, using: &random) }
      let z: Double = gust.from + 12 + Land.leafSpeed * time - r(-6...14)
      let x: Double = way * (r(-26...(-4)) + (9 + r(0...3)) * time)
      let road = game.track.platforms.last { $0.start <= z }?.top ?? game.track.platforms[0].top
      let up: Double = 0.5 + r(1.8...7) + 0.5 * sin(5 * time + r(0...6))
      let place = SIMD3<Double>(x, road + up, z)
      // Nothing between the eye and the car where it stands on a page.
      if isPage, abs(z - game.car.z) < 14, abs(x - game.car.x) < 14 { return nil }
      // One that is close would lie across the picture.
      if (path.place(place) - moment.camera.eye).length < 14 { return nil }
      let (turn, roll) = carried.tumbles ? (Float(time * r(3...8)), Float(time * r(4...9))) : (0, 0)
      let own = path.transform(at: place, turn: turn, roll: roll, scale: carried.size * 0.9)
      return Instance(own, grey: 1, colour: carried.colour, castsShadow: false)
    }
    guard game.place == .sea else { return blown }
    let water = Palette.atNight(Palette(.sea).ground, dark: moment.dark) * 0.78
    return blown + (0..<8).map { index in
      var random = SeededRandom(state: UInt64(index) &* 57 &+ 9)
      func r(_ range: ClosedRange<Double>) -> Double { .random(in: range, using: &random) }
      let z: Double = gust.from + Land.gustSpeed * time + r(-26...6), side: Double = index.isMultiple(of: 2) ? 1 : -1
      let x: Double = side * r(9...46) + way * 4 * time
      let size: SIMD3<Float> = [Float(r(9...16)), 0.04, Float(r(1.6...3))]
      return Instance(path.transform(at: [x, floor(x, z, in: .sea) + 0.06, z], turn: Float(way * 0.3), scale: size), grey: 1, colour: water, castsShadow: false)
    }
  }

  /// It sits when it does not fly.
  private static func bird(at base: Transform, flying time: Double?, look: Float = 0) -> [Instance] {
    func part(_ at: SIMD3<Float>, _ size: SIMD3<Float>, turn: Float = 0, roll: Float = 0, _ colour: SIMD3<Float> = ink) -> Instance {
      Instance(base * Transform(at: at, turn: turn, roll: roll, scale: size), grey: 1, colour: colour)
    }
    let body = part([0, 0, 0], [0.19, 0.19, 0.52])
    guard let time else {
      let beak: SIMD3<Float> = [0.12 * sin(look), 0.15, 0.2 + 0.12 * cos(look)]
      return [body, part([0, 0.16, 0.2], [0.13, 0.15, 0.17], turn: look), part(beak, [0.05, 0.05, 0.1], turn: look, Palette.light)]
    }
    let roll = 0.15 + 0.6 * Float(sin(34 * time))
    return [body] + [Float(-1), 1].map { side in part([side * 0.36 * cos(roll), 0.04 + 0.36 * sin(roll), 0], [0.72, 0.035, 0.27], roll: side * roll) }
  }

  /// Down on the highest part of the car, where it turns its head now and then, and up again at the first touch.
  private func guest(_ guest: Land.Guest, on seat: SIMD3<Float>, turn: Float) -> [Instance] {
    let left = guest.gone ?? max(0, Land.comes - guest.since)
    guard left > 0 || guest.gone != nil else {
      let look = [Float(0), 0.7, -0.5, 0.2][Int((guest.since - Land.comes) / 3.4) % 4]
      return Self.bird(at: Transform(at: seat + [0, 0.1, 0], turn: turn), flying: nil, look: look)
    }
    // It comes from behind and goes on ahead, by the same way.
    let (way, time) = (guest.gone == nil ? Float(-1) : 1, Float(left))
    let out = way * 7 * time * (1 - exp(-3 * time))
    let place = seat + [sin(turn) * out, 0.1 + 3.2 * time, cos(turn) * out]
    return Self.bird(at: Transform(at: place, turn: turn, pitch: -0.25 * way), flying: left)
  }
}
