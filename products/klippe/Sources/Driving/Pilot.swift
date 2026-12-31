/// Drives like a careful player: moves over before a jump, and jumps early enough to land on the next
/// platform. The tests use it to know that a track can be finished, and `Preview` to get somewhere.
public struct Pilot: Sendable {
  /// The left one where there is no secret way.
  private let side: Side
  /// How it misses, if it does. Then it also takes the inside of bends, and saves itself with what the car has.
  private let skill: Skill?
  private var random: SeededRandom
  /// Which platforms it drives on, in order. Some of them slide.
  private var path: [Int] = []
  private var ways = -1
  private var index = 0
  /// How much too early the next jump is, in seconds, or endlessly late when it is forgotten, and how far to
  /// the side it goes, in metres.
  private var early = 0.0
  private var aside = 0.0
  private var hasJumped = false
  private var wasUp = false
  /// Where it steered to before what it has not reacted to yet, and for how many more seconds.
  private var lane = 0.0
  private var reacting = (lane: 0.0, left: 0.0)
  /// Where the car was the last time.
  private var before = 0.0
  /// Whether it drags a thumb over the screen, or holds keys.
  var isDragging = false
  /// Whether it goes for what multiplies the nuts, also when that is dangerous.
  var isGreedy = false

  public init(takingLeft: Bool) { self.init(taking: takingLeft ? .left : .right) }
  public init(taking side: Side) { self.init(taking: side, skill: nil, seed: 0) }

  init(taking side: Side, skill: Skill?, seed: UInt64) {
    (self.side, self.skill, random) = (side, skill, SeededRandom(state: seed))
    miss()
  }

  /// How fast it drags, in metres of road a second. A thumb can go faster.
  private static let thumbSpeed = 20.0

  /// How well a player times and aims. What people really do is not known, so these compare one game with
  /// another, and do not say how it goes for anybody.
  struct Skill: Sendable {
    /// How much a jump usually misses: in seconds, and in metres to the side.
    let time: Double
    let side: Double
    /// Seconds before it steers to something new.
    let reaction: Double
    /// The share of jumps that never come.
    let forgets: Double

    static let new = Skill(time: 0.07, side: 0.9, reaction: 0.3, forgets: 0.02)
    static let middling = Skill(time: 0.045, side: 0.6, reaction: 0.24, forgets: 0.01)
    static let good = Skill(time: 0.025, side: 0.35, reaction: 0.18, forgets: 0.003)
  }

  /// Decides how the next jump misses. Now and then it is much more than usual.
  private mutating func miss() {
    guard let skill else { return }
    let slip = random.happens(0.04) ? 3.0 : 1
    // Close to a normal spread of 1.
    func spread() -> Double { (0..<3).reduce(0) { sum, _ in sum + .random(in: -1...1, using: &random) } }
    early = random.happens(skill.forgets) ? -.infinity : spread() * skill.time * slip
    aside = spread() * skill.side * slip
  }

  /// `seconds` is how long it is since the last time for the player. The game can be slower than that.
  public mutating func input(for game: Game, after seconds: Double = 1.0 / 60) -> Input {
    // There is more of the track after each choice.
    if ways != game.track.ways.count {
      ways = game.track.ways.count
      path = Array(game.track.platforms.indices)
      for (number, choice) in game.track.choices.enumerated() {
        let taken = number < ways ? game.track.ways[number] : choice.sides.contains(side) ? side : .left
        path.removeAll { $0 != choice.platform(taken) && choice.sides.map(choice.platform).contains($0) }
      }
      // Past the islands, but over those with a part that a driver has lost.
      var skipped = game.track.aside
      if skill != nil, game.parts < game.model.parts, game.track.hasFind, let spot = game.track.spot?.platform {
        skipped.subtract([spot - 1, spot])
        skipped.insert(spot + 1)
      }
      path.removeAll { skipped.contains($0) }
    }
    let platforms = game.isBelow ? game.road : path.map { game.track.platforms[$0] }
    let car = game.car
    // Metres for each second of the player's, and not where the car was put back after a fall.
    let pace = max(0, min(game.speed, (car.z - before) / seconds))
    before = car.z
    reacting.left -= seconds
    // The platform it is on, or that it jumped from. After a fall that is an earlier one.
    if let on = platforms.firstIndex(where: { $0.start <= car.z && $0.end >= car.z && $0.top == car.y }) { index = on }
    let here = platforms[min(index, platforms.count - 1)]
    let next = platforms[min(index + 1, platforms.count - 1)]
    let isUp = car.y != here.top
    if !isUp { hasJumped = false }
    if isUp != wasUp {
      wasUp = isUp
      if !isUp { miss() }
      reacting = (lane, skill?.reaction ?? 0)
    }

    // A kicker throws the car by itself, and at a choice only the one that goes straight over it.
    let kicker = game.isBelow ? nil : game.track.kickers[path[min(index, path.count - 1)]]
    let isKicked = kicker.map { $0 >= here.size.x || next.centre.x == here.centre.x } ?? false
    let high = isKicked ? Feel.kick * Feel.kick / (2 * Feel.gravity) : game.jumpHeight
    // Up, and then down from there to the next platform.
    let up = (2 * high / (Feel.gravity * Feel.risingGravity)).squareRoot()
    let drop = max(0, high - (next.top - here.top))
    let time = up + (2 * drop / (Feel.gravity * Feel.fallingGravity * (1 - game.lift))).squareRoot()
    let tooFar = max(game.topSpeed, game.speed) * time - (next.start - here.end) - (next.end - next.start)
    // Right before the edge, or as far from too early as from too late. One that misses begins sooner.
    let first = game.speed * time - (next.start - here.end)
    let latest = min(skill == nil ? 1.5 : 3, (first - Feel.lateTouch * game.speed) / 2)
    // On the way it takes, the next platform is there only after the choice.
    var jump =
      !hasJumped && !isKicked && index + 1 < platforms.count && here != game.track.below.last
      && here.end - car.z < max(latest, tooFar + 3) + early * pace

    lane = here.centre.x
    if isUp {
      // A car that turns better is easier to put right.
      lane = next.centre.x + aside * (1 + abs(game.push) / 10) / game.turning
      if skill != nil, hasJumped { jump = isSaving(itselfIn: game, over: next) }
    } else if here.end - car.z < 14 {
      let edge = (isKicked ? kicker! : here.size.x) / 2 - 0.5
      lane += max(-edge, min(edge, next.centre.x - game.push * time - here.centre.x))
    } else if skill != nil {
      let curvature = game.track.curvature(at: car.z)
      if curvature != 0 { lane += (curvature > 0 ? 1 : -1) * here.size.x / 3 }
    }
    let wanted = game.track.pickups.enumerated().first {
      ($1.kind == .part && skill != nil || isGreedy && $1.kind == .times) && game.isThere($0) && $1.place.z > car.z && $1.place.z < here.end && abs($1.place.x - here.centre.x) < here.size.x / 2
    }
    if !isUp, let place = wanted?.element.place {
      lane = place.x
      jump = false
    }
    if jump { hasJumped = true }
    if reacting.left > 0 { lane = reacting.lane }
    // Where it would slide to with the thumb lifted, or in the air held just against the wind.
    let slidesTo = car.x + game.slide / (isUp ? Feel.gripInAir : game.grip)
    let steer = ((lane - slidesTo) * 5 - (isUp ? game.push : 0) / 10) / game.turning
    if isDragging {
      let most = Self.thumbSpeed * seconds
      return Input(jump: jump, moved: max(-most, min(most, lane - game.aim)))
    }
    return Input(steer: max(-1, min(1, steer)), jump: jump)
  }

  /// Glides until it is over the platform, or jumps again on the way down when it would not get that far.
  private func isSaving(itselfIn game: Game, over next: Box) -> Bool {
    let isOver = game.car.z > next.start
    guard game.airJumps > 0 else { return game.canGlide && !isOver }
    let height = game.car.y - next.top
    return !isOver && game.climb < 0 && height < 1 && game.car.z + game.speed * height / -game.climb < next.start
  }
}
