import Foundation
import Testing

@testable import Driving

private let tick = 1.0 / 120
private let day = Date(timeIntervalSince1970: 1_800_000_000)

/// Drives the track to its end.
private func driven(_ track: Track, _ changes: Set<Change> = [], parts: Int = 4, burden: Burden? = nil, model: Model = .rally, left: Bool = true) -> Game {
  var game = Game(track: track, changes: changes, parts: parts, burden: burden, model: model)
  var pilot = Pilot(takingLeft: left)
  while game.status == .driving { game.advance(by: tick, input: pilot.input(for: game)) }
  return game
}

private func level(_ platforms: Int, gap: Double = 10, long: Double = 60) -> Track {
  let all = (0..<platforms).map { Box(centre: [0, -0.5, Double($0) * (long + gap) + long / 2], size: [8, 1, long]) }
  return Track(platforms: all, length: Double(platforms) * (long + gap) - gap - 20)
}

private func temporary() -> UserDefaults { UserDefaults(suiteName: "wall-\(UUID().uuidString)")! }

// MARK: The words

@Test func thereAre79AndTheirWordsAreAsApproved() {
  let all = Achievement.allCases
  #expect(all.count == 79 && Set(all.map(\.title)).count == 79 && Set(all.map(\.fact.text)).count == 79)
  let counts = Change.Rarity.allCases.map { rarity in all.count { $0.fact.rarity == rarity } }
  #expect(counts == [23, 18, 24, 14])
  for one in all {
    #expect(!one.fact.text.hasSuffix(".") && one.fact.text.count < 100, "\(one)")
  }
}

@Test func theWeatherHasThePlaceItCanOnlyBeIn() {
  let places: [Achievement: Biome] = [
    .rainbow: .forest, .fogsea: .peaks, .blizzard: .peaks, .aurora: .peaks, .mirage: .desert, .dustdevil: .canyon, .seaglow: .sea, .streetfog: .roofs,
  ]
  for one in Achievement.allCases { #expect(one.onlyPlace == places[one], "\(one)") }
}

// MARK: What was there before

/// The file is written by the version that is in TestFlight as 202612302254.
@Test func whatSomebodyHasFromBeforeIsKept() throws {
  let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appending(path: "Saved/202612302254.plist")
  let saved = try #require(try PropertyListSerialization.propertyList(from: Data(contentsOf: file), format: nil) as? [String: Any])
  let store = temporary()
  for (key, value) in saved { store.set(value, forKey: key) }

  var wall = Wall(from: store)
  #expect(wall.count == 5 && wall.fresh.isEmpty)
  #expect(wall[.skipstone] == Wall.Find() && wall[.thunder] == Wall.Find() && wall[.ice] == Wall.Find())
  #expect(wall[.aurora] == Wall.Find(place: .peaks) && wall[.mirage] == Wall.Find(place: .desert))

  // The run goes on, and gives nothing for what nobody counted.
  var run = try JSONDecoder().decode(Run.self, from: #require(store.data(forKey: "run")))
  #expect(run.stage == .workshop && run.number == 3 && run.owned == [.rumble, .magnet] && run.nuts == 29)
  #expect(!run.story.isWhole && run.story.hasTaken)
  while run.number < 8 || run.stage != .won {
    if run.stage == .workshop { run.choose(.tracks) }
    if run.stage == .tracks { run.choose(.track(0)) }
    run.choose(.go)
    var game = run.game()
    var pilot = Pilot(takingLeft: true)
    while game.status == .driving { game.advance(by: tick, input: pilot.input(for: game)) }
    _ = wall.follow(run, game, on: day)
    try #require(game.status == .finished)
    run.end(game)
  }
  #expect(wall[.downhill]?.track == 8 && wall[.mint] == nil && wall[.barefoot] == nil && wall[.homemade] == nil)

  // It is all there the next time, with what was there before.
  wall.save(to: store)
  #expect(Wall(from: store) == wall && wall[.skipstone] != nil)
}

/// It gets its place, day and track, and is not new again.
@Test func anOldOneGetsTheRestTheNextTime() {
  let store = temporary()
  store.set(["duststorm"], forKey: "phenomena")
  var wall = Wall(from: store)
  var run = Run(seed: 4)
  run.choose(.go)
  var game = Game(track: Track(seed: 3, weather: [.dust, .windy], daytime: .evening, biome: .desert))
  var pilot = Pilot(takingLeft: true)
  while game.phenomena.isEmpty { game.advance(by: tick, input: pilot.input(for: game)) }
  #expect(!wall.follow(run, game, on: day).contains(.duststorm))
  let first = wall[.duststorm]
  #expect(first == Wall.Find(place: .desert, day: day, track: 1, code: run.code, isWet: false))
  _ = wall.follow(run, game, on: day + 60)
  #expect(wall[.duststorm] == first && !wall.fresh.contains(.duststorm))
}

/// The wall is saved before the run is. When the app stops between them the track is driven again, and what was found is there once.
@Test func anAppThatStopsBetweenTheTwoLosesNothing() throws {
  let store = temporary()
  var wall = Wall(from: store)
  var run = Run(seed: 12)
  run.choose(.go)
  var before = run
  let game = driven(run.game().track)
  let found = wall.follow(run, game, on: day)
  wall.save(to: store)
  // Here it stops.
  var again = Wall(from: store)
  #expect(again == wall && again.fresh.count == found.count)
  #expect(again.follow(before, game, on: day + 99).isEmpty && again == wall)
  before.end(game)
  // What cannot be read is as nothing, and what is from before is still found.
  store.set(Data("{\"finds\":".utf8), forKey: "wall")
  store.set(["thunder"], forKey: "phenomena")
  #expect(Wall(from: store).count == 1)
}

/// One that only a newer version knows is still there after an older has saved.
@Test func aNameFromANewerVersionIsKept() throws {
  let store = temporary()
  store.set(Data(#"{"finds":{"later":{"track":8},"unheard":{"track":2}},"new":["unheard"],"lostIn":[],"driven":[]}"#.utf8), forKey: "wall")
  let wall = Wall(from: store)
  #expect(wall.count == 1 && wall.fresh.isEmpty)
  wall.save(to: store)
  #expect(String(decoding: store.data(forKey: "wall")!, as: UTF8.self).contains("unheard"))
}

@Test func whatOnlyANewerVersionKnowsTakesNothingElse() throws {
  let files = [
    #"{"finds":{"later":{"track":8},"goat":{"place":"moon","track":3}},"new":["goat"],"lostIn":["moon","sea"],"driven":["tank","bus"]}"#,
    #"{"finds":{"later":{"track":8},"goat":{"track":3}},"new":["goat"]}"#,
  ]
  for (index, file) in files.enumerated() {
    let store = temporary()
    store.set(Data(file.utf8), forKey: "wall")
    let wall = Wall(from: store)
    #expect(wall.count == 2 && wall[.later]?.track == 8 && wall[.goat] == Wall.Find(track: 3) && wall.fresh == [.goat])
    wall.save(to: store)
    #expect(Wall(from: store) == wall && String(decoding: store.data(forKey: "wall")!, as: UTF8.self).contains("bus") == (index == 0))
  }
}

// MARK: On the track

/// With Reduce Motion it stands on the road at once.
@Test func aCarThatDoesNotLeapDownHasNotJumped() {
  var game = Game(track: Track(seed: 3, biome: .canyon))
  game.advance(by: tick, input: Input())
  #expect(game.isOnPlatform && game.tally.jump < 1 && !game.achievements.contains(.eagle))
}

@Test func theFirstGapAndEasyRoads() {
  var run = Run(seed: 5)
  run.choose(.go)
  var wall = Wall()
  var game = Game(track: level(4))
  while game.tally.falls == 0 { game.advance(by: tick, input: Input()) }
  #expect(wall.follow(run, game, on: day) == [.gravity])
  // Not on a later track, and not when it got over.
  run.end(driven(level(3)))
  run.choose(.tracks)
  run.choose(.track(0))
  run.choose(.go)
  #expect(!run.achievements(in: game).contains(.gravity))
  var over = Game(track: level(4))
  while over.tally.falls == 0 { over.advance(by: tick, input: Input(jump: over.car.z > 58 && over.car.z < 70)) }
  #expect(!over.deeds.hasFallenFirst)

  var easy = Game(track: Track(seed: 3, weather: .clear, trait: .easy))
  while easy.tally.falls == 0 { easy.advance(by: tick, input: Input(steer: 1)) }
  #expect(easy.achievements.contains(.excuse))
  var hard = Game(track: Track(seed: 3, weather: [.windy], trait: .easy))
  while hard.tally.falls == 0 { hard.advance(by: tick, input: Input(steer: 1)) }
  #expect(!hard.achievements.contains(.excuse))
}

@Test func threeFallsAtOneGapAndThenOver() {
  var game = Game(track: level(4))
  while game.tally.falls < 3 { game.advance(by: tick, input: Input()) }
  #expect(!game.achievements.contains(.stubborn) && game.parts == 1)
  while game.lastPlatform == 0 { game.advance(by: tick, input: Input(jump: game.car.z > 58)) }
  #expect(game.achievements.contains(.stubborn))
  // On to the finish, with three parts gone.
  while game.status == .driving { game.advance(by: tick, input: Input(jump: [128.0, 198].contains { game.car.z > $0 && game.car.z < $0 + 5 })) }
  #expect(game.achievements.isSuperset(of: [.confetti, .wreck]))
}

@Test func theLastPartAtTheLastGap() {
  var game = Game(track: level(2), parts: 1)
  while game.status == .driving { game.advance(by: tick, input: Input()) }
  #expect(game.status == .over && game.achievements.contains(.almost))
  var early = Game(track: level(3), parts: 1)
  while early.status == .driving { early.advance(by: tick, input: Input()) }
  #expect(!early.achievements.contains(.almost))
}

@Test func aPauseInTheAir() {
  var run = Run(seed: 5)
  run.choose(.go)
  var (wall, game) = (Wall(), Game(track: level(4)))
  #expect(wall.follow(run, game, isPaused: true).isEmpty)
  while game.isOnPlatform { game.advance(by: tick, input: Input(jump: game.car.z > 58)) }
  #expect(wall.follow(run, game).isEmpty)
  #expect(wall.follow(run, game, isPaused: true) == [.hover])
}

/// Many tracks, driven by one who is good and one who is not, with all kinds of cars. Each one that asks for a place is found there, and
/// what can only come with luck does come.
@Test func whatIsFoundFitsWhatIsAskedFor() async {
  let all = await withTaskGroup(of: [(Achievement, Game)].self) { group in
    for seed in UInt64(1)...360 {
      group.addTask {
        let biome = Biome.allCases[Int(seed) % 6]
        let model = Model.allCases[Int(seed / 6) % 7]
        let (changes, burden): (Set<Change>, Burden?) =
          switch seed % 5 {
          case 0: ([.camper], .trailer)
          case 1: ([.tripod], nil)
          case 2: ([.wings], nil)
          case 3: ([.monsoon], nil)
          default: ([], nil)
          }
        let trait: Driving.Trait? = [nil, .easy, .bends, .long, nil][Int(seed / 7) % 5]
        let track = Track(
          seed: seed, weather: changes.contains(.monsoon) ? [.rain, .windy] : nil, daytime: Daytime.allCases[Int(seed / 5) % 4], trait: trait, biome: biome,
          tunnel: seed.isMultiple(of: 4) ? Biome.allCases[Int(seed + 1) % 6] : nil, notices: seed % 3 == 0 ? [.viewpoint] : [], hasOldCar: seed % 2 == 0)
        var game = Game(track: track, changes: changes, parts: seed % 11 == 0 ? 1 : model.parts, burden: burden, model: model)
        // The one that drives off the side goes back for what it lost.
        var pilot = Pilot(taking: seed % 2 == 0 ? .left : .right, skill: seed % 3 == 1 ? .good : nil, seed: seed)
        var had: Set<Achievement> = []
        var found: [(Achievement, Game)] = []
        while game.status == .driving {
          // It drives off the side now and then.
          let isOff = seed % 3 == 1 && Int(game.car.z) % 400 > 385
          game.advance(by: tick, input: isOff ? Input(steer: 1) : pilot.input(for: game))
          let now = game.achievements
          if now != had { found += now.subtracting(had).map { ($0, game) } }
          had = now
        }
        return found
      }
    }
    return await group.reduce(into: []) { $0 += $1 }
  }
  let places: [Achievement: Set<Biome>] = [
    .rainbow: [.forest], .squirrel: [.forest], .moody: [.forest], .camel: [.desert], .mirage: [.desert], .oasis: [.desert], .eagle: [.canyon],
    .dustdevil: [.canyon], .goat: [.peaks], .fogsea: [.peaks], .blizzard: [.peaks], .aurora: [.peaks], .duck: [.sea], .seaglow: [.sea], .cat: [.roofs],
    .streetfog: [.roofs], .ice: [.canyon, .forest], .duststorm: [.canyon, .desert], .mudrain: [.canyon, .desert],
    .thunder: [.canyon, .desert, .forest, .sea, .roofs],
  ]
  for (one, game) in all { #expect(places[one]?.contains(game.place) ?? true, "\(one) in \(game.place)") }
  let seen = Set(all.map(\.0))
  let expected: Set<Achievement> = [
    .bicycle, .soggy, .bubbles, .charter, .caravan, .carsick, .oasis, .camel, .goat, .cat, .wreck, .confetti, .excuse, .chinup, .mole,
    .april, .squirrel, .scenic, .reunion, .tiptoe, .tightrope,
  ]
  #expect(expected.subtracting(seen).isEmpty, "missing \(expected.subtracting(seen))")
}

@Test func theOldCarGivesOrIsOnlyVisited() {
  for (parts, place, one) in [(2, 0.0, Achievement.donor), (4, 0, .polite), (1, 3.5, nil), (2, 3.5, nil)] as [(Int, Double, Achievement?)] {
    var track = level(1, long: 200)
    track.pickups = [Pickup(kind: .oldCar, place: [place, 0, 100])]
    var game = Game(track: track, parts: parts)
    while game.status == .driving { game.advance(by: tick, input: Input()) }
    #expect(game.achievements.intersection([.donor, .polite]) == Set([one].compactMap(\.self)), "\(parts) at \(place)")
  }
  // Past a real one with the last part, and with two.
  var past = 0
  for seed in 1...60 as ClosedRange<UInt64> {
    for parts in [1, 2] {
      var game = Game(track: Track(seed: seed, difficulty: 0.3, hasOldCar: true), parts: parts)
      var pilot = Pilot(takingLeft: true)
      while game.status == .driving, game.tally.falls == 0 { game.advance(by: 1.0 / 60, input: pilot.input(for: game)) }
      let isPast = game.status == .finished && game.track.hasFind && !game.achievements.contains(.donor) && parts == 1
      #expect(game.achievements.contains(.proud) == isPast)
      if isPast { past += 1 }
    }
  }
  #expect(past > 5)
}

@Test func bothOfTheTwoIslands() {
  var (both, tried) = (0, 0)
  for seed in 1...60 as ClosedRange<UInt64> {
    let track = Track(seed: seed, weather: .clear, biome: .sea)
    guard let first = track.aside.min() else { continue }
    tried += 1
    var game = Game(track: track)
    game.place(on: first - 1)
    // Off the first of them the second is ahead, and the long one is never touched.
    while game.status == .driving, game.tally.falls == 0, game.car.z < track.platforms[first + 1].end {
      let next = game.lastPlatform == first - 1 ? first : first + 1
      #expect(game.lastPlatform == first + 1 || !game.achievements.contains(.castaway))
      let away = track.platforms[next].centre.x - game.car.x - game.slide / 10
      game.advance(by: tick, input: Input(steer: max(-1, min(1, away)), jump: game.isOnPlatform && game.platform.end - game.car.z < 1.5))
    }
    if game.achievements.contains(.castaway) { both += 1 }
  }
  #expect(both > tried / 2 && both > 5, "\(both) of \(tried)")
}

@Test func aFallWithMuchToLose() {
  for (nuts, isMuch) in [(60, true), (0, false)] {
    var game = Game(track: level(4), changes: [.hoarder, .camper], levels: [.hoarder: 3, .camper: 3], nuts: nuts, places: 6, model: .soapbox)
    #expect((game.tally.times >= 3) == isMuch)
    while game.tally.falls == 0 { game.advance(by: tick, input: Input()) }
    #expect(game.achievements.contains(.regret) == isMuch)
  }
}

@Test func aPartIsFoundAndLostAgain() {
  for (road, isLostAtOnce) in [(level(6), true), (level(6), false)] {
    var track = road
    track.pickups = [Pickup(kind: .oldCar, place: [0, 0, 100])]
    var game = Game(track: track, parts: 2)
    // Over the first gap, and then over none or two more.
    let last = isLostAtOnce ? 1 : 3
    while game.tally.falls == 0 { game.advance(by: tick, input: Input(jump: game.platform.end - game.car.z < 1.5 && game.lastPlatform < last)) }
    #expect(game.achievements.contains(.typical) == isLostAtOnce && game.achievements.contains(.donor))
  }
}

// MARK: The run

/// The same run to its end, with what is bought in each workshop.
private func whole(_ code: String, wall: inout Wall, buying: (inout Run) -> Void = { _ in }) -> Run {
  var run = Run(code: code)!
  while true {
    run.choose(.go)
    var game = run.game(at: Daytime.allCases[run.number % 4])
    var pilot = Pilot(takingLeft: true)
    while game.status == .driving { game.advance(by: tick, input: pilot.input(for: game)) }
    _ = wall.follow(run, game, on: day)
    run.end(game)
    guard run.stage == .workshop else { return run }
    buying(&run)
    _ = wall.follow(run, choosing: .tracks, on: day)
    run.choose(.tracks)
    run.choose(.track(0))
  }
}

@Test func aWholeRunWithoutAnything() throws {
  var wall = Wall()
  let run = whole("K11PPE", wall: &wall)
  try #require(run.stage == .won)
  #expect(wall[.downhill]?.track == 8 && wall[.barefoot]?.track == 8 && wall[.homemade] == nil)
  #expect(wall[.namesake]?.track == 1 && wall[.penpal]?.track == 1 && wall[.jetlag] != nil)
  #expect((wall[.mint] != nil) == (run.story.falls == 0))
  #expect((wall[.homesick] != nil) == (run.plan.biome == .canyon))
  #expect((wall[.tourist] != nil) == (run.story.places.count == 6))
  // It begins with nothing new, and what was found is still there.
  let count = wall.count
  #expect(wall.fresh.count == count)
  wall.begin()
  #expect(wall.fresh.isEmpty && wall.count == count)
}

@Test func onlyCommonOnesInAWholeRun() throws {
  var wall = Wall()
  let run = whole("K7M2QX", wall: &wall) { run in
    if let one = run.offers.first(where: { run.rarity(of: $0) == .common && run.canChoose(.buy($0)) }) { run.choose(.buy(one)) }
  }
  try #require(run.stage == .won && !run.changes.isEmpty)
  #expect(wall[.homemade]?.track == 8 && wall[.barefoot] == nil && wall[.namesake] == nil && wall[.penpal] != nil)
}

@Test func whatIsChosenInTheWorkshop() throws {
  // A run in the workshop with what the test needs, written as a saved one.
  func run(_ nuts: Int, _ levels: [Change: Int] = [:], tool: Item? = nil, items: [Item] = [], shelf: [Change?] = []) throws -> Run {
    var one = Run(seed: 12)
    one.choose(.go)
    one.end(driven(one.game().track))
    var json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(one)) as! [String: Any]
    json["nuts"] = nuts
    json["changes"] = levels.keys.map(\.rawValue)
    json["levels"] = levels.flatMap { [$0.key.rawValue, $0.value] as [Any] }
    json["shelf"] = shelf.map { $0?.rawValue as Any? ?? NSNull() }
    json["items"] = items.map(\.rawValue)
    json["tool"] = tool?.rawValue
    return try JSONDecoder().decode(Run.self, from: JSONSerialization.data(withJSONObject: json))
  }
  #expect(try run(0, [.hoarder: 1]).achievements(choosing: .tracks) == [.optimist])
  #expect(try run(0).achievements(choosing: .tracks).isEmpty && run(3, [.hoarder: 1]).achievements(choosing: .tracks).isEmpty)

  var rich = try run(80, [.turbo: 1], shelf: [.turbo])
  #expect(rich.achievements(choosing: .tracks) == [.dragon])
  #expect(try run(59).achievements(choosing: .tracks).isEmpty)
  #expect(rich.achievements(choosing: .buy(.turbo)).isEmpty)
  rich.choose(.remove(.turbo))
  #expect(rich.achievements(choosing: .tracks) == [.dragon])
  #expect(rich.achievements(choosing: .buy(.turbo)) == [.boomerang])
  rich.choose(.buy(.turbo))
  #expect(rich.nuts >= 60 && rich.achievements(choosing: .tracks).isEmpty)

  // One that costs nothing is taken too.
  var free = try run(80, shelf: [.tripod])
  #expect(free.price(.buy(.tripod)) == 0)
  free.choose(.buy(.tripod))
  #expect(free.nuts == 80 && free.changes == [.tripod] && free.achievements(choosing: .tracks).isEmpty)

  let tools = try run(90, [.echo: 1, .turbo: 1, .towing: 1, .piston: 4], tool: .copy)
  #expect(tools.achievements(choosing: .copy(.echo)) == [.parrot] && tools.achievements(choosing: .copy(.turbo)).isEmpty)
  let weld = try run(90, [.echo: 1, .turbo: 1, .towing: 1, .piston: 4], tool: .weld)
  #expect(weld.achievements(choosing: .weld(.turbo, losing: .towing)) == [.bargain])
  #expect(weld.achievements(choosing: .weld(.turbo, losing: .piston)) == [.bargain])
  #expect(weld.achievements(choosing: .weld(.turbo, losing: .echo)).isEmpty && weld.achievements(choosing: .weld(.echo, losing: .towing)).isEmpty)

  var seen = try run(5, items: [.detour, .detour])
  seen.choose(.tracks)
  #expect(seen.achievements(choosing: .use(.detour, at: 0)) == [.elsewhere])
  // The place it is now was not on the horizon.
  seen.choose(.use(.detour, at: 0))
  #expect(seen.achievements(choosing: .use(.detour, at: 0)).isEmpty)
}

@Test func theCountOverAllRuns() throws {
  var (wall, run) = (Wall(), Run(seed: 3))
  run.choose(.go)
  for model in Model.allCases {
    #expect(wall[.fleet] == nil)
    _ = wall.follow(run, driven(level(2, gap: 0.1), model: model), on: day)
  }
  #expect(wall[.fleet] != nil)
  for biome in Biome.allCases {
    #expect(wall[.souvenir] == nil)
    var game = Game(track: Track(seed: 3, weather: .windy, biome: biome))
    while game.tally.falls == 0 { game.advance(by: tick, input: Input(steer: 1)) }
    _ = wall.follow(run, game, on: day)
  }
  #expect(wall[.souvenir]?.place == Biome.allCases.last)

  // Who has all the weather from before gets the last one as soon as something is driven.
  let store = temporary()
  store.set(Phenomenon.allCases.map(\.rawValue), forKey: "phenomena")
  var old = Wall(from: store)
  #expect(old.follow(run, Game(track: level(3)), on: day) == [.almanac])
}
