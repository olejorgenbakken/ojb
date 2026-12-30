import Foundation
import Testing

@testable import Driving

private let environment = ProcessInfo.processInfo.environment

/// Whole tracks as numbers, one line for each platform on the way that was taken. `SPREAD` is the file.
@Test(.enabled(if: environment["SPREAD"] != nil))
func spread() throws {
  Phrase.isOn = environment["PHRASES"] != nil
  Phrase.only = environment["PHRASES"].flatMap(Phrase.init)
  var lines: [String] = []
  let tickets: [Driving.Trait?] = [nil, nil, nil] + Driving.Trait.allCases.flatMap { [Driving.Trait?](repeating: $0, count: $0.tickets) }
  for seed in 1...800 as ClosedRange<UInt64> {
    var random = SeededRandom(state: seed ^ 0x51DE)
    let number = Int(seed % 8) + 1
    let (trait, biome) = (number == 1 ? nil : tickets.randomElement(using: &random)!, number == 1 ? .canyon : Biome.allCases.randomElement(using: &random)!)
    var track = Track(seed: seed &* 0x9E37_79B9, trait: trait, biome: biome, difficulty: Double(number - 1) / 7)
    while track.nextChoice != nil { track = track.taking(Bool.random(using: &random) ? .left : .right) }
    let skipped = Set(zip(track.choices, track.ways).flatMap { choice, way in choice.sides.map(choice.platform).filter { $0 != choice.platform(way) } })
    let approaches = Set(track.choices.map(\.approach))
    for (index, one) in track.platforms.enumerated() where !skipped.contains(index) {
      let bend = track.bends.contains { $0.start < one.end && $0.end > one.start }
      let numbers = [one.start, one.end, one.centre.x, one.size.x, one.top].map { "\($0)" }
      let name = track.phrases[index]?.rawValue ?? (approaches.contains(index) ? "approach" : "rest")
      let head: [String] = ["\(seed)", "\(number)", trait?.rawValue ?? "-", biome.rawValue, "\(index)"]
      let tail: [String] = [name, track.aside.contains(index) ? "1" : "0", bend ? "1" : "0", "\(track.length)"]
      lines.append((head + numbers + tail).joined(separator: "\t"))
    }
  }
  try lines.joined(separator: "\n").write(toFile: environment["SPREAD"]!, atomically: true, encoding: .utf8)
}

/// How many metres longer each platform is for some cars.
@Test(.enabled(if: environment["ROOM"] != nil))
func room() {
  for text in ["", "piston:1", "piston:3", "piston:3,streak:3", "turbo:1", "turbo:3", "springs:1", "springs:3", "rocket:2", "tripod:1", "wings:3", "spoiler:3", "brink:2"] {
    var run = with(changes(in: text), Run(seed: 5))
    run.choose(.go)
    let game = run.game()
    print(text.isEmpty ? "none" : text, game.extraReach, game.topSpeed)
  }
}

@Test(.enabled(if: environment["TRACE"] != nil))
func trace() {
  Phrase.only = Phrase(rawValue: environment["ONLY"] ?? "islands")
  var run = with(changes(in: environment["CAR"] ?? ""), Run(seed: 5))
  run.choose(.go)
  let model = run.game()
  let seed = UInt64(environment["SEED"] ?? "7")!
  var game = Game(track: Track(seed: seed, weather: seed.isMultiple(of: 2) ? .windy : .clear, biome: Biome.allCases[Int(seed % 6)], room: model.extraReach, reach: model.reach, difficulty: Double(seed % 8) / 7), changes: model.changes, levels: model.levels)
  var player = Player(.perfect, human: 0, seed: seed)
  (player.daring, player.greed) = (0, 1)
  for (i, p) in game.track.platforms.enumerated() { print(i, p.start, p.end, p.centre.x, p.size.x, p.top, game.track.phrases[i] as Any, game.track.aside.contains(i)) }
  for frame in 0..<9000 where game.status == .driving && game.tally.falls < 1 {
    let input = player.input(for: game)
    game.advance(by: 1.0 / 60, input: input)
    if !input.jump || input.jump { print(game.isOnPlatform, game.speed, game.car, game.aim, player.path[player.index], player.index, input.moved!, game.wind, input.jump) }
  }
}

/// Falls without a mistake, for each phrase and car.
@Test(.enabled(if: environment["GUARD"] != nil))
func guardTest() async {
  Phrase.isOn = true
  for one in Phrase.written {
    Phrase.only = one
    for car in ["", "wings:3", "turbo:3", "piston:3", "piston:3,streak:3", "springs:3", "spoiler:3", "rocket:3,airjump:1", "tripod:3"] {
      let found = await inParallel(48) { seed -> String in
        var run = with(changes(in: car), Run(seed: 5))
        run.choose(.go)
        let model = run.game()
        let biome = Biome.allCases[Int(seed % 6)]
        let track = Track(
          seed: seed, weather: seed.isMultiple(of: 2) ? .windy : .clear, biome: biome, room: model.extraReach, reach: model.reach,
          difficulty: Double(seed % 8) / 7)
        var game = Game(track: track, changes: model.changes, levels: model.levels)
        var player = Player(.perfect, human: 0, seed: seed)
        (player.daring, player.greed) = (0, 1)
        var pilot = Pilot(takingLeft: seed.isMultiple(of: 2))
        var isPilot: Bool { environment["GUARD"] == "pilot" }
        while game.status == .driving {
          let before = game
          game.advance(by: 1.0 / 60, input: isPilot ? pilot.input(for: game) : player.input(for: game))
          if game.tally.falls > 0 {
            return "\(seed) z\(Int(before.car.z)) x\(before.car.x) \(player.path.prefix(player.index + 2).suffix(2).map { (game.track.phrases[$0]?.rawValue ?? "-", game.track.platforms[$0]) }) v\(before.speed) wind\(before.wind)"
          }
        }
        return ""
      }
      let bad = found.filter { !$0.isEmpty }
      print("GUARD", one, car.isEmpty ? "none" : car, bad.count, bad.first ?? "")
    }
  }
}
