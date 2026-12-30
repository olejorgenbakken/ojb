import Foundation
import Testing

@testable import Driving

/// Where the second track is chosen, with these in the hand.
private func tracks(_ items: [Item], with changes: [Change] = []) throws -> Run {
  var run = Run(seed: 5)
  run.choose(.go)
  var game = Game(track: Track(platforms: [Box(centre: [0, -0.5, 100], size: [8, 1, 220])], length: 60))
  while !game.isStopped { game.advance(by: 1.0 / 60, input: Input()) }
  run.end(game)
  var saved = try JSONSerialization.jsonObject(with: JSONEncoder().encode(run)) as! [String: Any]
  saved["items"] = items.map(\.rawValue)
  saved["changes"] = changes.map(\.rawValue)
  run = try JSONDecoder().decode(Run.self, from: JSONSerialization.data(withJSONObject: saved))
  run.choose(.tracks)
  return run
}

/// What the menu does with what a touch gives.
extension Crossing {
  fileprivate mutating func play(_ run: inout Run, _ touch: (inout Crossing, Run) -> Run.Option?) {
    if let option = touch(&self, run) { run.choose(option) }
    settle(in: run)
  }
}

@Test func aSignAndATrackAreTouchedInAnyOrder() throws {
  let start = try tracks([.nightfall, .market])
  var (run, crossing) = (start, Crossing())
  #expect(crossing.act(in: run) == nil && crossing.words(in: run) == nil)

  crossing.play(&run) { $0.touch(sign: 0, in: $1) }
  #expect(crossing.sign == 0 && crossing.told == .nightfall && run == start)
  // Again, and it is let go.
  crossing.play(&run) { $0.touch(sign: 0, in: $1) }
  #expect(crossing == Crossing())
  crossing.play(&run) { $0.touch(sign: 0, in: $1) }
  crossing.play(&run) { $0.touch(track: 1, in: $1) }
  #expect(crossing.track == 1 && crossing.sign == nil && run.plans[1].notices == [.nightfall])

  var (other, second) = (start, Crossing())
  second.play(&other) { $0.touch(track: 1, in: $1) }
  #expect(other == start && second.words(in: other) == "Go to track 2/8" && second.act(in: other) == .track(1))
  second.play(&other) { $0.touch(sign: 0, in: $1) }
  #expect(other == run && second == crossing)

  var (dragged, third) = (start, Crossing())
  third.play(&dragged) { $0.put(0, at: 1, in: $1) }
  #expect(dragged == run && third == crossing)
}

@Test func aSignKeepsItsPlaceInTheHand() throws {
  let start = try tracks([.nightfall, .market])
  var (run, crossing) = (start, Crossing())
  crossing.play(&run) { $0.put(1, at: 0, in: $1) }
  #expect(crossing.hand(in: run) == [.init(item: .nightfall, at: nil), .init(item: .market, at: 0)])
  #expect(crossing.signs(at: 0, in: run) == [1] && !crossing.canPut(1, at: 0, in: run) && crossing.canPut(1, at: 1, in: run))
  // It stays there when another track is looked at, and is moved or taken back.
  crossing.play(&run) { $0.touch(track: 1, in: $1) }
  #expect(crossing.told == nil && crossing.signs(at: 0, in: run) == [1])
  crossing.play(&run) { $0.put(1, at: 1, in: $1) }
  #expect(run.plans[0].notices.isEmpty && run.plans[1].notices == [.market])
  crossing.play(&run) { $0.touch(sign: 1, in: $1) }
  #expect(run.plans.allSatisfy(\.notices.isEmpty) && crossing.track == 1 && run.items == start.items)
}

/// They show something new, so they are not tried for free.
@Test(arguments: [Item.detour, .forecast]) func whatShowsSomethingNewIsUsedByTheButton(item: Item) throws {
  let start = try tracks([item, .market])
  var (run, crossing) = (start, Crossing())
  crossing.play(&run) { $0.put(0, at: 1, in: $1) }
  #expect(run == start && crossing.signs(at: 1, in: run) == [0] && crossing.act(in: run) == .use(item, at: 1))
  #expect(crossing.words(in: run) == "Use \(item.title)")
  // Another track is gone to without it.
  var other = crossing
  other.play(&run) { $0.touch(track: 0, in: $1) }
  #expect(other.act(in: run) == .track(0))
  other.play(&run) { $0.touch(sign: 0, in: $1) }
  #expect(other.signs(at: 1, in: run).isEmpty && run == start)

  crossing.play(&run) { $0.act(in: $1) }
  #expect(run.items == [.market] && run.plans[1] != start.plans[1] && run.plans[0] == start.plans[0])
  #expect(crossing.act(in: run) == .track(1) && crossing.told == nil && crossing.signs(at: 1, in: run).isEmpty)
}

/// A car with Monsoon has the same weather on all tracks, and Forecast would be used up for nothing.
@Test func forecastIsKeptWhenMonsoonDecidesTheWeather() throws {
  var (run, crossing) = (try tracks([.forecast, .detour], with: [.monsoon]), Crossing())
  #expect(!crossing.canPut(0, at: 0, in: run) && crossing.canPut(1, at: 0, in: run))
  #expect(!run.options.contains(.use(.forecast, at: 0)) && run.options.contains(.use(.detour, at: 0)))
  let before = run
  run.choose(.use(.forecast, at: 0))
  crossing.play(&run) { $0.put(0, at: 0, in: $1) }
  #expect(run == before && crossing.signs(at: 0, in: run).isEmpty)
  #expect(Crossing().canPut(0, at: 0, in: try tracks([.forecast])))
}

@Test func twoOfTheSameStandAtTwoTracks() throws {
  var (run, crossing) = (try tracks([.quarry, .quarry]), Crossing())
  crossing.play(&run) { $0.put(0, at: 0, in: $1) }
  #expect(!crossing.canPut(1, at: 0, in: run))
  // It cannot stand here too, so it is taken up and waits for another track.
  crossing.play(&run) { $0.touch(sign: 1, in: $1) }
  #expect(crossing.sign == 1 && crossing.track == nil)
  crossing.play(&run) { $0.touch(track: 1, in: $1) }
  #expect(run.plans[0].notices == [.quarry] && run.plans[1].notices == [.quarry])
  crossing.play(&run) { $0.touch(track: 0, in: $1) }
  crossing.play(&run) { $0.act(in: $1) }
  #expect(run.stage == .ready && run.items == [.quarry])
}

@Test func theKeysChooseATrackAndASign() throws {
  var (run, crossing) = (try tracks([.nightfall, .market]), Crossing())
  crossing.move(by: -1, in: run)
  #expect(crossing.track == run.plans.count - 1)
  crossing.move(by: 1, in: run)
  #expect(crossing.track == 0)
  crossing.moveFocus(in: run)
  crossing.moveFocus(in: run)
  #expect(crossing.focus == 1)
  crossing.play(&run) { $0.touch(sign: 1, in: $1) }
  #expect(run.plans[0].notices == [.market] && crossing.focus == nil)
  for _ in 0..<3 { crossing.moveFocus(in: run) }
  #expect(crossing.focus == nil)
  crossing.stepBack(in: run)
  #expect(crossing.track == nil && run.plans[0].notices == [.market])
}

@Test func theSceneIsTouchedToGoBack() throws {
  var (run, crossing) = (try tracks([.nightfall]), Crossing())
  crossing.play(&run) { $0.touch(track: 1, in: $1) }
  crossing.play(&run) { $0.touch(track: 1, in: $1) }
  #expect(crossing == Crossing() && crossing.act(in: run) == nil)
  // A sign that waits is put up by the touch, and the track is still chosen.
  crossing.play(&run) { $0.touch(track: 1, in: $1) }
  crossing.play(&run) { $0.touch(sign: 0, in: $1) }
  #expect(crossing.track == 1 && run.plans[1].notices == [.nightfall])
  crossing.play(&run) { $0.touch(track: 1, in: $1) }
  #expect(crossing.track == nil && run.plans[1].notices == [.nightfall])
}

/// There is nothing to go back to.
@Test func theOnlyTrackIsAlwaysChosen() throws {
  let start = try tracks([])
  var saved = try JSONSerialization.jsonObject(with: JSONEncoder().encode(start)) as! [String: Any]
  saved["plans"] = Array((saved["plans"] as! [Any]).prefix(1))
  let run = try JSONDecoder().decode(Run.self, from: JSONSerialization.data(withJSONObject: saved))
  var crossing = Crossing()
  crossing.settle(in: run)
  #expect(run.plans.count == 1 && crossing.track == 0)
  _ = crossing.touch(track: 0, in: run)
  #expect(crossing.track == 0)
  crossing.stepBack(in: run)
  #expect(crossing.track == 0)
}
