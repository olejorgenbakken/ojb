import Testing

@testable import Driving

private let hardTracks = (1...400 as ClosedRange<UInt64>).map { Track(seed: $0) }.filter { $0.nextChoice?.isHard == true }

private func entry(_ track: Track) -> String {
  let choice = track.nextChoice!
  let (middle, left) = (track.platforms[choice.middlePlatform!], track.platforms[choice.leftPlatform])
  return middle.top > left.top ? "high" : middle.start > left.start ? "far" : "narrow"
}

/// Jumps from each place near the edge, and once more in the air at each time, and says whether it ever got up.
private func canGetUp(_ track: Track, _ levels: [Change: Int], parts: Int = 4, glides: Bool = false, model: Model = .rally) -> Bool {
  let choice = track.nextChoice!
  for before in stride(from: 0.2, to: 9, by: 0.6) {
    for again in levels[.airjump] == nil && model != .buggy ? [0] : Array(stride(from: 10, to: 60, by: 6)) {
      var game = Game(track: track, changes: Set(levels.keys), levels: levels, parts: parts, model: model)
      game.place(on: choice.approach)
      let edge = track.platforms[choice.approach].end
      var ticks = 0
      while game.tally.falls == 0, game.track.ways.isEmpty, game.car.z < choice.end + 20 {
        let hasJumped = game.car.z > edge - before
        if hasJumped { ticks += 1 }
        let isJumping = hasJumped && (ticks < 5 || (again > 0 && ticks >= again) || (glides && game.climb < 0))
        let steer = max(-1, min(1, -game.car.x * 3 - game.slide * 0.3 - (game.isOnPlatform ? 0 : game.wind / 10)))
        game.advance(by: 1.0 / 60, input: Input(steer: steer, jump: isJumping))
      }
      if game.track.ways == [.middle] { return true }
    }
  }
  return false
}

@Test func someTracksHaveOneHardWay() {
  let share = (1...400 as ClosedRange<UInt64>).count { seed in
    var track = Track(seed: seed)
    var hard = track.nextChoice?.isHard == true ? 1 : 0
    while track.nextChoice != nil {
      track = track.taking(.left)
      if track.nextChoice?.isHard == true { hard += 1 }
    }
    #expect(hard <= 1)
    return hard == 1
  }
  #expect((120...200).contains(share), "\(share)")
  #expect(Set(hardTracks.map(entry)) == ["high", "far", "narrow"])
}

@Test func aNewCarOnlyGetsUpOnTheNarrowOnes() {
  for kind in ["high", "far", "narrow"] {
    for track in hardTracks.filter({ entry($0) == kind }).prefix(4) {
      #expect(canGetUp(track, [:]) == (kind == "narrow"), "\(kind)")
      #expect(canGetUp(track, [.airjump: 1]), "\(kind)")
    }
  }
}

@Test func thereIsMoreThanOneWayToGetUp() {
  let high = hardTracks.first { entry($0) == "high" }!
  let far = hardTracks.first { entry($0) == "far" }!
  #expect(canGetUp(high, [.springs: 2]) && canGetUp(high, [.tripod: 1]))
  #expect(canGetUp(high, [:], parts: 2))
  #expect(canGetUp(far, [.wings: 2], glides: true) && canGetUp(far, [.springs: 3, .turbo: 3]))
  #expect(!canGetUp(far, [.turbo: 1]) && !canGetUp(high, [.turbo: 3]))
}

@Test(arguments: [0, 0.5, 1]) func theRestOfItCanBeDrivenByAnyCar(difficulty: Double) {
  for track in hardTracks {
    let there = Track(seed: track.seed, difficulty: difficulty)
    let choice = there.nextChoice!
    var game = Game(track: there)
    var pilot = Pilot(taking: .middle)
    game.place(on: choice.middlePlatform!)
    while game.status == .driving, game.tally.falls == 0 { game.advance(by: 1.0 / 60, input: pilot.input(for: game)) }
    #expect(game.status == .finished && game.tally.isHardDone && game.achievements.contains(.uphill), "seed \(track.seed), z \(game.car.z)")
  }
}

@Test func missingItLeadsBackToTheChoice() {
  let track = hardTracks.first { entry($0) == "high" }!
  var game = Game(track: track)
  game.place(on: track.nextChoice!.approach)
  while game.tally.falls == 0 { game.advance(by: 1.0 / 60, input: Input(steer: max(-1, min(1, -game.car.x)))) }
  game.advance(by: 1, input: Input())
  #expect(game.track.ways.isEmpty && game.parts == 3 && game.track.platforms[track.nextChoice!.approach].end > game.car.z)
}

@Test func itGivesNutsAndABetterOffer() {
  func workshop(hard: Bool) -> Run {
    let seed = (1...400 as ClosedRange<UInt64>).first { Track(seed: Run(seed: $0).plan.seed, weather: .clear).nextChoice?.isHard == true }!
    var run = Run(seed: seed)
    run.choose(.go)
    var game = run.game()
    var pilot = Pilot(taking: hard ? .middle : .left)
    if hard { game.place(on: game.track.nextChoice!.middlePlatform!) }
    while game.status == .driving { game.advance(by: 1.0 / 60, input: pilot.input(for: game)) }
    run.end(game)
    return run
  }
  let (hard, easy) = (workshop(hard: true), workshop(hard: false))
  #expect(hard.pay.contains { $0.reason == .hard && $0.nuts == Run.hardPay } && !easy.pay.contains { $0.reason == .hard })
  #expect(hard.offers.count == easy.offers.count && hard.offers.contains { $0.rarity != .common })
}

/// With two of them, the car reaches just over what is asked, and it does not have to jump after the edge.
@Test func aCarThatOnlyJustReachesJumpsBeforeTheEdge() {
  let far = hardTracks.filter { entry($0) == "far" }.prefix(12)
  let cars: [[Change: Int]] = (0...3).flatMap { springs in
    (0...3).flatMap { turbo in (0...3).map { tripod in [.springs: springs, .turbo: turbo, .tripod: tripod].filter { $0.value > 0 } } }
  }
  let reaches = cars.map { ($0, Game(track: far[far.startIndex], changes: Set($0.keys), levels: $0).reach.across) }
  let nearest = reaches.filter { $0.1 >= Feel.reachAcross }.sorted { $0.1 < $1.1 }.prefix(4)
  #expect(nearest.allSatisfy { $0.1 < Feel.reachAcross + 0.5 })
  for (levels, reach) in nearest {
    for track in far { #expect(canGetUp(track, levels), "\(levels) reaches \(reach), seed \(track.seed)") }
  }
}

/// A car that is only fast in bad weather could be there in clear weather.
@Test func weatherDoesNotMakeACarReachFurther() {
  func reach(_ weather: Weather) -> Double {
    Game(track: Track(seed: 3, weather: weather), changes: [.splash, .sail], levels: [.splash: 3, .sail: 3]).reach.across
  }
  #expect(reach([.rain, .windy]) == reach(.clear))
}

@Test(arguments: [Model.buggy, .paper]) func anotherCarReachesTheHardWaysItGets(model: Model) {
  for kind in ["high", "far"] {
    for track in hardTracks.filter({ entry($0) == kind }).prefix(4) {
      let its = Track(seed: track.seed, reach: Game(track: track, model: model).reach)
      #expect(canGetUp(its, [:], glides: model == .paper, model: model), "\(kind), \(model)")
    }
  }
}

/// Or else a new player falls from something that only looks possible.
@Test func theCarCanReachTheHardWaysItGets() {
  for levels: [Change: Int] in [
    [:], [.airjump: 1], [.springs: 1], [.springs: 2], [.springs: 3], [.tripod: 1], [.wings: 1], [.wings: 2],
    [.wings: 3], [.turbo: 3], [.springs: 3, .turbo: 3],
  ] {
    let reach = Game(track: hardTracks[0], changes: Set(levels.keys), levels: levels).reach
    var kinds: Set<String> = []
    for kind in ["high", "far"] {
      for track in hardTracks.filter({ entry($0) == kind }).prefix(2) {
        let its = Track(seed: track.seed, reach: reach)
        // The rest of the track is the same.
        #expect(its.platforms.count == track.platforms.count && its.choices.count == track.choices.count)
        kinds.insert(entry(its))
        #expect(canGetUp(its, levels, glides: levels[.wings] != nil), "\(kind), \(levels)")
      }
    }
    if levels == [:] { #expect(kinds == ["narrow"]) }
    if levels[.airjump] != nil { #expect(kinds == ["high", "far"]) }
  }
}
