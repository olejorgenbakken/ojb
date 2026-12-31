import Foundation
import Testing

@testable import Driving

/// A workshop with this on the car and this for sale.
private func workshop(
  _ levels: [Change: Int] = [:], shelf: [Change] = [.camper, .radar, .piston], tool: Item? = nil, car: Model? = nil, parts: Int = 4, nuts: Int = 24
) throws -> Run {
  var run = Run(seed: 5)
  run.choose(.go)
  var game = Game(track: Track(platforms: [Box(centre: [0, -0.5, 100], size: [8, 1, 220])], length: 60))
  while !game.isStopped { game.advance(by: 1.0 / 60, input: Input()) }
  run.end(game)
  var saved = try JSONSerialization.jsonObject(with: JSONEncoder().encode(run)) as! [String: Any]
  saved["changes"] = levels.keys.map(\.rawValue)
  saved["levels"] = levels.flatMap { [$0.key.rawValue, $0.value] as [Any] }
  saved["shelf"] = shelf.prefix(tool == nil && car == nil ? 3 : 2).map(\.rawValue)
  saved["tool"] = tool?.rawValue
  saved["otherModel"] = car?.rawValue
  (saved["parts"], saved["nuts"]) = (parts, nuts)
  return try JSONDecoder().decode(Run.self, from: JSONSerialization.data(withJSONObject: saved))
}

private let full: [Change: Int] = [.wings: 3, .springs: 2, .steering: 1, .streak: 2, .toll: 2, .hoarder: 1]

@Test func theLargeButtonDoesWhatIsChosen() throws {
  let run = try workshop([.wings: 3, .piston: 1, .lamps: 1], parts: 3)
  var counter = Counter()
  #expect(counter.deal(in: run) == .init(kind: .newOffers, words: "New offers", price: 3, option: .newOffers) && counter.words(in: run) == nil)

  counter.touch(.good(.change(.camper)), in: run)
  #expect(counter.deal(in: run) == .init(kind: .buy, words: "Buy Camper", price: 14, option: .buy(.camper)))
  #expect(counter.words(in: run) == .init(title: "Camper", kind: "Uncommon", effect: "Higher × after new places", note: "Level 1 of 3. Wings comes off"))
  #expect(counter.mark(.wings, in: run) == .struck && counter.mark(.lamps, in: run) == .none)

  // What it has rises, and the sign beside the car shows it before it is paid for.
  counter.touch(.good(.change(.piston)), in: run)
  #expect(counter.level(of: .piston, in: run) == 2 && counter.mark(.piston, in: run) == .ring)
  #expect(counter.words(in: run)?.note == "Level 2 of 4" && counter.words(in: run)?.kind == nil)

  counter.touch(.owned(.wings), in: run)
  #expect(counter.deal(in: run) == .init(kind: .remove, words: "Remove Wings", option: .remove(.wings)))
  #expect(counter.words(in: run)?.note == "Level 3 of 3. Gives no nuts back")

  counter.touch(.car, in: run)
  #expect(counter.deal(in: run).kind == .newOffers)
  #expect(counter.words(in: run) == .init(title: "Rally", effect: "3 of 4 parts left"))
  counter.touch(.car, in: run)
  #expect(counter == Counter())
}

/// Without what it takes there is no button, and the words say why.
@Test func whatCannotBeBoughtHasNoButton() throws {
  var counter = Counter()
  let poor = try workshop([.wings: 3], nuts: 2)
  #expect(counter.deal(in: poor).option == nil)
  counter.touch(.good(.change(.camper)), in: poor)
  #expect(counter.deal(in: poor).option == nil && counter.words(in: poor)?.note == "You need 12 more nuts")
  let short = try workshop(nuts: 13)
  #expect(counter.words(in: short)?.note == "You need 1 more nut")

  let run = try workshop(full)
  counter = Counter()
  counter.touch(.good(.change(.radar)), in: run)
  #expect(counter.deal(in: run).option == nil && counter.words(in: run)?.note == "The car is full. Remove one first")
  // One that takes the place of another fits anyway.
  counter.touch(.good(.change(.camper)), in: run)
  #expect(counter.deal(in: run).option == .buy(.camper))
}

@Test func aToolIsUsedOnWhatIsTouched() throws {
  let run = try workshop([.wings: 3, .piston: 1, .lamps: 1, .springs: 2], tool: .weld)
  #expect(run.goods == [.tool(.weld), .change(.camper), .change(.radar)])
  var counter = Counter()
  counter.touch(.good(.tool(.weld)), in: run)
  #expect(counter.words(in: run)?.note == "Choose the upgrade to raise" && counter.deal(in: run).option == nil)
  #expect(counter.mark(.wings, in: run) == .pale && counter.mark(.piston, in: run) == .open)
  // One that cannot rise is not taken, and is not removed either.
  counter.touch(.owned(.wings), in: run)
  #expect(counter.picked.isEmpty && counter.deal(in: run).kind == .buy)

  counter.touch(.owned(.piston), in: run)
  #expect(counter.words(in: run) == .init(title: "Weld", effect: "Piston goes to level 3", note: "Choose the upgrade to give up"))
  #expect(counter.level(of: .piston, in: run) == 3 && counter.mark(.wings, in: run) == .open && counter.deal(in: run).option == nil)
  counter.touch(.owned(.lamps), in: run)
  #expect(counter.words(in: run)?.note == "Lamps is lost" && counter.mark(.lamps, in: run) == .struck)
  #expect(counter.deal(in: run) == .init(kind: .buy, words: "Buy Weld", price: 14, option: .weld(.piston, losing: .lamps)))

  // Each choice is taken back by itself.
  counter.touch(.owned(.lamps), in: run)
  #expect(counter.picked == [.piston])
  counter.stepBack()
  counter.stepBack()
  #expect(counter == Counter())
}

@Test func eachToolSaysWhatHappens() throws {
  var counter = Counter()
  var run = try workshop([.piston: 1, .wings: 1], tool: .copy)
  counter.touch(.good(.tool(.copy)), in: run)
  #expect(counter.deal(in: run).price == 12 && counter.deal(in: run).isLeast)
  counter.touch(.owned(.wings), in: run)
  #expect(counter.deal(in: run) == .init(kind: .buy, words: "Buy Copy", price: 18, option: .copy(.wings)))
  #expect(counter.words(in: run)?.effect == "Wings goes to level 2")
  // What costs too much cannot be chosen.
  run = try workshop([.piston: 1, .wings: 1], tool: .copy, nuts: 12)
  counter = Counter()
  counter.touch(.good(.tool(.copy)), in: run)
  #expect(counter.open(in: run) == [.piston] && counter.words(in: run)?.note == "Choose the upgrade to raise")

  run = try workshop([.piston: 1], tool: .swap)
  counter = Counter()
  counter.touch(.good(.tool(.swap)), in: run)
  counter.touch(.owned(.piston), in: run)
  #expect(counter.words(in: run)?.effect == "Piston becomes an uncommon one" && counter.deal(in: run).option == .swap(.piston))
}

@Test func anotherCarSaysWhatComesOff() throws {
  let run = try workshop([.wings: 1, .steering: 2], car: .monster)
  var counter = Counter()
  counter.touch(.good(.car(.monster)), in: run)
  #expect(counter.deal(in: run) == .init(kind: .buy, words: "Buy Monster", price: 22, option: .rebuild(.monster)))
  #expect(counter.words(in: run)?.note == "Steering comes off" && counter.mark(.steering, in: run) == .struck)
  let other = try workshop([.wings: 1], car: .buggy)
  counter.touch(.good(.car(.buggy)), in: other)
  #expect(counter.words(in: other)?.note == "All that is on the car comes along")
}

/// What is sold leaves its place empty, also a tool and a car.
@Test func nothingMovesOnTheShelf() throws {
  for (run, option) in [
    (try workshop(), Run.Option.buy(.radar)), (try workshop([.piston: 1, .lamps: 1], tool: .weld), .weld(.piston, losing: .lamps)),
    (try workshop(car: .buggy), .rebuild(.buggy)),
  ] {
    var after = run
    after.choose(option)
    #expect(after.goods.count == 3 && run.goods.count { $0 == nil } == 0)
    #expect(zip(run.goods, after.goods).count { $0 != $1 } == 1 && after.goods.count { $0 == nil } == 1)
  }
}

/// Its meaning changes under the finger.
@Test func quickTouchesDoOneThing() throws {
  let run = try workshop()
  var counter = Counter()
  let offers = counter.deal(in: run).option
  counter.touch(.good(.change(.radar)), in: run)
  let buy = counter.deal(in: run).option

  var press = Press()
  press.begin(on: buy, at: 1)
  #expect(press.end(on: offers) == nil)
  // Lifting without having come down there does nothing.
  #expect(press.end(on: buy) == nil)
  press.begin(on: buy, at: 2)
  #expect(press.end(on: buy) == .buy(.radar))

  press.acted(at: 2)
  for time in stride(from: 2.2, to: 4, by: 0.3) {
    press.begin(on: offers, at: time)
    #expect(press.end(on: offers) == nil, "\(time)")
  }
  press.begin(on: offers, at: 5)
  #expect(press.end(on: offers) == .newOffers)

  press.chose(at: 6)
  press.begin(on: buy, at: 6.2)
  #expect(press.end(on: buy) == nil)
  press.begin(on: buy, at: 6.31)
  #expect(press.end(on: buy) == .buy(.radar))
  // To choose something does not make it shorter.
  press.acted(at: 7)
  press.chose(at: 7.1)
  press.begin(on: buy, at: 7.45)
  #expect(press.end(on: buy) == nil)
}

@Test func theKeysGoFromRowToRow() throws {
  let run = try workshop([.wings: 3, .piston: 1, .lamps: 1], tool: .weld)
  let rows: [[Counter.Thing]] = [[.owned(.wings), .owned(.lamps)], [.owned(.piston)], run.goods.compactMap { $0.map(Counter.Thing.good) }]
  var counter = Counter()
  counter.move(.right, among: rows, in: run)
  #expect(counter.thing == .good(.tool(.weld)))
  // Then they go between what it can be used on, and Return takes one.
  counter.move(.right, among: rows, in: run)
  #expect(counter.focus == .lamps && counter.picked.isEmpty)
  counter.move(.right, among: rows, in: run)
  let isTaken = counter.pickFocus(in: run)
  #expect(isTaken && counter.picked == [.piston] && counter.focus == nil)
  counter.clear()
  counter.move(.left, among: rows, in: run)
  counter.stepBack()
  counter.touch(.good(.change(.radar)), in: run)
  counter.move(.up, among: rows, in: run)
  #expect(counter.thing == .owned(.piston))
  counter.move(.up, among: rows, in: run)
  counter.move(.up, among: rows, in: run)
  counter.move(.right, among: rows, in: run)
  #expect(counter.thing == .owned(.lamps))
}

/// Each has one line on the smallest screen at the usual text size, which has room for 46 letters.
@Test func whatIsSaidFitsInALine() {
  let effects = Change.allCases.flatMap { change in (1...4).map { change.effect(at: $0) } } + Item.allCases.map(\.effect) + Model.allCases.map(\.effect)
  for words in effects { #expect(words.count <= 46, "\(words)") }
}

@Test func aToolShowsWhatComes() throws {
  var counter = Counter()
  let weld = try workshop([.piston: 1, .lamps: 1], tool: .weld)
  counter.touch(.good(.tool(.weld)), in: weld)
  #expect(counter.isWelding && counter.coming(.piston, in: weld) == nil)
  counter.touch(.owned(.piston), in: weld)
  counter.touch(.owned(.lamps), in: weld)
  #expect(counter.coming(.piston, in: weld) == .higher && counter.coming(.lamps, in: weld) == nil)
  let swap = try workshop([.piston: 1, .lamps: 1], tool: .swap)
  counter = Counter()
  counter.touch(.good(.tool(.swap)), in: swap)
  let one = try #require(counter.open(in: swap).first)
  counter.touch(.owned(one), in: swap)
  #expect(counter.coming(one, in: swap) == Change.Rarity(rawValue: one.rarity.rawValue + 1).map(Counter.Coming.another))
  #expect(!counter.isWelding)
}
