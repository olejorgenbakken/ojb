import Foundation
import Testing

@testable import Driving

/// Every way there is: easy, each kind alone, and two and three together.
private let ways: [Set<Kind>] = (0..<64).map { bits in Set(Kind.allCases.enumerated().filter { bits >> $0.offset & 1 == 1 }.map(\.element)) }.filter { $0.count < 4 }

private func name(_ kinds: Set<Kind>) -> String { kinds.isEmpty ? "easy" : Kind.allCases.filter(kinds.contains).map(\.rawValue).joined(separator: "+") }

@Test func thereAre42KindsOfWay() { #expect(ways.count == 42) }

/// One at a time on the first two tracks, up to two on the next three, and then up to three. The two at a fork are never alike.
@Test func thereIsMoreAtOnceFurtherOn() {
  for number in 1...8 {
    var most = 0
    var three: Set<Set<Kind>> = []
    for seed in 1...300 as ClosedRange<UInt64> {
      var track = Track(seed: seed, difficulty: Double(number - 1) / 7)
      while let choice = track.nextChoice {
        #expect(choice.left.kinds != choice.right.kinds)
        most = max(most, choice.left.kinds.count, choice.right.kinds.count)
        three.formUnion([choice.left.kinds, choice.right.kinds])
        track = track.taking(seed.isMultiple(of: 2) ? .left : .right)
      }
    }
    #expect(most == (number < 3 ? 1 : number < 6 ? 2 : 3), "\(number)")
    if number == 8 { #expect(three.count == 42) }
  }
}

/// So at least one way at each fork can be done with the car as it begins.
@Test(arguments: [0, 0.5, 1]) func aNewCarCanDriveEveryKindOfWay(difficulty: Double) async {
  let falls = await inParallel(42 * 8) { number -> String? in
    let kinds = ways[Int(number) % 42]
    let biome = Biome.allCases[Int(number) / 42 % 6]
    let track = Track(seed: number, weather: number.isMultiple(of: 3) ? .windy : .clear, biome: biome, difficulty: difficulty, kinds: kinds)
    var game = Game(track: track)
    var pilot = Pilot(takingLeft: number.isMultiple(of: 2))
    while game.status == .driving, game.tally.falls == 0 { game.advance(by: 1.0 / 60, input: pilot.input(for: game)) }
    return game.tally.falls == 0 ? nil : "\(name(kinds)) \(number) \(biome) at \(Int(game.car.z)) from \(game.lastPlatform)"
  }.compactMap { $0 }
  #expect(falls.isEmpty, "\(falls)")
}

@Test func threeOfTenKickersLeadToASecretWay() {
  var (kickers, secret) = (0, 0)
  for number in 1...8 {
    for seed in 1...400 as ClosedRange<UInt64> {
      var track = Track(seed: seed, difficulty: Double(number - 1) / 7)
      while let choice = track.nextChoice {
        let side: Side = seed.isMultiple(of: 2) ? .left : .right
        track = track.taking(side)
        guard choice[side].kinds.contains(.kicker) else { continue }
        kickers += 1
        if track.nextChoice?.isEscape == true { secret += 1 }
      }
    }
  }
  let share = Double(secret) / Double(kickers)
  #expect(abs(share - 0.3) < 0.03, "\(share) of \(kickers)")
}

/// A car that stands on one that slides goes with it, and one that leans pushes it down that way until somebody steers.
@Test func aPlatformMovesTheCar() throws {
  let track = Track(seed: 5, weather: .clear, kinds: [.moving])
  let (index, _) = try #require(track.sways.min { $0.key < $1.key })
  var game = Game(track: track)
  game.place(on: index)
  let from = game.car.x - game.track.platforms[index].centre.x
  let start = game.track.platforms[index].centre.x
  for _ in 0..<40 { game.advance(by: 1.0 / 60, input: Input(moved: 0)) }
  #expect(abs(game.track.platforms[index].centre.x - start) > 0.1)
  #expect(abs(game.car.x - game.track.platforms[index].centre.x - from) < 0.05)

  let leaning = Track(seed: 5, weather: .clear, kinds: [.tilted])
  let (other, tilt) = try #require(leaning.tilts.min { $0.key < $1.key })
  for input in [Input(moved: 0), Input()] {
    var game = Game(track: leaning)
    game.place(on: other)
    for _ in 0..<40 { game.advance(by: 1.0 / 60, input: input) }
    #expect((game.car.x - leaning.platforms[other].centre.x) * (tilt > 0 ? 1 : -1) > 0.5)
  }
  // The mine cart is held by its rails.
  var cart = Game(track: leaning, model: .cart)
  cart.place(on: other)
  #expect(cart.tilting == 0)
}

/// How often the drivers fall on each kind of way and each two and three together. `ROAD=8` prints it for that track.
@Test(.enabled(if: ProcessInfo.processInfo.environment["ROAD"] != nil)) func measureTheRoad() async {
  let number = Double(ProcessInfo.processInfo.environment["ROAD"]!)!
  print("Falls for each 100 platforms on track \(Int(number)): new, middling, good")
  var lines: [(Double, String)] = []
  for kinds in ways {
    var all: [Double] = []
    for level in Player.Level.all {
      let results = await inParallel(48) { seed -> (Int, Int) in
        let track = Track(seed: seed, weather: .clear, biome: Biome.allCases[Int(seed % 6)], difficulty: (number - 1) / 7, kinds: kinds)
        var game = Game(track: track)
        var player = Player(level, seed: seed)
        var (falls, platforms, last) = (0, 0, 0)
        for _ in 0..<60 * 150 where game.status == .driving {
          // So that a fall never ends it.
          if game.tally.earned == 0 { game.tally.nuts = 1 }
          let before = (game.tally.falls, game.track.ways.count)
          game.advance(by: 1.0 / 60, input: player.input(for: game))
          // Not before the first fork, where the road has no kind.
          guard before.1 > 0 else { continue }
          falls += game.tally.falls - before.0
          if game.lastPlatform != last { (platforms, last) = (platforms + 1, game.lastPlatform) }
        }
        return (falls, platforms)
      }
      all.append(100 * Double(results.reduce(0) { $0 + $1.0 }) / Double(max(1, results.reduce(0) { $0 + $1.1 })))
    }
    lines.append((all[1], "\(name(kinds)): " + all.map { String(format: "%.1f", $0) }.joined(separator: " ")))
  }
  for line in lines.sorted(by: { $0.0 < $1.0 }) { print(line.1) }
}
