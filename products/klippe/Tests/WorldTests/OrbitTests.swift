import Testing

@testable import World

@Test func threeRoundsOneWay() {
  var orbit = Orbit()
  func turn(_ times: Int, by angle: Double) {
    for _ in 0..<times {
      orbit.turn(by: angle)
      while !orbit.isAtRest { orbit.advance(by: 1.0 / 60, isStill: false) }
    }
  }
  turn(16, by: .pi / 4)
  #expect(orbit.rounds == 2)
  // Back again, and three rounds from there.
  turn(8, by: -.pi / 4)
  #expect(orbit.rounds == 1)
  turn(16, by: .pi / 4)
  #expect(orbit.rounds == 3)
  orbit.enter()
  #expect(orbit.rounds == 0)
  // With a finger, in the other direction.
  for _ in 0..<20 {
    orbit.hold()
    for _ in 0..<13 { orbit.drag(10, 0) }
    orbit.release()
  }
  #expect(orbit.rounds == 3)
}
