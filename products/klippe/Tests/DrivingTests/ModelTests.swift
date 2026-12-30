import Foundation
import Testing

@testable import Driving

private let road = Track(platforms: [Box(centre: [0, -0.5, 100], size: [8, 1, 220])], length: 200)

/// In a workshop with this car to rebuild to.
private func workshop(_ other: Model, on model: Model = .rally, _ levels: [Change: Int] = [:], isEscaped: Bool = false) throws -> Run {
  var run = Run(seed: 5)
  run.choose(.go)
  var game = run.game()
  var pilot = Pilot(takingLeft: true)
  while !game.isStopped { game.advance(by: 1.0 / 60, input: pilot.input(for: game)) }
  run.end(game)
  var saved = try JSONSerialization.jsonObject(with: JSONEncoder().encode(run)) as! [String: Any]
  saved["changes"] = levels.keys.map(\.rawValue)
  saved["levels"] = levels.flatMap { [$0.key.rawValue, $0.value] as [Any] }
  (saved["nuts"], saved["parts"], saved["model"], saved["otherModel"], saved["isEscaped"]) = (100, 3, model.rawValue, other.rawValue, isEscaped)
  return try JSONDecoder().decode(Run.self, from: JSONSerialization.data(withJSONObject: saved))
}

@Test func upgradesStayWhenTheCarIsRebuilt() throws {
  let levels: [Change: Int] = [.steering: 2, .sail: 1, .turbo: 3]
  func rebuilt(to other: Model) throws -> Run {
    var run = try workshop(other, levels)
    let lost = run.lost(in: other)
    run.choose(.rebuild(other))
    #expect(run.model == other && run.nuts == 100 - Model.price && run.otherModel == nil)
    #expect(Set(run.owned) == Set(levels.keys).subtracting(lost) && run.levels == levels.filter { !lost.contains($0.key) })
    return run
  }
  for (other, lost) in [(Model.monster, Change.steering), (.soapbox, .sail), (.trike, nil), (.buggy, nil), (.bus, nil), (.paper, nil)] {
    let run = try rebuilt(to: other)
    #expect(run.owned.count == (lost == nil ? 3 : 2) && lost.map(run.changes.contains) != true)
    // What there is no place for is not for sale, and cannot be bought.
    #expect(run.offers.allSatisfy { $0.place.map { other.places($0) > 0 } ?? true })
    if let lost { #expect(!run.hasRoom(for: lost)) }
  }
  #expect(try workshop(.bus, isEscaped: true).price(.rebuild(.bus)) == 0)
}

@Test func someHaveTwoPlaces() throws {
  let trike = try workshop(.bus, on: .trike, [.steering: 2, .tripod: 1])
  #expect(trike.owned.count == 2 && trike.replaced(by: .splash) == .tripod && trike.lost(in: .bus) == [.tripod])
  // Six are one too many, and the one with the lowest level comes off.
  let full = try workshop(.trike, on: .rally, [.steering: 2, .turbo: 2, .springs: 1, .piston: 2, .magnet: 2, .sail: 2])
  #expect(full.lost(in: .trike) == [.springs] && full.lost(in: .bus).isEmpty)
  let bus = try workshop(.trike, on: .bus, [.wings: 1])
  #expect(bus.replaced(by: .sail) == nil && bus.hasRoom(for: .sail))
}

@Test func eachCarHasItsRule() {
  func game(_ model: Model, _ changes: Set<Change> = []) -> Game { Game(track: road, changes: changes, model: model) }
  #expect(game(.soapbox).tally.times == 1.5 && game(.rally).tally.times == 1)
  #expect(game(.buggy).airJumps == 1 && game(.buggy, [.airjump]).airJumps == 2)
  #expect(Model.buggy.parts == 3 && Game(track: road, parts: 3, model: .buggy).turning == 1)
  #expect(game(.bus).turning < game(.rally).turning)
  #expect(game(.paper).canGlide && !game(.rally).canGlide)
  let windy = Track(seed: 3, weather: .windy)
  #expect(abs(Game(track: windy, model: .paper).strongestWind) > abs(Game(track: windy).strongestWind))
  func speed(_ model: Model) -> Double {
    var game = game(model)
    game.advance(by: 1, input: Input())
    return game.speed
  }
  #expect(speed(.paper) > speed(.rally))
  /// Comes down so far past the side of the next platform.
  func lands(_ model: Model, past: Double) -> Bool {
    let boxes = [Box(centre: [0, -0.5, 30], size: [8, 1, 60]), Box(centre: [4 + past, -0.5, 130], size: [8, 1, 126])]
    var game = Game(track: Track(platforms: boxes, length: 180), model: model)
    while game.car.z < 58 { game.advance(by: 1.0 / 120, input: Input()) }
    while !game.isOnPlatform || game.car.z < 62, game.tally.falls == 0 { game.advance(by: 1.0 / 120, input: Input(jump: game.car.z < 60)) }
    return game.tally.falls == 0
  }
  #expect(lands(.rally, past: 0.2) && !lands(.rally, past: 0.5) && lands(.monster, past: 0.5) && !lands(.monster, past: 0.8))
}

@Test func anEscapeGivesAnotherCar() {
  var (escaped, others, count) = (0, 0, 0)
  for seed in 1...400 as ClosedRange<UInt64> {
    var run = Run(seed: seed)
    run.choose(.go)
    var game = run.game()
    var pilot = Pilot(taking: game.track.nextChoice?.isEscape == true ? .middle : .left)
    while !game.isStopped { game.advance(by: 1.0 / 60, input: pilot.input(for: game)) }
    run.end(game)
    guard run.stage == .workshop else { continue }
    #expect(run.otherModel != run.model && run.otherModel != .rally)
    if game.tally.isEscaped {
      escaped += 1
      #expect(run.otherModel.map { run.price(.rebuild($0)) } == 0)
    } else {
      count += 1
      if run.otherModel != nil { others += 1 }
    }
  }
  #expect(abs(Double(others) / Double(count) - 0.25) < 0.07, "\(others) of \(count), and \(escaped) escapes")
}
