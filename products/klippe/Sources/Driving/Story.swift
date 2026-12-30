/// What has happened in one run, as far as an achievement asks for it. It is saved with the run.
struct Story: Codable, Equatable, Sendable {
  /// It was counted from the first track. A run that was saved before this was not.
  var isWhole = true
  /// The run was made from a code.
  var isCoded = false
  var daytimes: Set<Daytime> = []
  /// Where a track was finished.
  var places: Set<Biome> = []
  var falls = 0
  /// Parts of its own that were found.
  var ownParts = 0
  var hasHadUpgrade = false
  /// One that is not common, or a fourth level.
  var hasHadBetter = false
  var removed: Set<Change> = []
  /// Something was taken or paid for in this workshop. Some of it is free.
  var hasTaken = false
  /// What was seen far ahead on the last track.
  var horizon: [Biome] = []

  /// Nothing is known of what came before, so nothing is given for it.
  static let unknown = Story(isWhole: false, hasTaken: true)

  mutating func follow(_ game: Game) {
    daytimes.formUnion(game.deeds.daytimes)
    places.insert(game.place)
    falls += game.tally.falls
    ownParts += game.deeds.ownParts
    horizon = game.track.horizon
  }
}

extension Run {
  /// What is achieved now, on the track it is on.
  func achievements(in game: Game) -> Set<Achievement> {
    var all = game.achievements
    if number == 1, game.deeds.hasFallenFirst { all.insert(.gravity) }
    if story.daytimes.union(game.deeds.daytimes).count == Daytime.allCases.count { all.insert(.jetlag) }
    if story.ownParts + game.deeds.ownParts > 2 { all.insert(.puzzle) }
    guard game.status != .driving else { return all }
    let isFinished = game.status == .finished
    let paid = isFinished ? pay(for: game).reduce(0) { $0 + $1.nuts } : 0
    let isLast = isFinished && number == Self.tracks
    if !isFinished || isLast {
      let nuts = record.nuts + paid
      if nuts > 0, nuts == Int(max(record.jump, game.tally.jump)) { all.insert(.uncanny) }
    }
    guard isFinished else { return all }
    let isWhole = isLast && story.isWhole
    let reached: [Achievement: Bool] = [
      .downhill: isLast,
      .homesick: isLast && game.place == .canyon,
      .overtime: number == 12,
      .penpal: story.isCoded,
      .namesake: number == 1 && code == "K11PPE",
      .tourist: story.places.union([game.place]).count == Biome.allCases.count,
      .windfall: game.track.biome == .forest && game.place == .forest && game.weather.contains(.windy) && paid >= 40,
      .later: isLast && items.count + game.items.count > 1,
      .mint: isWhole && story.falls + game.tally.falls == 0,
      .barefoot: isWhole && !story.hasHadUpgrade,
      .homemade: isWhole && story.hasHadUpgrade && !story.hasHadBetter,
    ]
    return all.union(reached.filter(\.value).keys)
  }

  /// What is achieved by choosing that, before it is done.
  func achievements(choosing option: Option) -> Set<Achievement> {
    guard canChoose(option) else { return [] }
    switch option {
    case .tracks:
      if nuts == 0 { return changes.contains(.hoarder) ? [.optimist] : [] }
      return nuts >= 60 && !story.hasTaken ? [.dragon] : []
    case .buy(let change): return story.removed.contains(change) ? [.boomerang] : []
    case .copy(.echo): return [.parrot]
    case .weld(let change, let lost):
      return lost.rarity(at: level(lost)) == .legendary && change.rarity == .common ? [.bargain] : []
    case .use(.detour, let index): return story.horizon.contains(plans[index].biome) ? [.elsewhere] : []
    default: return []
    }
  }
}
