import Testing

@testable import Driving

private let tick = 1.0 / 120

/// Platform from the start and forward, each as (start, end), with the top at 0.
private func track(_ platforms: [(Double, Double)], length: Double = 10_000) -> Track {
  Track(
    platforms: platforms.map { start, end in
      Box(centre: [0, -0.5, (start + end) / 2], size: [8, 1, end - start])
    },
    length: length)
}

private let straight = track([(-10, 11_000)])

@Test func acceleratesToTopSpeed() {
  var game = Game(track: straight)
  game.advance(by: 3, input: Input())
  #expect(game.speed == 24)
}

@Test func jumpsOncePerPress() {
  var game = Game(track: straight)
  var takeOffs = 0
  var wasUp = false
  for _ in 0..<360 {
    game.advance(by: tick, input: Input(jump: true))
    let isUp = game.car.y > 0
    if isUp, !wasUp { takeOffs += 1 }
    wasUp = isUp
  }
  #expect(takeOffs == 1)
  #expect(!wasUp)
}

@Test func clearsTheWidestGap() {
  var game = Game(track: track([(-10, 60), (72, 500)]))
  while game.car.z < 59.5 { game.advance(by: tick, input: Input()) }
  game.advance(by: 1, input: Input(jump: true))
  #expect(game.car.z > 72)
  #expect(game.car.y == 0)
  #expect(game.speed == 24)
}

@Test func fallingPutsTheCarBack() {
  var game = Game(track: track([(-10, 1500), (1500, 1540), (1600, 2000)]))
  while game.car.y == 0 { game.advance(by: tick, input: Input()) }
  while game.car.y < 0 { game.advance(by: tick, input: Input()) }
  #expect(game.car.z < 1502)
  #expect(game.speed == 0)
  #expect(game.parts == 3)
}

@Test func missingALedgeCostsSpeed() {
  var ledge = track([(-10, 60), (60, 500)])
  ledge.platforms[1].centre.y += 1.5
  var game = Game(track: ledge)
  while game.car.z < 60 { game.advance(by: tick, input: Input()) }
  #expect(game.car.y == 1.5)
  #expect(game.speed == 8)
}

/// The gap is too wide, so the car falls every time.
private let tooWide = track([(-10, 100), (160, 500)])

@Test func aFallTearsOffOnePart() {
  var game = Game(track: tooWide)
  while game.parts == 4 { game.advance(by: tick, input: Input()) }
  #expect(game.parts == 3)
  #expect(game.tally.falls == 1 && game.isOnPlatform && game.car.z < 100)
}

@Test func caughtRightAfterAFallLosesOnePart() {
  var game = Game(track: tooWide)
  while game.parts == 4 { game.advance(by: tick, input: Input()) }
  game.advance(by: 1, input: Input())
  #expect(game.parts == 3)
}

@Test func runIsOverWithoutParts() {
  var game = Game(track: tooWide)
  game.advance(by: 60, input: Input())
  #expect(game.parts == 0)
  #expect(game.status == .over)
}

@Test func finishes() {
  var game = Game(track: track([(-10, 200)], length: 100))
  game.advance(by: 15, input: Input())
  #expect(game.status == .finished)
  #expect(game.isStopped)
  let end = game
  game.advance(by: 1, input: Input(steer: 1, jump: true))
  #expect(game.car == end.car)
}

@Test func slowFrameGivesTheSameResult() {
  let input = Input(steer: 0.3, jump: true)
  var slowFrame = Game(track: Track(seed: 1))
  var fast = Game(track: Track(seed: 1))
  slowFrame.advance(by: 0.5, input: input)
  for _ in 0..<60 { fast.advance(by: tick, input: input) }
  #expect(slowFrame.car == fast.car)
}

@Test func sameInputSameResult() {
  var one = Game(track: Track(seed: 1))
  var two = Game(track: Track(seed: 1))
  for step in 0..<3000 {
    let input = Input(steer: Double(step % 7 - 3) / 3, jump: step % 90 < 10)
    one.advance(by: 0.016, input: input)
    two.advance(by: 0.016, input: input)
  }
  #expect(one == two)
}

@Test func shortFloorIsNotACheckpoint() {
  var game = Game(track: track([(-10, 1000), (1008, 1022), (1080, 2000)]))
  while game.car.y > -5 {
    let jump = game.car.z > 999 && game.car.z < 1005
    game.advance(by: tick, input: Input(jump: jump))
  }
  #expect(game.car.z > 1022)
  while game.car.y < 0 { game.advance(by: tick, input: Input()) }
  #expect(game.car.z < 1000)
}

@Test func doubleJumpCrossesWhatOneJumpCannot() {
  for hasDoubleJump in [false, true] {
    var game = Game(track: track([(-10, 60), (80, 500)]))
    if hasDoubleJump { game.changes = [.airjump] }
    while game.car.z < 59.5 { game.advance(by: tick, input: Input()) }
    game.advance(by: 0.4, input: Input(jump: true))
    game.advance(by: tick, input: Input())
    // Held from here, so a third jump would need another press.
    game.advance(by: 0.9, input: Input(jump: true))
    #expect((game.car.z > 80) == hasDoubleJump)
  }
}

@Test func onlyTwoJumpsInTheAir() {
  var game = Game(track: straight)
  game.changes = [.airjump]
  var highest = 0.0
  for step in 0..<120 {
    game.advance(by: tick, input: Input(jump: step % 2 == 0))
    highest = max(highest, game.car.y)
  }
  #expect(highest < 5)
}

@Test func everySeedIsItsOwnTrack() {
  #expect(Track(seed: 7) == Track(seed: 7))
  let lengths = Set((1...100).map { Track(seed: $0).length })
  #expect(lengths.count == 100)
}

/// To the finish, always to the left.
private func whole(_ seed: UInt64, trait: Driving.Trait? = nil) -> Track {
  var track = Track(seed: seed, trait: trait)
  while track.nextChoice != nil { track = track.taking(.left) }
  return track
}

@Test func noTrackTellsHowLongTheNextIs() {
  let tracks = (1...300 as ClosedRange<UInt64>).map { whole($0) }
  let lengths = tracks.map(\.length).sorted()
  // The middle half alone is spread by more than half a kilometre.
  #expect(lengths[225] - lengths[75] > 500, "\(lengths[0]) \(lengths[75]) \(lengths[225]) \(lengths[299])")
  #expect(Set(tracks.map(\.choices.count)) == [1, 2, 3, 4, 5])
  // From none to many consumables.
  let gifts = tracks.map { $0.choices.flatMap { [$0.left, $0.right] }.count { $0.change != nil } }
  #expect(gifts.contains(0) && gifts.contains { $0 >= 6 })
  // Some give only what is common, and some nearly nothing that is.
  let good = tracks.filter { $0.choices.count >= 3 }.map { track in
    track.choices.flatMap { [$0.left, $0.right] }.compactMap(\.change).count { $0.rarity != .common }
  }
  #expect(good.contains(0) && good.contains { $0 >= 4 })
}

/// How it went on the ways that were taken, or nothing after a fall. As hard as the last track of a run, if
/// nothing else is said, and with platforms that fit the car, as in a run.
private func finishing(
  _ seed: UInt64, weather: Weather? = nil, daytime: Daytime = .midday, biome: Biome = .canyon, difficulty: Double = 1, takingLeft: Bool, changes: Set<Change> = [],
  level: Int = 1, parts: Int = 4
) -> Track? {
  let levels = Dictionary(uniqueKeysWithValues: changes.map { ($0, level) })
  func game(room: Double, reach: Track.Reach = Track.Reach()) -> Game {
    let track = Track(seed: seed, weather: weather, daytime: daytime, biome: biome, room: room, reach: reach, difficulty: difficulty)
    return Game(track: track, changes: changes, levels: levels, parts: parts)
  }
  let first = game(room: 0)
  var game = game(room: first.extraReach, reach: Phrase.isOn ? first.reach : Track.Reach())
  let parts = game.parts
  var pilot = Pilot(takingLeft: takingLeft)
  while game.status == .driving {
    game.advance(by: tick, input: pilot.input(for: game))
    if game.parts < parts || (game.car.z > 40 && game.speed < 24) { return nil }
  }
  return game.status == .finished ? game.track : nil
}

@Test(arguments: 1...300)
func everyTrackCanBeFinished(seed: UInt64) {
  for takingLeft in [true, false] {
    for difficulty in [0, 0.5, 1] {
      let track = finishing(seed, difficulty: difficulty, takingLeft: takingLeft)
      #expect(track != nil, "left \(takingLeft), difficulty \(difficulty)")
      if let track { #expect(track.length > 300 && track.length < 4200 && track.ways.count == track.choices.count) }
    }
  }
}

@Test(arguments: 1...300)
func everyTrackCanBeFinishedAfterTwoLosses(seed: UInt64) {
  let losses: Set<Change> = [.tripod, .paper]
  #expect(finishing(seed, takingLeft: seed % 2 == 0, changes: losses) != nil)
}

@Test(arguments: 1...100)
func aWayGoesOnFromTheSamePlace(seed: UInt64) {
  let track = Track(seed: seed)
  let choice = track.nextChoice!
  let (left, right) = (track.taking(.left), track.taking(.right))
  for one in [left, right] {
    #expect(Array(one.platforms.prefix(track.platforms.count)) == track.platforms)
    #expect(Array(one.winds.prefix(track.winds.count)) == track.winds)
    #expect(one.choices[0] == choice)
  }
  let count = track.platforms.count
  #expect(left.platforms[count...] != right.platforms[count...])
  // They bend away from each other, and not back while the other can be seen.
  func turns(_ track: Track) -> [Double] {
    track.bends.filter { $0.start > choice.end && $0.start < choice.end + Track.seen }.map(\.sharpest)
  }
  #expect(!turns(left).isEmpty && turns(left).allSatisfy { $0 < 0 })
  #expect(!turns(right).isEmpty && turns(right).allSatisfy { $0 > 0 })
}

@Test func aFallAfterAChoiceLeadsBackToTheWayThatWasTaken() {
  var game = Game(track: Track(seed: 3))
  let choice = game.track.nextChoice!
  game.place(on: choice.rightPlatform)
  while game.track.ways.isEmpty { game.advance(by: tick, input: Input()) }
  // Off the end, without a jump.
  while game.car.y >= game.track.platforms[choice.rightPlatform].top { game.advance(by: tick, input: Input()) }
  while !game.isOnPlatform { game.advance(by: tick, input: Input()) }
  #expect(game.track.ways == [.right] && game.car.x == 6.5)
}

@Test func someWaysAreOnlyAnotherKindOfTrack() {
  let choices = (1...400 as ClosedRange<UInt64>).map { Track(seed: $0).nextChoice! }
  #expect(choices.allSatisfy { $0.left != $0.right })
  #expect((40...95).contains(choices.count { $0.left.change == nil && $0.right.change == nil }))
  #expect(
    choices.allSatisfy { (choice: Choice) -> Bool in
      let left = choice.left
      let isAnotherTrack = left.roadType != .road || left.weather != nil || left.daytime != nil
      return isAnotherTrack == (choice.left.change == nil)
    })
  let roadTypes = choices.flatMap { [$0.left, $0.right] }.filter { $0.roadType != .road }.map(\.roadType)
  #expect((110...210).contains(roadTypes.count), "\(roadTypes.count)")
  #expect(Set(roadTypes) == [.easy, .bends, .bumps, .slope, .narrow])
}

/// With one part left, so that the car turns the worst and jumps the highest.
@Test(arguments: [
  Set<Change>([.piston, .echo, .scrap, .streak, .springs, .turbo]), [.airjump, .rocket, .echo, .scrap, .tripod, .spoiler],
  [.paper, .tripod, .sail, .brink, .nomad, .unlimited], [],
])
func everyTrackCanBeFinishedWithTheBestTogether(changes: Set<Change>) {
  for seed in 1...60 as ClosedRange<UInt64> {
    let isFinished = finishing(seed, takingLeft: seed % 2 == 0, changes: changes, level: 3, parts: 1) != nil
    #expect(isFinished, "seed \(seed)")
  }
}

/// The highest level is what changes the driving the most.
@Test(arguments: Change.allCases, [1, 3])
func everyTrackCanBeFinishedWithEachChange(change: Change, level: Int) {
  for seed in 1...20 as ClosedRange<UInt64> {
    let isFinished = finishing(seed, takingLeft: seed % 2 == 0, changes: [change], level: level) != nil
    #expect(isFinished, "seed \(seed)")
  }
}

@Test func theSameOneAgainIsALevelHigher() {
  func taking(_ change: Change, _ game: Game) -> Game {
    var track = Track(seed: 3)
    track.choices[0].left.change = change
    var next = Game(track: track, changes: game.kept, levels: game.levels)
    next.place(on: track.choices[0].leftPlatform)
    while next.track.ways.isEmpty { next.advance(by: tick, input: Input()) }
    return next
  }
  for change in Change.allCases {
    var game = Game(track: straight)
    #expect(game.level(change) == 0 && game.nextLevel(change) == 1)
    for level in 1...3 {
      game = taking(change, game)
      #expect(game.level(change) == level, "\(change)")
    }
    // What is only for one track is gone after it, and as good the next time.
    let next = Game(track: straight, changes: game.kept, levels: game.levels)
    #expect(next.level(change) == (change.kind == .modifier ? 3 : 0))
    #expect(next.nextLevel(change) == 3)
  }
}

@Test func moreLevelsAreMoreOfIt() {
  #expect(Game(track: straight, changes: [.turbo], levels: [.turbo: 3]).topSpeed == 27.5)
  #expect(fallen([.towing], times: 3, level: 3).parts == 4)
  #expect(fallen([.towing], times: 4, level: 3).parts == 3)
  var game = Game(track: straight, changes: [.airjump], levels: [.airjump: 3])
  var jumps = 0
  for step in 0..<200 where step == 0 || !game.isOnPlatform {
    let climb = game.climb
    game.advance(by: tick, input: Input(jump: step % 12 == 0))
    if game.climb > max(0, climb) + 1 { jumps += 1 }
  }
  #expect(jumps == 4)
}

@Test func namesAreShortAndTheirOwn() {
  let names = Change.allCases.map(\.title) + RoadType.allCases.map(\.title) + Biome.allCases.map(\.title) + Phenomenon.allCases.map(\.title)
  #expect(Set(names).count == names.count && names.allSatisfy { $0.count <= 9 })
}

@Test func windPushesOnlyInTheAir() {
  var windy = track([(-10, 60), (68, 500)])
  windy.winds = [3, 0]
  var game = Game(track: windy)
  while game.car.z < 59 { game.advance(by: tick, input: Input()) }
  #expect(game.car.x == 0)
  game.advance(by: 1, input: Input(jump: true))
  #expect(game.car.x > 1.8 && game.car.x < 2.3)
}

@Test func withoutBallastTheWindPushesTwiceAsHard() {
  func pushed(_ changes: Set<Change>) -> Double {
    var windy = straight
    windy.winds = [2]
    var game = Game(track: windy, changes: changes)
    game.advance(by: 1, input: Input(jump: true))
    return game.car.x
  }
  #expect(abs(pushed([.paper]) - 2 * pushed([])) < 1e-9)
}

@Test func theWayTakenDecidesWhatChanges() {
  let track = Track(seed: 3)
  let choice = track.nextChoice!
  for side in [Side.left, .right] {
    var game = Game(track: track)
    game.place(on: choice.platform(side))
    game.advance(by: 2, input: Input())
    #expect(game.track.ways == [side])
    #expect(game.changes == Set([choice[side].change].compactMap { $0 }))
  }
}

@Test func theRoadGivesOnlyWhatLastsOneTrack() {
  for seed in UInt64(1)...100 {
    for trait in [nil, .loaded, .lucky, .long] as [Driving.Trait?] {
      let track = whole(seed, trait: trait)
      let offers = track.choices.map { [$0.left, $0.right].compactMap(\.change) }
      #expect(offers.joined().allSatisfy { $0.kind == .consumable })
      // Never the same on both ways.
      #expect(offers.allSatisfy { Set($0).count == $0.count })
      // All of them come before one comes again, except for the legendary one.
      if trait != .lucky { #expect(Set(offers.joined().filter { $0 != .towing }.prefix(6)).count == min(6, offers.joined().count { $0 != .towing })) }
      if trait == .lucky { #expect(offers.joined().allSatisfy { $0.rarity != .common }) }
    }
  }
}

@Test func aSailFloatsWhileJumpIsHeld() {
  func reach(_ changes: Set<Change>, holding: Bool) -> Double {
    var game = Game(track: straight, changes: changes)
    game.advance(by: 3, input: Input())
    let start = game.car.z
    game.advance(by: tick, input: Input(jump: true))
    while game.car.y > 0 { game.advance(by: tick, input: Input(jump: holding)) }
    return game.car.z - start
  }
  let plain = reach([], holding: true)
  #expect(reach([.wings], holding: false) == plain)
  #expect(reach([.wings], holding: true) > plain + 1)
  // Losing the ballast makes the sail better.
  #expect(reach([.wings, .paper], holding: true) > reach([.wings], holding: true) + 1)
}

@Test func aLostSkiTurnsWorseAndJumpsHigher() {
  let whole = Game(track: straight)
  let lame = Game(track: straight, changes: [.tripod])
  #expect(lame.turning == 0.75)
  #expect(lame.jumpHeight > whole.jumpHeight + 0.5)
}

@Test(arguments: 1...100)
func windKeepsItsDirectionAndChangesSlowly(seed: UInt64) {
  let winds = Track(seed: seed).winds
  #expect(winds.allSatisfy { $0 > 0 } || winds.allSatisfy { $0 < 0 })
  #expect(zip(winds, winds.dropFirst()).allSatisfy { abs($0 - $1) < 0.3 })
  #expect(winds.allSatisfy { abs($0) < 4 })
}

/// Drives off the end of a platform at 60 with a touch at a time after the edge.
private func height(touching delay: Double) -> Double {
  var game = Game(track: track([(-10, 60), (200, 500)]))
  while game.isOnPlatform { game.advance(by: tick, input: Input()) }
  if delay > 0 { game.advance(by: delay, input: Input()) }
  var highest = game.car.y
  for _ in 0..<60 {
    game.advance(by: tick, input: Input(jump: true))
    highest = max(highest, game.car.y)
  }
  return highest
}

@Test func aTouchRightAfterTheEdgeIsStillAJump() {
  #expect(height(touching: 0.1) > 2)
  #expect(height(touching: 0.14) < 1)
}

@Test(arguments: [(0.1, true), (0.2, false)])
func aTouchRightBeforeLandingIsKept(early: Double, isKept: Bool) {
  var game = Game(track: straight)
  game.advance(by: 3, input: Input())
  game.advance(by: tick, input: Input(jump: true))
  // A jump on level ground takes 0.7 seconds.
  game.advance(by: 0.7 - early, input: Input())
  #expect(!game.isOnPlatform)
  game.advance(by: tick, input: Input(jump: true))
  game.advance(by: 0.3, input: Input())
  #expect(!game.isOnPlatform == isKept)
}

@Test func aJumpIsAsHighAsItSays() {
  var game = Game(track: straight)
  var highest = 0.0
  for _ in 0..<100 {
    game.advance(by: tick, input: Input(jump: true))
    highest = max(highest, game.car.y)
  }
  #expect(abs(highest - game.jumpHeight) < 0.1)
}

@Test(arguments: [(0.2, true), (0.4, false)])
func aLandingThatJustMissesIsMovedIn(miss: Double, lands: Bool) {
  var beside = track([(-10, 60), (68, 500)])
  beside.platforms[1].centre.x = 4 + miss
  var game = Game(track: beside)
  while game.car.z < 59 { game.advance(by: tick, input: Input()) }
  for _ in 0..<90 where !game.isOnPlatform || game.car.z < 60 {
    game.advance(by: tick, input: Input(jump: true))
  }
  #expect(game.isOnPlatform == lands)
  if lands { #expect(abs(game.car.x - miss) < 1e-9) }
}

@Test func theSledSlidesOnAfterTheThumbIsLifted() {
  var game = Game(track: straight)
  game.advance(by: tick, input: Input(steer: 1))
  #expect(game.car.x < 0.01)
  game.advance(by: 0.2, input: Input(steer: 1))
  let lifted = game.car.x
  game.advance(by: 0.5, input: Input())
  #expect(game.car.x > lifted + 0.5 && game.car.x < lifted + 0.9)
}

@Test func everythingStandsStillWhenAPartIsTornOff() {
  var game = Game(track: tooWide)
  while game.parts == 4 { game.advance(by: tick, input: Input()) }
  let torn = game.car
  game.advance(by: 0.07, input: Input(steer: 1))
  #expect(game.car == torn)
  game.advance(by: 0.1, input: Input(steer: 1))
  #expect(game.car.z > torn.z)
}

@Test func theRarestIsSeldomOffered() {
  var counts: [Change.Rarity: Int] = [:]
  for seed in 1...2000 as ClosedRange<UInt64> {
    let choice = Track(seed: seed).choices[0]
    if let change = choice.left.change { counts[change.rarity, default: 0] += 1 }
  }
  let shares = Change.Rarity.allCases.map { Double(counts[$0, default: 0]) / Double(counts.values.reduce(0, +)) }
  #expect(shares[0] > 0.5 && shares[1] > 0.2 && (0.03...0.12).contains(shares[2]), "\(shares)")
  #expect(shares[3] > 0 && shares[3] < 0.02)
  for kind in [Change.Kind.modifier, .consumable] {
    #expect(Set(Change.allCases.filter { $0.kind == kind }.map(\.rarity)).count == 4)
  }
}

@Test func onlyModifiersAreKeptForTheNextTrack() {
  let game = Game(track: straight, changes: [.turbo, .ramp, .tripod, .towing])
  #expect(game.kept == [.turbo, .tripod])
}

/// Drives off the road again and again. Each gap is too wide, and each platform can be driven on.
private func fallen(_ changes: Set<Change>, times: Int = 1, level: Int = 1) -> Game {
  let levels = Dictionary(uniqueKeysWithValues: changes.map { ($0, level) })
  let platforms: [(Double, Double)] = (0..<8).map { (index: Int) -> (Double, Double) in
    let start = Double(index) * 160 - 10
    return (start, start + 100)
  }
  let wide = track(platforms, length: 1200)
  var game = Game(track: wide, changes: changes, levels: levels)
  while game.tally.falls < times, game.status == .driving { game.advance(by: tick, input: Input()) }
  return game
}

@Test func aShieldTakesOneFall() {
  #expect(fallen([]).parts == 3)
  #expect(fallen([.towing]).parts == 4)
  #expect(fallen([.towing]).changes.isEmpty)
  #expect(fallen([.towing], times: 2).parts == 3)
}

@Test func extraPartsAreThereAtOnce() {
  func taking(_ change: Change) -> (before: Game, after: Game) {
    var track = Track(seed: 3)
    track.choices[0].left.change = change
    var game = Game(track: track)
    game.place(on: track.choices[0].leftPlatform)
    var before = game
    while !game.changes.contains(change) {
      before = game
      game.advance(by: tick, input: Input())
    }
    return (before, game)
  }
  #expect(taking(.garage).after.parts == 5)
}

@Test func whatIsBetterIsBetter() {
  func game(_ changes: Set<Change>) -> Game {
    var game = Game(track: straight, changes: changes)
    game.advance(by: 4, input: Input())
    return game
  }
  #expect(game([.turbo]).speed == 25.5)
  #expect(game([.steering]).turning > 1)
  #expect(game([.springs]).jumpHeight > game([]).jumpHeight + 0.3)
  var windy = straight
  windy.winds = [3]
  #expect(Game(track: windy).wind == 3)
}

@Test(arguments: Weather.allCases, [Set<Change>(), [.sail, .nomad, .splash], [.tripod, .paper]])
func everyTrackCanBeFinishedInAllWeather(weather: Weather, changes: Set<Change>) {
  for seed in 1...20 as ClosedRange<UInt64> {
    #expect(Track(seed: seed, weather: weather).weather == weather)
    let isFinished = finishing(seed, weather: weather, takingLeft: seed % 2 == 0, changes: changes, level: 3) != nil
    #expect(isFinished, "seed \(seed)")
  }
}

@Test func theWeatherChangesOnlyWhereASignSaysSo() {
  var changed = 0
  for seed in 1...200 as ClosedRange<UInt64> {
    let track = Track(seed: seed)
    for side in [Side.left, .right] {
      let way = track.nextChoice![side]
      #expect(way.change == nil || way.weather == nil)
      #expect(way.weather != track.weather)
      let after = track.taking(side)
      // A sign has one kind, never what arises when two come together, and it comes on top of what is there.
      if let weather = way.weather {
        #expect(([.clear] + Biome.canyon.kinds).contains(weather))
        #expect(after.weather == (weather.isEmpty ? .clear : track.weather.union(weather)))
        changed += 1
      } else {
        #expect(after.weather == track.weather)
      }
      #expect(after.daytime == way.daytime ?? track.daytime && after.hasOwnDaytime == (way.daytime != nil))
    }
  }
  #expect(changed > 20)
}

@Test func theWeatherChangesTheDrivingAndChangesAnswerIt() {
  func game(_ weather: Weather, _ changes: Set<Change> = [], level: Int = 3, in biome: Biome = .canyon) -> Game {
    let levels = Dictionary(uniqueKeysWithValues: changes.map { ($0, level) })
    return Game(track: Track(seed: 3, weather: weather, daytime: .evening, biome: biome), changes: changes, levels: levels)
  }
  func airTime(_ game: Game) -> Double {
    var game = game
    game.advance(by: tick, input: Input(jump: true))
    var time = tick
    while !game.isOnPlatform {
      game.advance(by: tick, input: Input())
      time += tick
    }
    return time
  }
  #expect(game(.rain).grip < game(.clear).grip)
  #expect(game(.rain, [.splash], level: 1).grip == game(.clear).grip)
  #expect(game(.rain, [.splash], level: 1).topSpeed == 24 && game(.rain, [.splash]).topSpeed == 26)
  #expect(game(.dust).dust == 1 && game(.clear).dust == 0)
  #expect(game(.dust, [.lamps]).dust == 0.35)
  #expect(game(.rain, in: .roofs).grip == game(.clear).grip && game(.rain, in: .sea).grip == game(.rain).grip)
  #expect(airTime(game(.clear, in: .desert)) > airTime(game(.clear)) * 1.08)
  #expect(abs(game(.windy).wind) > abs(game(.clear).wind) * 1.5)
  #expect(game(.windy, [.sail]).topSpeed > game(.clear, [.sail]).topSpeed)
  #expect(game(.clear, [.nomad]).topSpeed == 24 && game(.dust, [.nomad]).topSpeed == 27)
}

/// Each biome has a rule of its own, also together with all weather it can have.
@Test(arguments: Biome.allCases) func everyBiomeCanBeFinishedInAllItsWeather(biome: Biome) {
  for (index, weather) in Set(biome.weathers).sorted(by: { $0.rawValue < $1.rawValue }).enumerated() {
    for seed in 1...5 as ClosedRange<UInt64> {
      let isLeft = (Int(seed) + index).isMultiple(of: 2)
      #expect(finishing(seed, weather: weather, biome: biome, takingLeft: isLeft) != nil, "\(biome) \(weather) seed \(seed)")
    }
  }
}

@Test func biomesChangeTheDriving() {
  func game(_ biome: Biome) -> Game { Game(track: Track(seed: 3, weather: .clear, daytime: .evening, biome: biome)) }
  #expect(game(.desert).lift > 0 && game(.canyon).lift == 0)
  #expect(abs(game(.forest).wind) < abs(game(.canyon).wind) && abs(game(.canyon).wind) < abs(game(.peaks).wind))
}

/// None is on a sign or there from the start with two kinds, and each can be met.
@Test func phenomenaAriseFromWhatComesTogether() {
  #expect(Biome.allCases.allSatisfy { $0.weathers.allSatisfy { !$0.isPair } })
  var met: Set<Phenomenon> = []
  for biome in Biome.allCases {
    for daytime in Daytime.allCases {
      for seed in 1...60 as ClosedRange<UInt64> {
        var track = Track(seed: seed, daytime: daytime, biome: biome)
        while let choice = track.nextChoice {
          met.formUnion(track.phenomena)
          // Only thunder needs luck too.
          #expect(!track.weather.isPair || track.weather == [.rain, .windy] && biome != .peaks || !track.phenomena.isEmpty)
          track = track.taking(choice.left.weather != nil ? .left : .right)
        }
        met.formUnion(track.phenomena)
      }
    }
  }
  #expect(met == Set(Phenomenon.allCases))
}

/// Those that nature can show at the same time, and no others. Each has its own chance.
@Test func whatBelongsTogetherIsSeenTogether() {
  var pairs: Set<Set<Phenomenon>> = []
  for biome in Biome.allCases {
    for weather in [.clear] + biome.kinds + [[.rain, .windy], [.rain, .dust], [.dust, .windy]] where weather.isSubset(of: biome.kinds.reduce([]) { $0.union($1) }) {
      for daytime in Daytime.allCases {
        let fitting = Phenomenon.allCases.filter { $0.fits(weather, in: biome, at: daytime) }
        #expect(fitting.count < 3)
        guard fitting.count == 2 else { continue }
        pairs.insert(Set(fitting))
        let seen = (1...60 as ClosedRange<UInt64>).map { Track(seed: $0, weather: weather, daytime: daytime, biome: biome).phenomena }
        // Both, one, the other and none.
        #expect(Set(seen).count == 4, "\(fitting)")
      }
    }
  }
  #expect(pairs == [[.fogsea, .aurora], [.rainbow, .thunder], [.seaglow, .thunder]])
}

@Test func bothThatAreThereCount() {
  let track = (1...60 as ClosedRange<UInt64>).map { Track(seed: $0, weather: .clear, daytime: .night, biome: .peaks) }
    .first { $0.phenomena.count == 2 }!
  var game = Game(track: track)
  var pilot = Pilot(takingLeft: true)
  while game.car.z < 200 { game.advance(by: tick, input: pilot.input(for: game)) }
  #expect(game.achievements.isSuperset(of: [.seen(.fogsea), .seen(.aurora)]))
}

@Test func aPhenomenonCountsAfterSomeTimeInIt() {
  var game = Game(track: Track(seed: 3, weather: [.rain, .windy], biome: .peaks))
  game.advance(by: 2, input: Input())
  #expect(game.phenomena.isEmpty)
  var pilot = Pilot(takingLeft: true)
  while game.car.z < 200 { game.advance(by: 1.0 / 120, input: pilot.input(for: game)) }
  #expect(game.phenomena.first == .blizzard)
}

/// The first tracks where a phenomenon is there from the start.
private func tracks(with phenomenon: Phenomenon, _ biome: Biome, _ daytime: Daytime, difficulty: Double = 0.5) -> [Track] {
  (1...80 as ClosedRange<UInt64>).map { Track(seed: $0, weather: .clear, daytime: daytime, biome: biome, difficulty: difficulty) }
    .filter { $0.phenomena.contains(phenomenon) }
}

@Test func warmAirMakesSomeJumpsLonger() {
  let track = tracks(with: .dustdevil, .canyon, .midday)[0]
  #expect(!track.warm.isEmpty && track.warm.count < track.platforms.count / 2)
  var (warm, cold) = (Game(track: track), Game(track: track))
  warm.place(on: track.warm.min()!)
  cold.place(on: track.warm.min()! + 1)
  #expect(warm.lift > 0 && cold.lift == 0)
}

@Test func iceIsOnTheLeftAndSlippery() {
  let track = tracks(with: .ice, .canyon, .morning)[0]
  var game = Game(track: track)
  func grip(_ steer: Double, _ changes: Set<Change> = []) -> Double {
    var game = Game(track: track, changes: changes)
    for _ in 0..<40 { game.advance(by: tick, input: Input(steer: steer)) }
    return game.grip
  }
  game.advance(by: tick, input: Input())
  #expect(grip(-1) < grip(1) / 2)
  #expect(grip(-1, [.splash]) == grip(1))
}

@Test func oneOfTheWaysGoesDownIntoTheFog() {
  var checked = 0
  for track in tracks(with: .fogsea, .peaks, .morning) {
    let ways = [Side.left, .right].map(track.taking).filter { $0.phenomena.contains(.fogsea) }
    guard ways.count == 2 else { continue }
    checked += 1
    #expect(ways.count { !$0.fog.isEmpty } == 1)
    let low = ways.first { !$0.fog.isEmpty }!, high = ways.first { $0.fog.isEmpty }!
    let first = track.platforms.count
    #expect(low.platforms[first].top < high.platforms[first].top - 3)
    let (inside, above) = (Game(track: low), Game(track: high))
    #expect(inside.wind(from: first) == 0 && above.wind(from: first) != 0)
  }
  #expect(checked > 3)
}

/// Each of them can be finished with a new car, and with one that has lost most.
@Test(arguments: [(Phenomenon.dustdevil, Biome.canyon, Daytime.midday), (.ice, .canyon, .morning), (.ice, .forest, .morning), (.fogsea, .peaks, .evening), (.fogsea, .peaks, .night)])
func aTrackCanBeFinishedInAPhenomenon(phenomenon: Phenomenon, biome: Biome, daytime: Daytime) {
  for difficulty in [0, 0.5, 1] {
    for track in tracks(with: phenomenon, biome, daytime, difficulty: difficulty).prefix(20) {
      for isLeft in [true, false] {
        #expect(finishing(track.seed, weather: .clear, daytime: daytime, biome: biome, difficulty: difficulty, takingLeft: isLeft) != nil, "seed \(track.seed), left \(isLeft), \(difficulty)")
      }
    }
  }
}

@Test func aHazardPaysAndASlopeIsFaster() {
  var seen: Set<RoadType> = []
  for seed in 1...400 as ClosedRange<UInt64> where seen.count < 2 {
    let track = Track(seed: seed)
    guard let choice = track.nextChoice else { continue }
    for side in [Side.left, .right] where choice[side].roadType.isHazard && !seen.contains(choice[side].roadType) {
      let roadType = choice[side].roadType
      seen.insert(roadType)
      var game = Game(track: track)
      var pilot = Pilot(taking: side)
      var fastest = 0.0
      while game.status == .driving, game.tally.hazards == 0 {
        game.advance(by: tick, input: pilot.input(for: game))
        if game.isOnSlope { fastest = max(fastest, game.topSpeed) }
      }
      #expect(game.tally.hazards == (roadType == .slope ? 2 : 4) && game.tally.falls == 0, "\(roadType) \(seed)")
      #expect(roadType == .slope ? fastest >= 28 : fastest == 0)
      if roadType == .narrow { #expect(game.track.platforms.contains { $0.size.x == 2.5 }) }
    }
  }
  #expect(seen.count == 2)
}

/// Only on a way whose sign says so, and not on a track that begins with it.
@Test func aWindyWayPays() {
  #expect(Track(seed: 3, weather: .windy).hazards.allSatisfy { $0.nuts != 3 })
  for seed in 1...400 as ClosedRange<UInt64> {
    let track = Track(seed: seed)
    guard let choice = track.nextChoice, let side = [Side.left, .right].first(where: { choice[$0].weather == .windy }) else { continue }
    let calm = Game(track: track)
    var game = calm
    var pilot = Pilot(taking: side)
    while game.status == .driving, game.tally.hazards == 0 { game.advance(by: tick, input: pilot.input(for: game)) }
    #expect(game.tally.hazards == 3 && abs(game.strongestWind) > abs(calm.strongestWind))
    return
  }
  Issue.record("No windy way")
}

private func skipping(_ seed: UInt64, _ changes: Set<Change>, level: Int, parts: Int, side: Side) -> Game {
  let levels = Dictionary(uniqueKeysWithValues: changes.map { ($0, level) })
  func game(room: Double) -> Game {
    Game(track: Track(seed: seed, weather: .clear, daytime: .evening, room: room), changes: changes, levels: levels, parts: parts)
  }
  var game = game(room: game(room: 0).extraReach)
  var pilot = Pilot(taking: side)
  while !game.isStopped { game.advance(by: tick, input: pilot.input(for: game)) }
  return game
}

/// A car that is too fast for the platforms after a choice skips on, and does not fall.
@Test func aVeryFastCarSkipsAsAStoneDoes() {
  var skips = 0
  for seed in UInt64(1)...60 {
    let game = skipping(seed, [.turbo, .springs, .highway, .unlimited, .tripod, .ramp], level: 3, parts: 1, side: .right)
    skips += game.tally.skips
    #expect(game.tally.falls == 0 && game.status == .finished, "\(seed)")
  }
  #expect(skips > 10)
}

/// Drives off the first edge without a jump, until the car is on the road again.
private func drivingOff(_ seed: UInt64, _ biome: Biome, _ changes: Set<Change>) -> (game: Game, isFast: Bool) {
  let levels = Dictionary(uniqueKeysWithValues: changes.map { ($0, 3) })
  var game = Game(track: Track(seed: seed, weather: .clear, daytime: .midday, biome: biome), changes: changes, levels: levels)
  while game.isOnPlatform { game.advance(by: tick, input: Input()) }
  let isFast = game.speed >= Feel.skipSpeed
  while !game.isOnPlatform, game.status == .driving { game.advance(by: tick, input: Input()) }
  return (game, isFast)
}

/// It costs nothing then, and a car that is not fast loses a part as everywhere else.
@Test func aFastCarBouncesOnceOnTheSea() {
  let quick: Set<Change> = [.turbo, .highway, .unlimited]
  var bounces = 0
  for seed in UInt64(1)...60 {
    let (slow, _) = drivingOff(seed, .sea, [])
    #expect(slow.tally.falls == 1 && slow.tally.bounces == 0 && slow.parts == Feel.parts - 1)
    let (fast, isFast) = drivingOff(seed, .sea, quick)
    if isFast {
      // The others got up by the edge, as they do everywhere.
      bounces += fast.tally.bounces
      #expect(fast.tally.bounces <= 1 && fast.tally.falls == 0 && fast.parts == Feel.parts && fast.tally.skips == 0, "\(seed)")
    }
    let (elsewhere, _) = drivingOff(seed, .canyon, quick)
    #expect(elsewhere.tally.bounces == 0)
  }
  #expect(bounces > 10)
}

/// The road ahead is lower, so the sea is too, and further down than a fall from the road is.
@Test(arguments: [0.0, 2, 3, 4, 6])
func aBounceIsNoFallWhereTheRoadGoesDown(drop: Double) {
  let quick: [Change: Int] = [.turbo: 3, .highway: 3, .unlimited: 3]
  var track = Track(
    platforms: [
      Box(centre: [0, -0.5, 100], size: [8, 1, 220]), Box(centre: [0, -0.5 - drop, 245], size: [8, 1, 20]),
      Box(centre: [0, -0.5 - drop, 400], size: [8, 1, 200]),
    ], length: 10_000)
  track.biome = .sea
  var game = Game(track: track, changes: Set(quick.keys), levels: quick)
  while game.isOnPlatform { game.advance(by: tick, input: Input()) }
  #expect(game.speed >= Feel.skipSpeed)
  while !game.isOnPlatform, game.status == .driving, game.tally.falls == 0 { game.advance(by: tick, input: Input()) }
  #expect(game.tally.bounces == 1 && game.tally.falls == 0 && game.parts == Feel.parts)
}

/// The thumb is held to one side all the way, and has no say while the car is thrown to the next platform.
@Test func aBounceIsTheSameWithAThumb() {
  var bounces = 0
  for seed in UInt64(1)...60 {
    let track = Track(seed: seed, weather: .clear, daytime: .midday, biome: .sea)
    var game = Game(track: track, changes: [.turbo, .highway, .unlimited], levels: [.turbo: 3, .highway: 3, .unlimited: 3])
    while game.isOnPlatform { game.advance(by: tick, input: Input(moved: 0)) }
    while !game.isOnPlatform, game.status == .driving, game.tally.falls == 0 {
      let isThrown = game.tally.bounces > 0
      game.advance(by: tick, input: Input(moved: isThrown ? 0.05 : 0))
      if isThrown, !game.isOnPlatform { #expect(abs(game.aim - game.car.x) < 0.5) }
    }
    bounces += game.tally.bounces
    #expect(game.tally.falls == 0, "\(seed)")
  }
  #expect(bounces > 10)
}

@Test func eachAchievementCanBeReadAgain() {
  for one in Achievement.allCases { #expect(Achievement(name: one.name) == one) }
}

@Test func anOrdinaryCarDoesNotSkip() {
  for seed in UInt64(1)...60 {
    for changes in [[], [.airjump], [.turbo, .springs], [.turbo, .springs, .airjump, .rocket]] as [Set<Change>] {
      #expect(skipping(seed, changes, level: 2, parts: 4, side: .left).tally.skips == 0, "\(seed) \(changes)")
    }
  }
}

/// Jumps at an edge at an ordinary speed, over a platform that is short, towards many more.
@Test func aCarWithWaterskiSkipsOnFromWhatItFliesOver() {
  func skips(_ level: Int) -> (skips: Int, falls: Int) {
    let short = (0..<14).map { Box(centre: [0, -0.5, 66 + Double($0) * 18], size: [6, 1, 4]) }
    let road = [Box(centre: [0, -0.5, 25], size: [8, 1, 70])] + short + [Box(centre: [0, -0.5, 400], size: [8, 1, 160])]
    var game = Game(track: Track(platforms: road, length: 440), changes: level == 0 ? [] : [.waterski], levels: [.waterski: level])
    while game.car.z < 59.5 { game.advance(by: tick, input: Input()) }
    while !game.isOnPlatform || game.car.z < 61, game.tally.falls == 0, !game.isStopped {
      game.advance(by: tick, input: Input(jump: game.car.z < 61))
    }
    while game.tally.skips > 0, game.tally.falls == 0, !game.isStopped { game.advance(by: tick, input: Input()) }
    return (game.tally.skips, game.tally.falls)
  }
  #expect((0...3).map { skips($0).skips } == [0, 5, 7, 9])
}
