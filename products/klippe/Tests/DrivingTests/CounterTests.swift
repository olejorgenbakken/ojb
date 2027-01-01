import Foundation
import Testing

@testable import Driving

/// A workshop with this on the car and this for sale.
private func workshop(_ upgrades: [Upgrade: Int] = [:], shelf: [Upgrade] = [.wings, .taximeter, .turbo], car: Model? = nil, nuts: Int = 24) -> Run {
  var run = Run(seed: 5)
  run.choose(.go)
  var game = Game(track: Track(platforms: [Box(centre: [0, -0.5, 100], size: [8, 1, 220])], length: 60))
  while !game.isStopped { game.advance(by: 1.0 / 60, input: Input()) }
  run.end(game)
  return rewritten(with(upgrades, run)) {
    ($0["shelf"], $0["otherModel"], $0["nuts"]) = (shelf.prefix(car == nil ? 3 : 2).map(\.rawValue), car?.rawValue, nuts)
  }
}

private let full: [Upgrade: Int] = [.jets: 3, .airBrake: 2, .chains: 1, .nitro: 2, .tuneUp: 2, .turbo: 1]

@Test func theLargeButtonDoesWhatIsChosen() {
  let run = workshop([.jets: 3, .turbo: 1, .headlights: 1])
  var counter = Counter()
  #expect(counter.deal(in: run) == .init(kind: .newOffers, words: "New offers", price: 3, option: .newOffers) && counter.words(in: run) == nil)

  counter.touch(.good(.upgrade(.wings)))
  #expect(counter.deal(in: run) == .init(kind: .buy, words: "Buy Wings", price: 14, option: .buy(.wings)))
  #expect(counter.words(in: run) == .init(title: "Wings", kind: "Uncommon", effect: "Hold to glide and fall 40 % slower", note: "Level 1 of 3"))
  #expect(Upgrade.allCases.allSatisfy { counter.mark($0, in: run) == ($0 == .wings ? .ring : .none) })

  // What it has rises, and the sign beside the car shows it before it is paid for.
  counter.touch(.good(.upgrade(.turbo)))
  #expect(counter.level(of: .turbo, in: run) == 2 && counter.mark(.turbo, in: run) == .ring && counter.level(of: .jets, in: run) == 3)
  #expect(counter.words(in: run) == .init(title: "Turbo", effect: "Each rev gives 7 % more speed", note: "Level 2 of 3"))

  counter.touch(.owned(.jets))
  #expect(counter.deal(in: run) == .init(kind: .remove, words: "Remove Jets", option: .remove(.jets)))
  #expect(counter.words(in: run)?.note == "Level 3 of 3. Gives no nuts back")

  counter.touch(.car)
  #expect(counter.deal(in: run).kind == .newOffers)
  #expect(counter.words(in: run) == .init(title: "Commuter", effect: "Turns faster. Room for 6 upgrades"))
  counter.touch(.car)
  #expect(counter == Counter())
}

/// Without what it takes there is no button, and the words say why.
@Test func whatCannotBeBoughtHasNoButton() {
  var counter = Counter()
  let poor = workshop([.jets: 3], nuts: 2)
  #expect(counter.deal(in: poor).option == nil)
  counter.touch(.good(.upgrade(.wings)))
  #expect(counter.deal(in: poor).option == nil && counter.words(in: poor)?.note == "You need 12 more nuts" && counter.isShort(in: poor))
  #expect(counter.words(in: workshop(nuts: 13))?.note == "You need 1 more nut")

  let run = workshop(full)
  counter = Counter()
  counter.touch(.good(.upgrade(.taximeter)))
  #expect(counter.deal(in: run).option == nil && counter.words(in: run)?.note == "The car is full. Remove one first")
  // A level more of one it has needs no room.
  counter.touch(.good(.upgrade(.turbo)))
  #expect(counter.deal(in: run).option == .buy(.turbo))
}

@Test func anotherCarSaysWhatComesOff() {
  let run = workshop([.wings: 1, .chains: 2], car: .monster)
  var counter = Counter()
  counter.touch(.good(.car(.monster)))
  #expect(counter.deal(in: run) == .init(kind: .buy, words: "Buy Monster", price: 22, option: .rebuild(.monster)))
  #expect(counter.words(in: run)?.note == "Chains comes off" && counter.mark(.chains, in: run) == .struck && counter.mark(.wings, in: run) == .none)
  #expect(counter.words(in: workshop([.wings: 1, .chains: 2, .spoiler: 1], car: .monster))?.note == "Chains, Spoiler come off")
  #expect(counter.words(in: workshop([.wings: 1], car: .monster))?.note == "All that is on the car comes along")
}

/// The brake comes after the wings, and says so when the car has them.
@Test func theAirBrakeSaysWhichHoldItIs() {
  var counter = Counter()
  counter.touch(.good(.upgrade(.airBrake)))
  #expect(counter.words(in: workshop(shelf: [.airBrake]))?.effect == "Hold in the air to come down fast")
  #expect(counter.words(in: workshop([.wings: 1], shelf: [.airBrake]))?.effect == "Let go and hold again to come down fast")
}

/// What is sold leaves its place empty, also a car.
@Test func nothingMovesOnTheShelf() {
  for (run, option) in [(workshop(), Run.Option.buy(.taximeter)), (workshop(car: .monster), .rebuild(.monster))] {
    var after = run
    after.choose(option)
    #expect(after.goods.count == 3 && run.goods.count { $0 == nil } == 0)
    #expect(zip(run.goods, after.goods).count { $0 != $1 } == 1 && after.goods.count { $0 == nil } == 1)
  }
}

/// Its meaning changes under the finger.
@Test func quickTouchesDoOneThing() {
  let run = workshop()
  var counter = Counter()
  let offers = counter.deal(in: run).option
  counter.touch(.good(.upgrade(.taximeter)))
  let buy = counter.deal(in: run).option

  var press = Press()
  press.begin(on: buy, at: 1)
  #expect(press.end(on: offers) == nil)
  // Lifting without having come down there does nothing.
  #expect(press.end(on: buy) == nil)
  press.begin(on: buy, at: 2)
  #expect(press.end(on: buy) == .buy(.taximeter))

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
  #expect(press.end(on: buy) == .buy(.taximeter))
  // To choose something does not make it shorter.
  press.acted(at: 7)
  press.chose(at: 7.1)
  press.begin(on: buy, at: 7.45)
  #expect(press.end(on: buy) == nil)
}

@Test func theKeysGoFromRowToRow() {
  let run = workshop([.jets: 3, .turbo: 1, .headlights: 1])
  let rows: [[Counter.Thing]] = [[.owned(.jets), .owned(.headlights)], [.owned(.turbo)], run.goods.compactMap { $0.map(Counter.Thing.good) }]
  var counter = Counter()
  counter.move(.right, among: rows)
  #expect(counter.thing == .good(.upgrade(.wings)))
  counter.move(.left, among: rows)
  #expect(counter.thing == .good(.upgrade(.turbo)))
  counter.move(.up, among: rows)
  #expect(counter.thing == .owned(.turbo))
  counter.move(.up, among: rows)
  counter.move(.up, among: rows)
  counter.move(.right, among: rows)
  #expect(counter.thing == .owned(.headlights))
  counter.stepBack()
  #expect(counter == Counter())
}

/// The workshop has room for two lines on the smallest screen at the usual text size, and 46 letters go in one.
@Test func whatIsSaidFitsInTwoLines() {
  let effects = Upgrade.allCases.flatMap { one in (1...one.highestLevel).flatMap { [one.effect(at: $0), one.effect(at: $0, withWings: true)] } } + Model.allCases.map(\.effect)
  // Some of a line is lost where a long word does not fit.
  for words in effects { #expect(words.count <= 84, "\(words)") }
}
