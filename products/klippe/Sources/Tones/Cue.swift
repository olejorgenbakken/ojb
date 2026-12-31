import Driving

/// What the sound needs to know about the run. Only plain numbers, so that it can be copied on the audio
/// thread without a lock or an allocation.
///
/// What is always there is a value. What happens once is counted, so that nothing is lost when the audio
/// thread does not see every cue, and the counts wrap around.
public struct Cue: Equatable, Sendable {
  package enum Stage {
    /// At the start, with the engine running.
    case waiting
    case driving
    /// Past the finish, until the car stops.
    case finished
    case workshop
    case over
  }

  /// What the player does in the menu.
  public enum Action: Equatable, Sendable {
    case move, choose, buy, remove, newOffers
    /// A sign is tapped into the ground at a track.
    case putUp
    /// It costs too much, or there is no slot for it.
    case refuse
    /// The last track is finished.
    case win
    /// Birds fly up from the road.
    case wings
    /// The nut hits the stone in the workshop, so hard, from 0 to 1.
    case nut(Double)
  }

  /// What a way gives, by what it does for the car.
  package enum Gift {
    /// Another road or weather, and nothing for the car.
    case road
    case speed, safety, distance, nuts
  }

  package var stage = Stage.waiting
  /// From 0 to 1 at the normal top speed, and more after a boost.
  package var speed: Float = 0
  package var lean: Float = 0
  /// Metres a second to the right.
  package var wind: Float = 0
  package var isInAir = false
  /// From 0 to 1 right before the end of a platform with a gap after it.
  package var edge: Float = 0
  /// From -1 on the outside of a bend to 1 on the inside, and 0 in the middle and on straight road.
  package var bend: Float = 0
  /// Metres below the road it has missed.
  package var depth: Float = 0
  /// Landings since the last fall that the car did not help with.
  package var row = 0
  package var weather = Weather.clear
  /// How strong the weather is, from 0 to 1.
  package var strength: Float = 0
  package var biome = Biome.canyon
  package var isInTunnel = false
  /// From 0 at the start of a run to 1 at the finish of its last track. It rises on each track too.
  package var intensity: Float = 1

  package var jumps: UInt8 = 0
  package var airJumps: UInt8 = 0
  package var falls: UInt8 = 0
  package var landings: UInt8 = 0
  /// How hard the last landing was. 1 is a jump on level ground.
  package var landing: Float = 0
  /// How far it was from missing, from 0 to 1.
  package var clean: Float = 1
  /// How near the edge the last jump from the road was, from 0 to 1. Stones come loose there.
  package var loosened: Float = 0
  /// The last jump or landing was the car's own doing.
  package var isHelped = false
  package var boosts: UInt8 = 0
  /// How big the last boost was, from 0 to 1, how many times it came, and how many came right before it.
  package var boost: Float = 0
  package var times = 1
  package var chain = 0
  /// Falls that cost nothing, and those that took something and made the engine cough.
  package var shields: UInt8 = 0
  package var misfires: UInt8 = 0
  /// Nuts that were picked up, and what they are multiplied by.
  package var nuts: UInt8 = 0
  /// How many quarters the revs are above the first.
  package var multiplier = 0
  /// Choices that came close, and the rarity on each sign. 0 is another road or weather.
  package var signs: UInt8 = 0
  package var left = 0
  package var right = 0
  package var gifts: UInt8 = 0
  package var gift = Gift.road
  package var rarity = 0
  package var actions: UInt8 = 0
  package var action = Action.move
  /// Seconds until what was done is there, and which level it gave.
  package var wait: Float = 0
  package var level = 1
  public var isOn = true
  /// Off when the player has other music on. What helps to drive is heard all the same.
  public var hasMusic = true

  // What it was in the last frame.
  private var z = 0.0
  private var climb = 0.0
  private var impact = 0.0
  private var fullSpeed = 0.0
  private var distance = 1000.0
  private var fallsSoFar = 0
  private var boostsSoFar = 0
  private var hadTowed = false
  private var boostedAt = -1000.0
  private var ways = 0
  private var items = 0
  private var signsSeen = 0
  private var hasJumped = false
  /// The platform it is on, or was on last.
  private var road = Box(centre: .zero, size: .one)

  public init() {}

  /// How high the note of the last landing or boost is, in steps of the scale.
  package var rung: Int { min(row, 10) + min(chain, 4) }

  /// `isBetween` is in the workshop and where a track is chosen. The car is parked there, also when it has not been driven yet.
  public mutating func follow(_ game: Game, isBetween: Bool = false) {
    // It is only there at the start of a track.
    if !game.hasBegun { begin(game) }
    let landed = game.impact > impact + 1
    followRoad(game)
    // Kept after the landing, where the game forgets it, until the car is in the air again.
    if !game.isOnPlatform { isHelped = game.isHelped || (isInAir && isHelped) }
    // Only a jump makes it climb this much faster from one frame to the next.
    if game.climb > 5, game.climb > climb + 5 { followJump(game, landed: landed) }
    if landed { land(game) }
    if game.tally.falls > fallsSoFar {
      falls &+= 1
      if game.hasTowed != hadTowed { shields &+= 1 } else if game.status == .driving { misfires &+= 1 }
      row = 0
      chain = 0
      isHelped = false
    }
    if game.tally.boosts > boostsSoFar, game.hasBegun { followBoost(game) }
    hadTowed = game.hasTowed
    followChoices(game)

    stage =
      switch game.status {
      case .driving: isBetween ? .workshop : !game.hasBegun ? .waiting : .driving
      case .finished: game.isStopped ? .workshop : .finished
      case .over: .over
      }
    speed = Float(game.speed / 24)
    lean = Float(game.lean)
    wind = Float(game.wind)
    isInAir = !game.isOnPlatform
    nuts = UInt8(truncatingIfNeeded: game.tally.nuts)
    multiplier = Int(game.tally.times * 4) - 4
    weather = game.weather
    strength = Float(max(game.strength(of: .rain), game.strength(of: .dust), game.strength(of: .windy)))
    biome = game.place
    isInTunnel = game.isInTunnel
    intensity = Float(0.45 * game.track.difficulty + 0.55 * game.progress)

    z = game.car.z
    climb = game.climb
    impact = game.impact
    fullSpeed = game.speed
    fallsSoFar = game.tally.falls
    if game.hasBegun { boostsSoFar = game.tally.boosts }
    (ways, items) = (game.track.ways.count, game.items.count)
  }

  /// Nothing from the track before counts on this one.
  private mutating func begin(_ game: Game) {
    row = 0
    chain = 0
    isHelped = false
    (climb, impact, fullSpeed) = (0, 0, game.speed)
    (fallsSoFar, boostsSoFar, ways, signsSeen) = (0, 0, 0, 0)
    (boostedAt, hadTowed) = (-1000, game.hasTowed)
    isInAir = false
    road = game.track.platforms.first ?? road
  }

  /// Where the car is on the road, or how far below it.
  private mutating func followRoad(_ game: Game) {
    let car = game.car
    let platforms = game.road
    (edge, bend, depth) = (0, 0, 0)
    guard game.isOnPlatform else {
      // The lowest it can still land on. What it jumped from counts too, when the next is higher.
      let ahead = platforms.filter { $0.start < car.z + 24 && $0.end > car.z }.map(\.top).min()
      if let ahead { depth = Float(max(0, min(road.top, ahead) - car.y)) }
      return
    }
    guard
      let here = platforms.first(where: {
        $0.top == car.y && $0.start <= car.z && $0.end >= car.z && abs($0.centre.x - car.x) <= $0.size.x / 2 + 0.01
      })
    else { return }
    road = here
    hasJumped = false
    if game.status == .driving, game.speed > 0, platforms.contains(where: { $0.start > here.end + 1 }) {
      edge = Float(max(0, 1 - (here.end - car.z) / (0.45 * game.speed)))
    }
    let curvature = game.track.curvature(at: car.z)
    let aside: Double = (car.x - here.centre.x) / here.size.x
    let inwards = curvature > 0 ? aside : -aside
    // The same thirds as in the game, and more the further into one.
    if curvature != 0, abs(inwards) > 1.0 / 6 {
      let depth: Double = min(1, (abs(inwards) * 6 - 1) / 2)
      let strength: Double = 0.4 + 0.6 * depth
      bend = Float(inwards > 0 ? strength : -strength)
    }
  }

  private mutating func followJump(_ game: Game, landed: Bool) {
    // A jump a moment after the edge counts as one from the road in the game too.
    let isLate = !hasJumped && z > road.end && game.car.z - road.end < (Game.lateTouch + 0.03) * game.speed
    if !isInAir || landed || isLate {
      hasJumped = true
      jumps &+= 1
      loosened = Float(max(0, 1 - game.leftBefore / 2))
    } else {
      airJumps &+= 1
    }
  }

  private mutating func land(_ game: Game) {
    landings &+= 1
    landing = Float(min(1.6, game.impact / 14))
    let side = road.size.x / 2 - abs(game.car.x - road.centre.x)
    // From the side, and from the start of the platform.
    clean = Float(max(0, min(1, side / 0.8, (game.car.z - road.start) / 1.5)))
    // It hit the front of it, and lost its speed.
    if game.speed < fullSpeed - 6 { clean = 0 }
    if !isHelped { row += 1 }
  }

  private mutating func followBoost(_ game: Game) {
    boosts &+= 1
    times = min(4, game.tally.boosts - boostsSoFar)
    // A bend gives its speed on the way, so what the car has counts, and not only what came now.
    boost = Float(game.boosted)
    chain = game.car.z - boostedAt < 55 ? chain + 1 : 0
    boostedAt = game.car.z
  }

  private mutating func followChoices(_ game: Game) {
    let track = game.track
    if let choice = track.nextChoice, track.choices.count > signsSeen,
      game.car.z > track.platforms[choice.approach].start
    {
      signsSeen = track.choices.count
      signs &+= 1
      func rarity(_ way: Way) -> Int { game.given(by: way).change?.rarity.rawValue ?? (way.item == nil ? 0 : 1) }
      (left, right) = (rarity(choice.left), rarity(choice.right))
    }
    guard track.ways.count > ways, let side = track.ways.last else { return }
    // One that there was no room for is still there.
    let item = game.raised == nil && game.items.count > items ? game.items.last : nil
    gifts &+= 1
    gift = game.raised != nil ? .speed : item == nil ? .road : .nuts
    rarity = game.raised?.rarity.rawValue ?? (item == nil ? 0 : 1)
  }

  /// The player did something in the menu.
  public mutating func act(_ action: Action) {
    (self.action, wait, level) = (action, 0, 1)
    actions &+= 1
  }

  /// The player tried to choose this, before the run does it. `fastening` is how long a part takes to be fast on the car, and
  /// nothing with Reduce Motion.
  public mutating func choose(_ option: Run.Option, in run: Run, fastening: Double = 0) {
    guard run.canChoose(option) else { return act(.refuse) }
    defer {
      switch option {
      case .buy(let change), .copy(let change): (wait, level) = (Float(fastening), run.nextLevel(change))
      case .weld, .swap, .newOffers, .putUp: wait = Float(fastening)
      default: break
      }
    }
    switch option {
    case .go, .tracks, .track, .newRun, .endless: act(.choose)
    case .buy: act(.buy)
    case .remove: act(.remove)
    case .putUp: act(.putUp)
    case .takeBack, .use: act(.choose)
    case .rebuild, .weld, .swap, .copy: act(.buy)
    case .newOffers: act(.newOffers)
    }
  }
}
