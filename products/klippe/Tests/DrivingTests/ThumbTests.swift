import Testing

@testable import Driving

@Test func theThumbSteersFromWhereItIsPutDown() {
  var thumb = Thumb()
  #expect(thumb.input() == Input())
  thumb.touch(at: 300)
  #expect(thumb.input() == Input(glide: true))
  thumb.move(to: 300 + Thumb.reach / 2)
  #expect(thumb.input().steer == 0.5)
  // It went on, and turning back is felt at once.
  thumb.move(to: 500)
  #expect(thumb.input().steer == 1)
  thumb.move(to: 500 - Thumb.reach)
  #expect(thumb.input().steer == 0)
}

@Test func aLiftIsOneJump() {
  var thumb = Thumb()
  thumb.touch(at: 10)
  thumb.lift()
  #expect(thumb.input() == Input(jump: true))
  #expect(thumb.input() == Input())
  // The system took it, or it was never there.
  thumb.touch(at: 10)
  thumb.cancel()
  thumb.lift()
  #expect(thumb.input().jump == false)
}

/// Held again in the air, the car glides and does not use its second jump.
@Test func aHeldThumbGlidesWithoutAJump() {
  func airTime(_ held: Bool) -> (time: Double, isRisingAgain: Bool) {
    var game = Game(track: Track(seed: 1), changes: [.wings, .airjump])
    game.advance(by: 0.2, input: Input())
    game.advance(by: 1.0 / 120, input: Input(jump: true))
    var (time, isRisingAgain) = (0.0, false)
    while !game.isOnPlatform || time < 0.1, time < 5 {
      let climb = game.climb
      game.advance(by: 1.0 / 120, input: Input(glide: held))
      if !game.isOnPlatform, game.climb > climb { isRisingAgain = true }
      time += 1.0 / 120
    }
    return (time, isRisingAgain)
  }
  #expect(airTime(true).time > airTime(false).time + 0.1)
  #expect(!airTime(true).isRisingAgain)
}
