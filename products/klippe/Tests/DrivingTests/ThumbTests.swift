import Testing

@testable import Driving

private let touched: Thumb = {
  var thumb = Thumb()
  thumb.touch(x: 300, y: 600, at: 0)
  return thumb
}()

@Test func theCarGoesAsFarAsTheThumb() {
  var none = Thumb()
  #expect(none.input() == Input(moved: 0))
  var thumb = touched
  #expect(thumb.input() == Input(glide: true, moved: 0))
  thumb.move(x: 340, y: 600, at: 0.1)
  thumb.move(x: 360, y: 602, at: 0.2)
  #expect(abs(thumb.input().moved! - 60 * Thumb.metres) < 0.001)
  #expect(thumb.input().moved == 0)
  // Put down somewhere else, it goes on from where the car is.
  thumb.lift()
  thumb.touch(x: 20, y: 300, at: 1)
  #expect(thumb.input() == Input(glide: true, moved: 0))
}

@Test func aFlickIsOneJumpAndDoesNotSteer() {
  var thumb = touched
  thumb.move(x: 303, y: 590, at: 0.01)
  #expect(!thumb.input().jump)
  thumb.move(x: 306, y: 580, at: 0.02)
  let input = thumb.input()
  #expect(input.jump && input.glide && input.moved == 0)
  // The rest of the same flick.
  thumb.move(x: 308, y: 550, at: 0.03)
  thumb.move(x: 310, y: 520, at: 0.04)
  #expect(!thumb.input().jump)
  // Down again and up once more, without lifting it.
  thumb.move(x: 310, y: 530, at: 0.2)
  thumb.move(x: 310, y: 515, at: 0.22)
  #expect(thumb.input().jump)
}

/// A thumb goes up and back in an arc, and the car is to end where it was.
@Test(arguments: [0.3, 0.6]) func theWayBackFromAFlickDoesNotSteer(slant: Double) {
  var thumb = touched
  var moved = 0.0
  for step in 1...20 {
    let up = Double(step <= 10 ? step : 20 - step) * 8
    thumb.move(x: 300 + up * slant, y: 600 - up, at: Double(step) / 120)
    moved += thumb.input().moved!
  }
  #expect(abs(moved) < 0.1)
}

/// A small correction is slow, and a thumb is never quite still up and down.
@Test func aSlowTremblingThumbGetsAllTheWay() {
  var thumb = touched
  for step in 1...160 {
    thumb.move(x: 300 + Double(step) / 4, y: 600 + (step.isMultiple(of: 2) ? 0.3 : -0.3), at: Double(step) / 120)
  }
  let input = thumb.input()
  #expect(!input.jump && abs(input.moved! - 40 * Thumb.metres) < 0.001)
}

/// The end of a flick comes after the jump has begun, and does not turn `homing` off.
@Test func aTremblingThumbDoesNotTakeOverFromHoming() {
  func aside(_ moved: Double) -> Double {
    var track = Track(seed: 1, weather: .clear)
    track.winds = track.winds.map { _ in 5 }
    var game = Game(track: track, changes: [.homing], levels: [.homing: 3])
    while track.platforms[0].end - game.car.z > 1 { game.advance(by: 1.0 / 120, input: Input(moved: 0)) }
    game.advance(by: 1.0 / 120, input: Input(jump: true, moved: 0))
    game.advance(by: 1.0 / 120, input: Input(moved: moved))
    while !game.isOnPlatform, game.tally.falls == 0 { game.advance(by: 1.0 / 120, input: Input(moved: 0)) }
    return game.car.x
  }
  #expect(abs(aside(0.05) - aside(0)) < 0.1)
  // Meant, and against the wind.
  #expect(aside(-1.5) < aside(0) - 0.3)
}

@Test func aSlowThumbOrOneToTheSideDoesNotJump() {
  var slow = touched
  for step in 1...60 { slow.move(x: 300, y: 600 - Double(step), at: Double(step) / 60) }
  #expect(!slow.input().jump)
  var aside = touched
  for step in 1...10 { aside.move(x: 300 + Double(step) * 9, y: 600 - Double(step) * 5, at: Double(step) / 100) }
  // A lift is no jump either.
  aside.lift()
  let input = aside.input()
  #expect(!input.jump && !input.glide && abs(input.moved! - 90 * Thumb.metres) < 0.001)
}

/// It gets there quickly, and stays there with nothing more from the thumb.
@Test func theCarStaysWhereTheThumbPutIt() {
  var game = Game(track: Track(seed: 1))
  game.advance(by: 0.3, input: Input(moved: 0))
  game.advance(by: 0.5, input: Input(moved: 2))
  #expect(abs(game.car.x - 2) < 0.15)
  game.advance(by: 0.5, input: Input(moved: 0))
  #expect(abs(game.car.x - 2) < 0.05)
  // Far too much is not a debt that has to be dragged back.
  game.advance(by: 1.0 / 120, input: Input(moved: 1000))
  #expect(game.aim - game.car.x <= Feel.mostAhead)
}

/// The wind pushes a still thumb as far as it pushes a car that nobody steers, and the car stays where it was pushed to.
@Test func theWindPushesInTheAir() {
  func landing(_ moved: Double?) -> Double {
    var track = Track(seed: 1, weather: .clear)
    track.winds = track.winds.map { _ in 3 }
    var game = Game(track: track)
    while track.platforms[0].end - game.car.z > 1 { game.advance(by: 1.0 / 120, input: Input(moved: moved)) }
    game.advance(by: 1.0 / 120, input: Input(jump: true, moved: moved))
    while !game.isOnPlatform { game.advance(by: 1.0 / 120, input: Input(moved: moved)) }
    return game.car.x
  }
  #expect(landing(0) > 1)
  #expect(abs(landing(0) - landing(nil)) < 0.3)
}

/// Held in the air, the car glides and does not use its second jump.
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

/// Against the wind the thumb is beside the road when the car lands on it.
@Test(arguments: [-1.0, 1]) func aLandingKeepsTheCarOnTheRoad(side: Double) {
  let far = Box(centre: [0, -0.5, 60], size: [5, 1, 80])
  var game = Game(track: Track(platforms: [Box(centre: [0, -0.5, 0], size: [5, 1, 20]), far], length: 200))
  var hasJumped = false
  while !game.isOnPlatform || !hasJumped || game.car.z < 90 {
    let jumps = !hasJumped && game.car.z > 8
    // The thumb goes 2.4 metres aside in the air, and a little more after it saw that the car would land.
    let moved = hasJumped && !game.isOnPlatform ? side * 0.05 : 0
    game.advance(by: 1.0 / 60, input: Input(jump: jumps, moved: moved))
    if jumps { hasJumped = true }
    guard game.tally.falls == 0 else { break }
  }
  #expect(game.tally.falls == 0 && abs(game.car.x) < 2.5)
}

@Test func betterSteeringHoldsAgainstTheWind() {
  let track = Track(seed: 3, weather: .windy)
  let plain = Game(track: track)
  let better = Game(track: track, changes: [.steering], levels: [.steering: 3])
  #expect(abs(better.push) < abs(plain.push) && better.wind == plain.wind)
}
