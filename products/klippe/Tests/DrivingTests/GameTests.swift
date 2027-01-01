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

/// The outside of a bend used to take speed down to 18. It no longer does.
@Test func theOutsideOfABendKeepsTopSpeed() {
  var track = Track(platforms: [Box(centre: [0, -0.5, 1000], size: [12, 1, 2040])], length: 1500)
  track.bends = [Bend(start: 100, length: 80, sharpest: 1 / 50)]
  var game = Game(track: track)
  game.advance(by: 3, input: Input())
  while game.car.z < 170 {
    game.advance(by: tick, input: Input(steer: game.car.x > -4 ? -1 : 0))
  }
  #expect(game.car.z > 140 && game.speed > 23, "z \(game.car.z) x \(game.car.x) speed \(game.speed)")
}

/// Uphill used to take speed. Downhill still gives it. No seed gives a climb, so this one is made here.
@Test func uphillDoesNotTakeSpeed() {
  func topSpeed(steepness: Double) -> Double {
    var track = straight
    track.slopes = [Slope(range: 100...200, steepness: steepness)]
    var game = Game(track: track)
    game.put(at: [0, 0, 200])
    return game.topSpeed
  }
  #expect(topSpeed(steepness: -0.1) == Feel.topSpeed)
  #expect(topSpeed(steepness: 0.1) > Feel.topSpeed)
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
  var game = Game(track: track([(-10, 1500), (1500, 1540), (1600, 2000)]), nuts: 1)
  while game.car.y == 0 { game.advance(by: tick, input: Input()) }
  while game.car.y < 0 { game.advance(by: tick, input: Input()) }
  #expect(game.car.z < 1502)
  #expect(game.speed == 0)
}

/// The front of a platform used to take the speed down to 8. It no longer does.
@Test func missingALedgeKeepsSpeed() {
  var ledge = track([(-10, 60), (60, 500)])
  ledge.platforms[1].centre.y += 1.5
  var game = Game(track: ledge)
  while game.car.z < 60 { game.advance(by: tick, input: Input()) }
  #expect(game.car.y == 1.5)
  #expect(game.speed > 8)
}

/// The gap is too wide, so the car falls every time.
private let tooWide = track([(-10, 100), (160, 500)])

@Test func aFallCostsOnce() {
  var game = Game(track: tooWide, nuts: 3)
  while game.tally.falls == 0 { game.advance(by: tick, input: Input()) }
  #expect(game.nuts == 0 && game.status == .driving && game.isOnPlatform && game.car.z < 100)
  game.advance(by: 1, input: Input())
  #expect(game.tally.falls == 1)
}

@Test func theRunIsOverWithoutNuts() {
  var game = Game(track: tooWide)
  game.advance(by: 60, input: Input())
  #expect(game.tally.falls == 1 && game.status == .over)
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
  var game = Game(track: track([(-10, 1000), (1008, 1022), (1080, 2000)]), nuts: 1)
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
    var game = Game(track: track([(-10, 60), (80, 500)]), model: hasDoubleJump ? .buggy : .commuter)
    while game.car.z < 59.5 { game.advance(by: tick, input: Input()) }
    game.advance(by: 0.4, input: Input(jump: true))
    game.advance(by: tick, input: Input())
    // Held from here, so a third jump would need another press.
    game.advance(by: 0.9, input: Input(jump: true))
    #expect((game.car.z > 80) == hasDoubleJump)
  }
}

@Test func onlyTwoJumpsInTheAir() {
  var game = Game(track: straight, model: .buggy)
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
}

/// How it went on the ways that were taken, or nothing after a fall. As hard as the last track of a run, if
/// nothing else is said, and with platforms that fit the car, as in a run.
private func finishing(
  _ seed: UInt64, weather: Weather? = nil, daytime: Daytime = .midday, biome: Biome = .canyon, difficulty: Double = 1, takingLeft: Bool, upgrades: Set<Upgrade> = [],
  level: Int = 1, model: Model = .commuter
) -> Track? {
  let levels = Dictionary(uniqueKeysWithValues: upgrades.map { ($0, level) })
  func game(room: Double, reach: Track.Reach = Track.Reach()) -> Game {
    let track = Track(seed: seed, weather: weather, daytime: daytime, biome: biome, room: room, reach: reach, difficulty: difficulty)
    return Game(track: track, upgrades: levels, model: model)
  }
  let first = game(room: 0)
  var game = game(room: first.extraReach, reach: first.reach)
  var pilot = Pilot(takingLeft: takingLeft)
  while game.status == .driving {
    game.advance(by: tick, input: pilot.input(for: game))
    // Not stalled.
    if game.tally.falls > 0 || (game.car.z > game.track.start + 40 && game.speed < min(22, game.topSpeed - 2)) { return nil }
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

@Test(arguments: Model.allCases, [Weather.clear, .rain, .windy])
func everyTrackCanBeFinishedInEachCar(model: Model, weather: Weather) {
  for seed in 1...50 as ClosedRange<UInt64> {
    #expect(finishing(seed, weather: weather, takingLeft: seed % 2 == 0, model: model) != nil, "seed \(seed)")
  }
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
  var game = Game(track: (1...80 as ClosedRange<UInt64>).lazy.map { Track(seed: $0) }.first { $0.nextChoice!.right.kinds.isEmpty }!, nuts: 1)
  let choice = game.track.nextChoice!
  game.place(on: choice.rightPlatform)
  while game.track.ways.isEmpty { game.advance(by: tick, input: Input()) }
  // Off the end, without a jump.
  while game.car.y >= game.track.platforms[choice.rightPlatform].top { game.advance(by: tick, input: Input()) }
  while !game.isOnPlatform { game.advance(by: tick, input: Input()) }
  #expect(game.track.ways == [.right] && abs(game.car.x - game.track.platforms[choice.rightPlatform].centre.x) < 0.1)
}

@Test func someWaysAreOnlyAnotherKindOfTrack() {
  let choices = (1...400 as ClosedRange<UInt64>).map { Track(seed: $0).nextChoice! }
  #expect(choices.allSatisfy { $0.left != $0.right })
  let ways = choices.flatMap { [$0.left, $0.right] }
  #expect(Set(ways.map(\.kinds)) == Set([[]] + Kind.allCases.map { [$0] }))
}

@Test(arguments: [
  Set<Upgrade>([.turbo, .nitro, .jets, .noLimit, .tuneUp]), [.jets, .wings, .airBrake], [.chains, .spoiler, .headlights], [.nitro, .wings, .turbo], [],
])
func everyTrackCanBeFinishedWithTheBestTogether(upgrades: Set<Upgrade>) {
  for seed in 1...60 as ClosedRange<UInt64> {
    let isFinished = finishing(seed, takingLeft: seed % 2 == 0, upgrades: upgrades, level: 3) != nil
    #expect(isFinished, "seed \(seed)")
  }
}

/// The highest level is what changes the driving the most.
@Test(arguments: Upgrade.allCases, [1, 3])
func everyTrackCanBeFinishedWithEachUpgrade(upgrade: Upgrade, level: Int) {
  for seed in 1...20 as ClosedRange<UInt64> {
    let isFinished = finishing(seed, takingLeft: seed % 2 == 0, upgrades: [upgrade], level: level) != nil
    #expect(isFinished, "seed \(seed)")
  }
}

@Test func namesAreShortAndTheirOwn() {
  let names = Upgrade.allCases.map(\.title) + RoadType.allCases.map(\.title) + Biome.allCases.map(\.title) + Phenomenon.allCases.map(\.title)
  #expect(Set(names).count == names.count && names.allSatisfy { $0.count <= 11 })
}

@Test func windPushesOnlyInTheAir() {
  var windy = track([(-10, 60), (68, 500)])
  windy.weather = .windy
  // The same push as before, when wind blew in all weather.
  windy.winds = [3 / Feel.windyWind, 0]
  var game = Game(track: windy)
  while game.car.z < 59 { game.advance(by: tick, input: Input()) }
  #expect(game.car.x == 0)
  game.advance(by: 1, input: Input(jump: true))
  #expect(game.car.x > 1.8 && game.car.x < 2.3)
}

@Test func theWayTakenIsTheOneTheCarIsOn() {
  let track = Track(seed: 3)
  let choice = track.nextChoice!
  for side in [Side.left, .right] {
    var game = Game(track: track)
    game.place(on: choice.platform(side))
    game.advance(by: 2, input: Input())
    #expect(game.track.ways == [side])
  }
}

@Test func wingsCarryItWhileJumpIsHeld() {
  func reach(_ upgrades: [Upgrade: Int], holding: Bool) -> Double {
    var game = Game(track: straight, upgrades: upgrades)
    game.advance(by: 3, input: Input())
    let start = game.car.z
    game.advance(by: tick, input: Input(jump: true))
    while game.car.y > 0 { game.advance(by: tick, input: Input(jump: holding)) }
    return game.car.z - start
  }
  let plain = reach([:], holding: true)
  #expect(reach([.wings: 1], holding: false) == plain)
  #expect(reach([.wings: 1], holding: true) > plain + 1)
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

@Test func everythingStandsStillAfterAFall() {
  var game = Game(track: tooWide, nuts: 1)
  while game.tally.falls == 0 { game.advance(by: tick, input: Input()) }
  let torn = game.car
  game.advance(by: 0.07, input: Input(steer: 1))
  #expect(game.car == torn)
  game.advance(by: 0.1, input: Input(steer: 1))
  #expect(game.car.z > torn.z)
}

@Test func theRarestIsSeldomOffered() {
  var random = SeededRandom(state: 3)
  var counts: [Rarity: Int] = [:]
  for _ in 0..<20_000 { counts[Upgrade.draw(from: Upgrade.allCases, using: &random)!.rarity, default: 0] += 1 }
  for rarity in Rarity.allCases {
    #expect(abs(Double(counts[rarity, default: 0]) / 20 - Double(rarity.share)) < 15, "\(rarity)")
  }
  #expect(Set(Upgrade.allCases.map(\.rarity)).count == 4)
}

/// The first fall in the run, whatever the revs are, and then no more.
@Test func theSpareWheelTakesOneFall() {
  var game = Game(track: tooWide, upgrades: [.spareWheel: 1])
  game.tally.times = 3
  while game.tally.falls == 0 { game.advance(by: tick, input: Input()) }
  #expect(game.tally.times == 3 && game.hasUsedSpare && !game.hasSpare && game.status == .driving)
  while game.tally.falls == 1 { game.advance(by: tick, input: Input()) }
  #expect(game.tally.times == 3)
  var used = Game(track: tooWide, upgrades: [.spareWheel: 1], hasUsedSpare: true)
  used.advance(by: 60, input: Input())
  #expect(used.status == .over)
}

@Test(arguments: Weather.allCases, [Set<Upgrade>(), [.spoiler, .chains], [.jets]])
func everyTrackCanBeFinishedInAllWeather(weather: Weather, upgrades: Set<Upgrade>) {
  for seed in 1...20 as ClosedRange<UInt64> {
    #expect(Track(seed: seed, weather: weather).weather == weather)
    let isFinished = finishing(seed, weather: weather, takingLeft: seed % 2 == 0, upgrades: upgrades, level: 3) != nil
    #expect(isFinished, "seed \(seed)")
  }
}

@Test func theWeatherChangesOnlyWhereASignSaysSo() {
  var changed = 0
  for seed in 1...200 as ClosedRange<UInt64> {
    let track = Track(seed: seed)
    for side in [Side.left, .right] {
      let way = track.nextChoice![side]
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

@Test func theWeatherChangesTheDrivingAndUpgradesAnswerIt() {
  func game(_ weather: Weather, _ upgrades: [Upgrade: Int] = [:], in biome: Biome = .canyon) -> Game {
    Game(track: Track(seed: 3, weather: weather, daytime: .evening, biome: biome), upgrades: upgrades)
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
  #expect(game(.rain, [.chains: 1]).grip > game(.rain).grip && game(.clear, [.chains: 3]).grip == game(.clear).grip)
  #expect(game(.dust).dust == 1 && game(.clear).dust == 0)
  #expect(game(.dust, [.headlights: 3]).dust == 0.35)
  #expect(game(.rain, in: .roofs).grip == game(.clear).grip && game(.rain, in: .sea).grip == game(.rain).grip)
  #expect(airTime(game(.clear, in: .desert)) > airTime(game(.clear)) * 1.08)
  #expect(game(.clear).wind == 0 && abs(game(.windy).wind) > 1)
  #expect(abs(game(.windy, [.spoiler: 3]).push) < abs(game(.windy).push) / 3)
}

/// Each biome has a rule of its own, also together with all weather it can have.
@Test(arguments: Biome.allCases + Biome.coming) func everyBiomeCanBeFinishedInAllItsWeather(biome: Biome) {
  for (index, weather) in Set(biome.weathers).sorted(by: { $0.rawValue < $1.rawValue }).enumerated() {
    for seed in 1...5 as ClosedRange<UInt64> {
      let isLeft = (Int(seed) + index).isMultiple(of: 2)
      #expect(finishing(seed, weather: weather, biome: biome, takingLeft: isLeft) != nil, "\(biome) \(weather) seed \(seed)")
    }
  }
}

@Test func biomesChangeTheDriving() {
  func game(_ biome: Biome, weather: Weather = .clear) -> Game {
    Game(track: Track(seed: 3, weather: weather, daytime: .evening, biome: biome))
  }
  #expect(game(.desert).lift > 0 && game(.canyon).lift == 0)
  #expect(game(.forest).wind == 0 && game(.canyon).wind == 0 && game(.peaks).wind == 0)
  #expect(
    abs(game(.forest, weather: .windy).wind) < abs(game(.canyon, weather: .windy).wind)
      && abs(game(.canyon, weather: .windy).wind) < abs(game(.peaks, weather: .windy).wind))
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
  #expect(game.achievements.isSuperset(of: [.fogsea, .aurora]))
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
  func grip(_ steer: Double) -> Double {
    var game = Game(track: track)
    for _ in 0..<40 { game.advance(by: tick, input: Input(steer: steer)) }
    return game.grip
  }
  game.advance(by: tick, input: Input())
  #expect(grip(-1) < grip(1) / 2)
}

@Test func oneOfTheWaysGoesDownIntoTheFog() {
  var checked = 0
  for track in tracks(with: .fogsea, .peaks, .morning) {
    let ways = [Side.left, .right].map(track.taking).filter { $0.phenomena.contains(.fogsea) }
    guard ways.count == 2 else { continue }
    checked += 1
    #expect(ways.count { !$0.fog.isEmpty } == 1)
    var low = ways.first { !$0.fog.isEmpty }!, high = ways.first { $0.fog.isEmpty }!
    let first = track.platforms.count
    #expect(low.platforms[first].top < high.platforms[first].top - 3)
    // Fog is only in clear weather, and wind only when it is windy.
    (low.weather, high.weather) = (.windy, .windy)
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

@Test func aNarrowWayPaysAndDownwardsIsFaster() throws {
  let track = try #require((1...400 as ClosedRange<UInt64>).lazy.map { Track(seed: $0) }.first { $0.nextChoice?.left.kinds == [.narrow] })
  var game = Game(track: track)
  var pilot = Pilot(taking: .left)
  while game.status == .driving, game.tally.hazards == 0 {
    game.advance(by: tick, input: pilot.input(for: game))
    #expect(abs(game.topSpeed - Feel.revved(Feel.topSpeed, at: game.tally.times) - max(0, 16 * game.track.steepness(at: game.car.z))) < 0.001)
  }
  #expect(game.tally.hazards == 4 && game.tally.falls == 0 && game.track.platforms.contains { $0.size.x == 2.5 })
}

/// Only on a way whose sign says so, and not on a track that begins with it.
@Test func aWindyWayPays() {
  #expect(Track(seed: 3, weather: .windy).hazards.allSatisfy { $0.isNarrow })
  for seed in 1...400 as ClosedRange<UInt64> {
    let track = Track(seed: seed)
    guard let choice = track.nextChoice, let side = [Side.left, .right].first(where: { choice[$0].weather == .windy && !choice[$0].kinds.contains(.narrow) }) else { continue }
    let calm = Game(track: track)
    var game = calm
    var pilot = Pilot(taking: side)
    while game.status == .driving, game.tally.hazards == 0 { game.advance(by: tick, input: pilot.input(for: game)) }
    #expect(game.tally.hazards == 3 && game.weather.contains(.windy) && abs(game.strongestWind) > 0)
    #expect(calm.weather.contains(.windy) || calm.strongestWind == 0)
    return
  }
  Issue.record("No windy way")
}

private func skipping(_ seed: UInt64, _ upgrades: [Upgrade: Int]) -> Game {
  func game(room: Double) -> Game {
    Game(track: Track(seed: seed, weather: .clear, daytime: .evening, room: room), upgrades: upgrades)
  }
  var game = game(room: game(room: 0).extraReach)
  var pilot = Pilot(taking: .left)
  while !game.isStopped { game.advance(by: tick, input: pilot.input(for: game)) }
  return game
}

/// With these and all the revs it is as fast as one that skips, without a boost from anything on the way.
private let quickest: [Upgrade: Int] = [.turbo: 3, .noLimit: 3]

/// With as many revs as it can have.
private func revved(_ track: Track, _ upgrades: [Upgrade: Int], nuts: Int = 0) -> Game {
  var game = Game(track: track, upgrades: upgrades, nuts: nuts)
  game.tally.times = game.mostTimes
  return game
}

/// A car that is too fast for the platforms skips on over five of them, and does not fall.
@Test func aVeryFastCarSkipsAsAStoneDoes() {
  let short = (0..<30).map { Box(centre: [0, -0.5, 131 + Double($0) * 18], size: [6, 1, 4]) }
  let road = [Box(centre: [0, -0.5, 55], size: [8, 1, 130])] + short + [Box(centre: [0, -0.5, 820], size: [8, 1, 300])]
  func skips(_ upgrades: [Upgrade: Int]) -> Int {
    var game = revved(Track(platforms: road, length: 900), upgrades)
    while game.car.z < 119, game.tally.falls == 0 { game.advance(by: tick, input: Input()) }
    while !game.isStopped, game.tally.falls == 0 { game.advance(by: tick, input: Input(jump: game.car.z < 121)) }
    return game.tally.skips
  }
  #expect(skips(quickest) == Feel.skips && skips([.turbo: 3]) == 0)
}

/// Drives off the first edge without a jump, until the car is on the road again.
private func drivingOff(_ seed: UInt64, _ biome: Biome, _ upgrades: [Upgrade: Int]) -> (game: Game, isFast: Bool) {
  var game = revved(Track(seed: seed, weather: .clear, daytime: .midday, biome: biome), upgrades, nuts: 1)
  while game.isOnPlatform { game.advance(by: tick, input: Input()) }
  let isFast = game.speed >= Feel.skipSpeed
  while !game.isOnPlatform, game.status == .driving { game.advance(by: tick, input: Input()) }
  return (game, isFast)
}

/// It costs nothing then, and a car that is not fast falls as everywhere else.
@Test func aFastCarBouncesOnceOnTheSea() {
  var bounces = 0
  for seed in UInt64(1)...60 {
    let (slow, _) = drivingOff(seed, .sea, [:])
    #expect(slow.tally.falls == 1 && slow.tally.bounces == 0)
    let (fast, isFast) = drivingOff(seed, .sea, quickest)
    if isFast {
      // The others got up by the edge, as they do everywhere.
      bounces += fast.tally.bounces
      #expect(fast.tally.bounces <= 1 && fast.tally.falls == 0 && fast.tally.skips == 0, "\(seed)")
    }
    let (elsewhere, _) = drivingOff(seed, .canyon, quickest)
    #expect(elsewhere.tally.bounces == 0)
  }
  #expect(bounces > 10)
}

/// The road ahead is lower, so the sea is too, and further down than a fall from the road is.
@Test(arguments: [0.0, 2, 3, 4, 6])
func aBounceIsNoFallWhereTheRoadGoesDown(drop: Double) {
  var track = Track(
    platforms: [
      Box(centre: [0, -0.5, 100], size: [8, 1, 220]), Box(centre: [0, -0.5 - drop, 245], size: [8, 1, 20]),
      Box(centre: [0, -0.5 - drop, 400], size: [8, 1, 200]),
    ], length: 10_000)
  track.biome = .sea
  var game = revved(track, quickest)
  while game.isOnPlatform { game.advance(by: tick, input: Input()) }
  #expect(game.speed >= Feel.skipSpeed)
  while !game.isOnPlatform, game.status == .driving, game.tally.falls == 0 { game.advance(by: tick, input: Input()) }
  #expect(game.tally.bounces == 1 && game.tally.falls == 0)
}

/// The thumb is held to one side all the way, and has no say while the car is thrown to the next platform.
@Test func aBounceIsTheSameWithAThumb() {
  var bounces = 0
  for seed in UInt64(1)...60 {
    let track = Track(seed: seed, weather: .clear, daytime: .midday, biome: .sea)
    var game = revved(track, quickest)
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
  for one in Achievement.allCases { #expect(Achievement(rawValue: one.rawValue) == one) }
}

@Test func anOrdinaryCarDoesNotSkip() {
  for seed in UInt64(1)...60 {
    for upgrades in [[:], [.jets: 2], [.turbo: 2, .jets: 2], [.turbo: 2, .jets: 2, .nitro: 2, .tuneUp: 2]] as [[Upgrade: Int]] {
      #expect(skipping(seed, upgrades).tally.skips == 0, "\(seed) \(upgrades)")
    }
  }
}

