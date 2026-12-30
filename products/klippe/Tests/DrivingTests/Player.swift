import Foundation

@testable import Driving

/// A person with a thumb on the screen, as far as that can be guessed. `Pilot` holds the car exactly still against the wind
/// from the first moment. A person sees where it was a moment ago, moves the thumb now and then, and misses a flick.
/// Nothing here is measured on people, so it compares one place in the game with another.
private let isFelt = ProcessInfo.processInfo.environment["FELT"] != "no"

struct Player {
  struct Level: Sendable {
    let name: String
    /// How much it misses in time and to the side, and seconds before it sees and answers. As for `Pilot`.
    let skill: Pilot.Skill
    /// Seconds a flick comes later than it was meant.
    var late: Double
    /// The share of flicks that are too short or crooked, in place of those `Pilot` forgets. It tries again when it has seen it.
    var misses: Double
    /// Metres to the side in a flick, and the share a move of the thumb is wrong by.
    var slip: Double
    var wrong: Double
    /// Metres of road a second.
    var thumb: Double
    /// How much of the wind it counters before it is seen.
    var expects: Double
    /// Jumps in something new, such as a slope or hot air, before it jumps as it should there.
    var learns: Int
    /// How much more it misses with two things to do.
    var busy: Double
    /// How often it thinks of the jump in the air, or the glide.
    var saves: Double
    /// How often it drives to a part it lost, which it has to see in time. A guess.
    var finds: Double { ["new": 0.6, "middling": 0.8, "good": 0.95][name] ?? 1 }

    static let new = Level(
      name: "new", skill: .new, late: 0.03, misses: 0.03, slip: 0.4, wrong: 0.15, thumb: 12, expects: 0.3, learns: 3, busy: 1.4, saves: 0.6)
    static let middling = Level(
      name: "middling", skill: .middling, late: 0.01, misses: 0.012, slip: 0.25, wrong: 0.1, thumb: 16, expects: 0.6, learns: 1, busy: 1.2, saves: 0.85)
    static let good = Level(
      name: "good", skill: .good, late: 0, misses: 0.004, slip: 0.12, wrong: 0.06, thumb: 20, expects: 0.85, learns: 0, busy: 1.1, saves: 0.97)
    static let all = [new, middling, good]
    /// Makes no mistakes, so where it falls the track is to blame.
    static let perfect = Level(
      name: "perfect", skill: .init(time: 0, side: 0, reaction: 0, forgets: 0), late: 0, misses: 0, slip: 0, wrong: 0, thumb: 20, expects: 1, learns: 0,
      busy: 1, saves: 1)
  }

  /// What a second try is without, to see what a fall came from.
  struct Without: OptionSet {
    let rawValue: Int
    static let mistimed = Without(rawValue: 1), aside = Without(rawValue: 2), unknown = Without(rawValue: 4)
    static let all: Without = [.mistimed, .aside, .unknown]
  }

  let level: Level
  /// 0 sees and answers as `Pilot`, 1 is what is assumed, and 2 is twice as bad.
  let human: Double
  var random: SeededRandom
  var without: Without = []
  /// Metres before the edge, and to the side of the middle, for a search through all jumps.
  var forced: (before: Double, aside: Double)?
  /// It misses more to the side in a car that turns worse, as `Pilot` does. With a thumb the car goes as far as the thumb, however
  /// well it turns, so this is only to see how much it matters.
  var isLoose = false
  /// How often it goes for a `×`, and into a hard way.
  var greed = 1.0 / 3
  var daring = 0.25

  private(set) var path: [Int] = []
  private var ways = -1
  /// How often it takes the islands, and which it does.
  var crossing = 0.5
  private var crosses: [Int: Bool] = [:]
  private var picks: [Int: Side] = [:]
  private(set) var index = 0
  private var known: [String: Int] = [:]
  private var wants: [Int: Bool] = [:]

  private var early = 0.0
  private var aside = 0.0
  private var slip = 0.0
  /// The next flick does not count.
  private(set) var isMissing = false
  private var isSaver = true
  /// Seconds until a flick comes that was missed.
  private var again: Double?
  private var hasFlicked = false
  private var wasUp = false
  /// Seconds until the thumb is moved again, and how far it still has to go.
  private var waiting = 0.0
  private var pending = 0.0
  /// How far it has moved in all, and what the wind added, the newest last.
  private var mine = 0.0
  private var blown: [Double] = []

  init(_ level: Level, human: Double = 1, seed: UInt64) {
    (self.level, self.human, random) = (level, human, SeededRandom(state: seed))
    draw()
  }

  /// Close to a normal spread of 1.
  private mutating func spread() -> Double { (0..<3).reduce(0) { sum, _ in sum + .random(in: -1...1, using: &random) } }

  private mutating func draw() {
    let much = random.happens(0.04) ? 3.0 : 1
    (early, aside) = (spread() * level.skill.time * much, spread() * level.skill.side * much)
    slip = spread() * level.slip * human
    isMissing = random.happens(human == 0 ? level.skill.forgets : level.misses * human)
    isSaver = human == 0 || random.happens(level.saves)
    (hasFlicked, again) = (false, nil)
  }

  /// On a new track it knows what it has learned.
  mutating func start() { (path, ways, picks, index, wants, blown, mine, pending, wasUp, crosses) = ([], -1, [:], 0, [:], [], 0, 0, false, [:]) }

  func isKnown(_ situation: String?) -> Bool {
    guard let situation, human > 0, !without.contains(.unknown), forced == nil else { return true }
    return known[situation, default: 0] >= level.learns
  }

  /// What makes a jump go another way than on a plain road.
  static func situation(_ game: Game) -> String? {
    game.track.biome == .desert ? "desert" : game.lift > 0 ? "warm" : game.isOnSlope ? "slope" : nil
  }

  /// How long a jump lasts, to a platform that is so much higher.
  static func airTime(_ game: Game, rise: Double, lift: Double) -> Double {
    let up = (2 * game.jumpHeight / (Feel.gravity * Feel.risingGravity)).squareRoot()
    return up + (2 * max(0, game.jumpHeight - rise) / (Feel.gravity * Feel.fallingGravity * (1 - lift))).squareRoot()
  }

  private mutating func pick(_ choice: Choice, number: Int, in game: Game) -> Side {
    let side: Side = random.happens(0.5) ? .left : .right
    guard let middle = choice.middlePlatform, random.happens(daring) else { return side }
    let (from, to) = (game.track.platforms[choice.approach], game.track.platforms[middle])
    let rise = to.top - from.top
    let canReach = game.airJumps > 0
      || (game.jumpHeight > rise && game.topSpeed * Self.airTime(game, rise: rise, lift: game.lift) > to.start - from.end)
    // A new player does not see that it is too high, and nobody new finds the secret one.
    return level.learns >= 3 ? (choice.isEscape ? side : .middle) : canReach ? .middle : side
  }

  /// Whether it has seen where the car is now.
  func isOn(_ game: Game) -> Bool {
    guard ways == game.track.ways.count, path.indices.contains(index) else { return false }
    let here = game.track.platforms[path[index]]
    return here.top == game.car.y && here.start <= game.car.z && here.end >= game.car.z && !wasUp
  }

  mutating func input(for game: Game, after seconds: Double = 1.0 / 60) -> Input {
    if ways != game.track.ways.count {
      ways = game.track.ways.count
      path = Array(game.track.platforms.indices)
      for (number, choice) in game.track.choices.enumerated() {
        if number >= ways, picks[number] == nil { picks[number] = pick(choice, number: number, in: game) }
        let taken = number < ways ? game.track.ways[number] : picks[number]!
        path.removeAll { $0 != choice.platform(taken) && choice.sides.map(choice.platform).contains($0) }
      }
      // Islands beside the road: over them, or past them.
      let all = game.track.platforms
      for island in game.track.aside.sorted() where game.track.aside.contains(island - 1) == false {
        guard let road = path.first(where: { !game.track.aside.contains($0) && all[$0].start <= all[island].start + 0.5 && all[$0].end > all[island].end + 0.5 }) else { continue }
        if crosses[island] == nil { crosses[island] = random.happens(
          // Most drive to an old car, when they see it in time and lack a part.
          game.parts < game.model.parts && game.track.spot?.platform == island + 1 && game.track.pickups.contains { $0.kind == .oldCar }
            ? level.finds : crossing) }
        path.removeAll { crosses[island]! ? $0 == road : $0 == island || $0 == island + 1 }
      }
    }
    // Below there is one way, and that is ahead.
    let platforms = game.isBelow ? game.road : game.track.platforms
    let path = game.isBelow ? Array(platforms.indices) : path
    let car = game.car
    if let on = path.firstIndex(where: { platforms[$0].start <= car.z && platforms[$0].end >= car.z && platforms[$0].top == car.y }) { index = on }
    index = min(index, path.count - 1)
    let here = platforms[path[index]]
    let next = platforms[path[min(index + 1, path.count - 1)]]
    let isUp = car.y != here.top
    let situation = Self.situation(game)
    if isUp != wasUp {
      wasUp = isUp
      if isUp { known[situation ?? "", default: 0] += 1 } else { draw() }
      waiting = max(waiting, forced == nil ? level.skill.reaction : 0)
    }

    let knows = isKnown(situation)
    let fastest = knows ? max(game.topSpeed, game.speed) : max(Feel.topSpeed, game.speed)
    let time = Self.airTime(game, rise: next.top - here.top, lift: knows ? game.lift : 0)
    let gap = next.start - here.end
    let tooFar = fastest * time - gap - (next.end - next.start)
    let latest = min(3, (game.speed * time - gap - Feel.lateTouch * game.speed) / 2)

    let wanted = index + 1 < path.count && forced == nil
      ? game.track.pickups.enumerated().first {
        [.times, .part].contains($1.kind) && game.isThere($0) && $1.place.z < here.end && $1.place.z > here.start
          // Not one on an island beside it.
          && abs($1.place.x - here.centre.x) < here.size.x / 2
      } : nil
    var isGreedy = false
    if let wanted {
      if wants[wanted.offset] == nil { wants[wanted.offset] = random.happens(wanted.element.kind == .part ? level.finds : greed) }
      isGreedy = wants[wanted.offset]!
    }

    let isChoosing = game.track.nextChoice?.approach == path[index]
    let isAfterBend = game.track.bends.contains { $0.end < here.end && $0.end > here.end - 20 }
    let much = (isChoosing || isAfterBend || isGreedy ? 1 + (level.busy - 1) * human : 1) * (1 + 0.2 * human * game.dust)

    var lane = here.centre.x
    if isUp {
      lane = next.centre.x + (without.contains(.aside) ? 0 : aside * much / (isLoose ? game.turning : 1))
    } else if here.end - car.z < (isChoosing ? 30 : 14) {
      let edge = here.size.x / 2 - 0.5
      let share = human == 0 || forced != nil ? 1 : level.expects
      lane += max(-edge, min(edge, next.centre.x - share * game.wind * time - here.centre.x))
    } else {
      let curvature = game.track.curvature(at: car.z)
      if curvature != 0 { lane += (curvature > 0 ? 1 : -1) * here.size.x / 3 }
    }
    if let forced { lane = isUp ? next.centre.x + forced.aside : lane }
    if !isUp, isGreedy, let place = wanted?.element.place, place.z > car.z { lane = place.x }
    // One at the very edge has to be driven over first.
    let isAtEdge = isGreedy && wanted!.element.place.z > here.end - 1

    // The thumb: it sees what the wind did a moment ago, and moves now and then.
    let delay = forced == nil ? level.skill.reaction * human : 0
    blown.append(game.aim - mine)
    let steps = Int(delay / seconds)
    if blown.count > steps + 1 { blown.removeFirst(blown.count - steps - 1) }
    // Put back after a fall, which is seen at once.
    if abs(blown[0] - blown[blown.count - 1]) > 4 { blown = [blown[blown.count - 1]] }
    waiting -= seconds
    if waiting <= 0 {
      waiting = delay
      let ahead = isUp ? level.expects * game.wind * delay * 1.5 : 0
      pending = lane - mine - blown[0] - ahead
      if forced == nil, !without.contains(.aside) { pending *= 1 + spread() * level.wrong * human }
    }

    var isFlick = false
    if index + 1 < path.count, here != game.track.below.last, !isUp || sinceEdge(here, car.z, game) {
      // What is felt before the edge is taken to halve how much it misses in time.
      let felt = game.level(.rumble) > 0 && isFelt ? 0.5 : 1.0
      let error = without.contains(.mistimed) ? 0 : (early * much - level.late * human) * felt * game.speed
      let before = forced?.before ?? (isAtEdge ? -0.3 : max(latest, tooFar + 3)) + error
      if !hasFlicked, here.end - car.z < before {
        hasFlicked = true
        if !without.contains(.aside), forced == nil { pending += slip }
        if isMissing, !without.contains(.mistimed), forced == nil {
          again = human == 0 ? nil : level.skill.reaction + 0.1
        } else {
          isFlick = true
        }
      }
    }
    if let left = again {
      again = left - seconds
      if left <= seconds { (again, isFlick) = (nil, true) }
    }
    if isUp, hasFlicked, forced != nil || isSaver, isSaving(game, over: next) { isFlick = true }

    let most = (human == 0 || forced != nil ? 20 : level.thumb) * seconds
    let move = max(-most, min(most, pending))
    pending -= move
    mine += move
    // A thumb on the screen glides. It has to be lifted to come down, and one that knows does that.
    let glides = level.learns >= 3 || car.z < next.start
    return Input(jump: isFlick, glide: glides, moved: move)
  }

  /// Just over the edge a flick still counts.
  private func sinceEdge(_ here: Box, _ z: Double, _ game: Game) -> Bool { game.climb <= 0 && z > here.end && z < here.end + 3 }

  private func isSaving(_ game: Game, over next: Box) -> Bool {
    guard game.airJumps > 0 else { return false }
    let height = game.car.y - next.top
    return game.car.z < next.start && game.climb < 0 && height < 1 && game.car.z + game.speed * height / -game.climb < next.start
  }
}
