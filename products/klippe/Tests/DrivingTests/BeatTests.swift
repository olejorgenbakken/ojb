import Testing

@testable import Driving

@Test func eachFrameMovesTheGameAsFar() {
  var beat = Beat()
  // A phone says when a frame is shown, and a hair is off by the rounding.
  let steps = (0..<600).map { beat.step(to: 100 + Double($0) / 60 + ($0 % 3 == 0 ? 1e-5 : 0), each: 1.0 / 60) }
  #expect(steps.allSatisfy { abs($0 - 1.0 / 60) < 1e-9 })
  // One that was not drawn is caught up with, and a long wait is not driven.
  #expect(abs(beat.step(to: 100 + 601.0 / 60, each: 1.0 / 60) - 2.0 / 60) < 1e-9)
  #expect(beat.step(to: 200, each: 1.0 / 60) <= 0.26)
  beat.skip()
  #expect(abs(beat.step(to: 300, each: 1.0 / 60) - 1.0 / 60) < 1e-9)
}

/// The game goes as fast on every screen.
@Test(arguments: [50, 59.94, 60, 75, 90, 120] as [Double]) func noScreenMakesItFaster(rate: Double) {
  var beat = Beat()
  _ = beat.step(to: 0, each: 1 / rate)
  let sum = (1...1000).reduce(0) { $0 + beat.step(to: Double($1) / rate, each: 1 / rate) }
  #expect(abs(sum - 1000 / rate) < 0.02)
}
