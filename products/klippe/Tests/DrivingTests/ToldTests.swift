import Testing

@testable import Driving

/// Each jump with another wind is told of on the platform before it, once, and so is each part that is lost.
@Test(arguments: 1...3 as ClosedRange<UInt64>) func theWindAndThePartsAreToldOfOnce(seed: UInt64) {
  var game = Game(track: Track(seed: seed, weather: .windy))
  var pilot = Pilot(takingLeft: true)
  var told = Told()
  var (heard, last, areInTheAir) = ([String](), 0, false)
  while !game.isStopped {
    let words = told.follow(game)
    if words.contains(where: { $0.contains("ind") }) { areInTheAir = areInTheAir || !game.isOnPlatform }
    heard += words
    // What was said last is never far from how it blows.
    if game.isOnPlatform {
      if let one = words.last(where: { $0.contains("ind") }) { last = Int(game.wind.rounded()); #expect(one == Told.words(wind: last)) }
      #expect(abs(Int(game.wind.rounded()) - last) < Told.step)
    }
    #expect(told.follow(game).isEmpty)
    game.advance(by: 1.0 / 60, input: pilot.input(for: game))
  }
  #expect(!areInTheAir)
  #expect(heard.contains { $0.contains("ind") })
}

@Test func aFallTellsWhatIsLeft() {
  var game = Game(track: Track(seed: 3))
  var told = Told()
  #expect(!told.follow(game).contains { $0.contains("art") })
  var heard: [String] = []
  // Nobody jumps, so the car falls until nothing is left.
  while !game.isStopped {
    game.advance(by: 1.0 / 60, input: Input())
    heard += told.follow(game).filter { $0.contains("art") }
  }
  #expect(heard == ["3 parts left", "2 parts left", "Last part", "No parts left"])
}

@Test func theWindIsSaidWithItsWay() {
  #expect([-3, 0, 5].map { Told.words(wind: $0) } == ["Wind 3 to the left", "No wind", "Wind 5 to the right"])
}
