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
    for _ in 0..<13 { orbit.drag(10) }
    orbit.release()
  }
  #expect(orbit.rounds == 3)
}

/// No pinch or wheel takes the eye into the car, or far away from it. The car is 1.75 metres to its nose.
@Test(arguments: [1.25, 3, 25, 1 / 1.25, 0.1]) func aPinchStaysClearOfTheCar(_ by: Double) {
  var orbit = Orbit()
  for _ in 0..<60 {
    orbit.pinch(by)
    #expect(orbit.view.zoom * 9.6 > 4 && orbit.view.zoom < 2, "\(orbit.view.zoom)")
  }
}
