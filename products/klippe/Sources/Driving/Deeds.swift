/// What the car has seen and done on one track, as far as an achievement asks for it. What one asks of the whole run is in `Story`, and what
/// one asks of all runs in `Wall`.
struct Deeds: Equatable, Sendable {
  var done: Set<Achievement> = []
  var daytimes: Set<Daytime> = []
  var weathers: Set<Weather> = []
  /// What the ways it took were like.
  var kinds: Set<Kind> = []
  /// The places where a fall took a part, and how many were taken.
  private(set) var lostIn: Set<Biome> = []
  private(set) var partsLost = 0
  /// Parts of its own that it found.
  var ownParts = 0
  /// Somewhere else than on the first platform.
  var hasLandedElsewhere = false
  /// It fell before that.
  var hasFallenFirst = false
  /// Platforms since a part went back on, until the next fall.
  var sinceFound: Int?
  /// How many falls there were after leaving each platform.
  var falls: [Int: Int] = [:]
  var islands: Set<Int> = []
  /// How many of the hazards are behind it.
  var hazards = 0

  mutating func found(_ part: Achievement) {
    done.insert(part)
    sinceFound = 0
  }

  mutating func lost(_ parts: Int, in place: Biome) {
    guard parts > 0 else { return }
    lostIn.insert(place)
    partsLost += parts
  }
}

extension Game {
  /// What is achieved on the track, whatever run it is in.
  public var achievements: Set<Achievement> {
    var all = deeds.done.union(phenomena.map(Achievement.init))
    if tally.skips > 0 { all.insert(.skipstone) }
    if tally.bounces > 0 { all.insert(.duck) }
    if tally.isEscaped { all.insert(.escape) }
    if phenomena.isSuperset(of: [.rainbow, .thunder]) { all.insert(.moody) }
    if deeds.weathers.count > 2 { all.insert(.april) }
    return all
  }

  /// Nothing holds it up, on the way over a gap or down beside the road.
  public var isInAir: Bool { status == .driving && hasBegun && !isOnPlatform }

  /// In each step.
  mutating func look() {
    deeds.daytimes.insert(track.daytime)
    deeds.weathers.insert(track.weather(at: car.z))
    guard isOnPlatform else { return }
    if let tunnel = track.tunnel, car.z > tunnel.range.upperBound { deeds.done.insert(.mole) }
    guard deeds.hazards < track.hazards.count, car.z >= track.hazards[deeds.hazards].end else { return }
    let hazard = track.hazards[deeds.hazards]
    deeds.hazards += 1
    guard hazard.isNarrow else { return }
    if model == .monster { deeds.done.insert(.tiptoe) }
    if tally.falls == 0, weather.contains(.windy) { deeds.done.insert(.tightrope) }
  }

  /// Before the fall has taken anything.
  mutating func fell() {
    if track.trait == .easy, track.weather(at: car.z).isEmpty { deeds.done.insert(.excuse) }
    if tally.times >= 3 { deeds.done.insert(.regret) }
    if !deeds.hasLandedElsewhere { deeds.hasFallenFirst = true }
    if let platforms = deeds.sinceFound, platforms < 2 { deeds.done.insert(.typical) }
    deeds.sinceFound = nil
    if !isBelow { deeds.falls[lastPlatform, default: 0] += 1 }
  }

  /// It lost its last part, and what was ahead was the last platform.
  mutating func end() {
    if !isBelow, track.nextChoice == nil, lastPlatform == track.platforms.count - 2 { deeds.done.insert(.almost) }
  }

  /// On another platform than the one it was on last.
  mutating func arrive(at index: Int) {
    guard index != lastPlatform else { return }
    deeds.hasLandedElsewhere = true
    deeds.sinceFound? += 1
    let start = track.platforms[index].start
    if deeds.falls.contains(where: { $0.value > 2 && track.platforms[$0.key].end <= start }) { deeds.done.insert(.stubborn) }
    guard track.phrases[index] == .islands, track.aside.contains(index) else { return }
    deeds.islands.insert(index)
    // The two are made one after the other.
    if deeds.islands.contains(track.aside.contains(index - 1) ? index - 1 : index + 1) { deeds.done.insert(.castaway) }
  }

  /// On the last platform, at the moment the track is done.
  mutating func finish() {
    let (place, weather, isWhole) = (place, track.weather(at: car.z), tally.falls == 0)
    /// All of it goes through the same place.
    func isIn(_ biome: Biome) -> Bool { track.biome == biome && place == biome }
    let hops = track.platforms.indices.count { track.phrases[$0] == .hops && track.phrases[$0 - 1] != .hops }
    let nuts = track.pickups.indices.filter { track.pickups[$0].kind == .nut }
    let reached: [Achievement: Bool] = [
      .uphill: track.slopes.contains { $0.steepness == Slope.all[0] } && hops > 1,
      .wreck: parts == 1,
      .confetti: deeds.partsLost > 2,
      .squirrel: isIn(.forest) && nuts.count > 3 && taken.isSuperset(of: nuts),
      .goat: place == .peaks && weather.contains(.windy) && isWhole,
      .cat: place == .roofs && track.daytime == .night && isWhole,
      .camel: isIn(.desert) && track.trait == .long,
      .oasis: isIn(.desert) && changes.contains(.monsoon),
      .bicycle: model == .trike && changes.contains(.tripod),
      .carsick: model == .bus && (track.trait == .bends || deeds.kinds.contains(.bends)),
      .soggy: model == .paper && weather.contains(.rain),
      .bubbles: model == .soapbox && weather.contains(.rain),
      .charter: model == .bus && changes.contains(.wings),
      .caravan: changes.contains(.camper) && burden == .trailer,
      .scenic: track.notices.contains(.viewpoint) && track.began.contains(.dust),
      .proud: parts == 1 && track.hasFind && !deeds.done.contains(.donor),
    ]
    deeds.done.formUnion(reached.filter(\.value).keys)
  }
}
