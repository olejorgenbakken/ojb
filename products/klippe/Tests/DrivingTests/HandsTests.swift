import Foundation
import Testing

@testable import Driving

private let left = (x: 100.0, y: 300.0), right = (x: 700.0, y: 300.0)

extension Hands {
  fileprivate mutating func touch(_ finger: Int, _ at: (x: Double, y: Double), at time: Double = 0) {
    touch(finger, x: at.x, y: at.y, at: time)
  }

  fileprivate mutating func move(_ finger: Int, _ at: (x: Double, y: Double), by x: Double, up: Double = 0, at time: Double) {
    move(finger, x: at.x + x, y: at.y - up, at: time)
  }
}

/// Wherever they are, also beside each other.
@Test(arguments: [(left, right), (right, left), (left, (x: 160.0, y: 340.0)), (right, (x: 640.0, y: 100.0))])
func theFirstThumbSteersAndTheOtherJumps(first: (x: Double, y: Double), other: (x: Double, y: Double)) {
  var hands = Hands()
  hands.touch(1, first)
  #expect(hands.input() == Input(moved: 0))
  hands.touch(2, other, at: 1)
  #expect(hands.input() == Input(jump: true, glide: true, moved: 0))
  // Held it glides, and does not jump again or steer.
  hands.move(2, other, by: 80, at: 1.1)
  hands.move(1, first, by: 40, at: 1.2)
  let held = hands.input()
  #expect(!held.jump && held.glide && abs(held.moved! - 40 * Thumb.metres) < 0.001)
  hands.lift(2, at: 9)
  #expect(hands.input() == Input(moved: 0))
}

/// The thumb that steers is lifted now and then, to begin again from the middle or on the other side.
@Test func theThumbThatSteersCanBeginAgainAnywhere() {
  var hands = Hands()
  hands.touch(1, right)
  hands.touch(2, left, at: 1)
  _ = hands.input()
  hands.lift(1, at: 2)
  hands.touch(3, (150, 300), at: 2.1)
  hands.move(3, (150, 300), by: 20, at: 2.2)
  // The other one still holds it in the air, and no jump came.
  let held = hands.input()
  #expect(!held.jump && held.glide && held.moved! > 0.9)
}

/// The one that is left steers when it moves, and goes on gliding.
@Test func theOtherThumbSteersWhenTheFirstIsLifted() {
  var hands = Hands()
  hands.touch(1, right)
  hands.touch(2, left, at: 1)
  hands.lift(1, at: 2)
  _ = hands.input()
  hands.move(2, left, by: 12, at: 2.1)
  hands.move(2, left, by: 32, at: 2.2)
  #expect(hands.input() == Input(glide: true, moved: 20 * Thumb.metres))
}

@Test func aFlickJumpsWithBothControls() {
  for controls in PlayerSettings.Controls.allCases {
    var hands = Hands(controls: controls)
    hands.touch(1, right)
    // With two thumbs it only glides after a flick.
    #expect(hands.input().glide == (controls == .oneThumb))
    hands.move(1, right, by: 2, up: 20, at: 0.03)
    #expect(hands.input() == Input(jump: true, glide: true, moved: 0))
    #expect(hands.input() == Input(glide: true, moved: 0))
    hands.lift(1, at: 9)
    #expect(!hands.input().glide)
  }
}

@Test func withOneThumbAnotherDoesNothing() {
  var hands = Hands(controls: .oneThumb)
  hands.touch(1, right)
  hands.touch(2, left)
  hands.lift(2, at: 9)
  #expect(hands.input() == Input(glide: true, moved: 0))
  // It can go on from the other side.
  hands.lift(1, at: 9)
  hands.touch(3, left, at: 1)
  hands.move(3, left, by: 20, at: 1.1)
  #expect(hands.input().moved! > 0.9)
}

@Test func theGameWaitsForTheFingersItIsDrivenWith() {
  var two = Hands()
  two.wait()
  two.touch(2, left, at: 1)
  #expect(two.isWaiting)
  two.touch(3, (160, 300), at: 2)
  #expect(!two.isWaiting)
  // To get ready is no jump, and the first one steers.
  #expect(two.input() == Input(glide: true, moved: 0))
  two.move(2, left, by: 20, at: 2.1)
  #expect(two.input().moved! > 0.9)

  // One that is lifted again is not there.
  two.wait()
  two.lift(2, at: 2.5)
  two.touch(4, left, at: 3)
  two.lift(4, at: 9)
  two.touch(5, right, at: 4)
  #expect(two.isWaiting)

  var one = Hands(controls: .oneThumb)
  one.wait()
  one.touch(1, left)
  #expect(!one.isWaiting && !one.input().jump)
}

/// When the phone is turned the fingers may stay on it. They count when they move, and that does not steer. The same one steers as
/// before, whichever moves first.
@Test(arguments: [[1, 2], [2, 1]]) func fingersThatNeverLeftAreFoundAgain(order: [Int]) {
  var hands = Hands()
  hands.touch(1, left)
  hands.touch(2, right)
  _ = hands.input()
  hands.wait()
  func place(_ finger: Int) -> (x: Double, y: Double) { finger == 1 ? left : right }
  hands.move(order[0], place(order[0]), by: 1, at: 1)
  hands.move(order[0], place(order[0]), by: 90, at: 1.5)
  #expect(hands.isWaiting)
  hands.move(order[1], place(order[1]), by: 1, at: 2)
  #expect(!hands.isWaiting && hands.input() == Input(glide: true, moved: 0))
  hands.move(1, left, by: 120, at: 2.5)
  #expect(abs(hands.input().moved!) > 1)
  hands.move(2, right, by: 200, at: 2.6)
  #expect(hands.input().moved == 0)
}

/// Someone may jump before they have steered, or while the thumb that steers is lifted.
@Test func aTapAloneIsAJump() {
  var hands = Hands()
  hands.touch(1, right)
  hands.lift(1, at: 0.1)
  #expect(hands.input() == Input(jump: true, moved: 0))
  hands.touch(2, left, at: 1)
  hands.move(2, left, by: 40, at: 1.2)
  #expect(hands.input() == Input(moved: 40 * Thumb.metres))
  hands.touch(3, right, at: 2)
  #expect(hands.input() == Input(jump: true, glide: true, moved: 0))
}

/// The left thumb comes down before the tap of the right one is over.
@Test func theThumbThatMovesSteersWhenTheFirstWasATap() {
  var hands = Hands()
  hands.touch(1, right)
  hands.touch(2, left, at: 0.05)
  hands.lift(1, at: 0.1)
  #expect(hands.input() == Input(jump: true, glide: true, moved: 0))
  hands.move(2, left, by: 12, at: 0.5)
  hands.move(2, left, by: 52, at: 0.7)
  #expect(hands.input().moved == 40 * Thumb.metres)
}

@Test func aThumbThatRestsOrFlicksDoesNotJumpWhenItIsLifted() {
  var hands = Hands()
  hands.touch(1, right)
  hands.lift(1, at: 1)
  #expect(!hands.input().jump)
  hands.touch(1, right, at: 2)
  hands.move(1, right, by: 0, up: 20, at: 2.05)
  #expect(hands.input().jump)
  hands.lift(1, at: 2.1)
  #expect(!hands.input().jump)
}

/// Both were lifted, so none of them is the one that steered. The first of them does.
@Test func twoNewThumbsEndTheWait() {
  var hands = Hands()
  hands.touch(1, right)
  hands.wait()
  hands.touch(2, (380, 300), at: 1)
  hands.touch(3, left, at: 1.1)
  #expect(!hands.isWaiting && hands.input() == Input(glide: true, moved: 0))
  hands.move(2, (380, 300), by: 20, at: 1.2)
  #expect(hands.input() == Input(glide: true, moved: 20 * Thumb.metres))
}

@Test func theSettingsAreKept() throws {
  let name = "klippe-\(UUID().uuidString)"
  let store = try #require(UserDefaults(suiteName: name))
  defer { store.removePersistentDomain(forName: name) }
  #expect(PlayerSettings(from: store) == PlayerSettings() && PlayerSettings().controls == .twoThumbs && PlayerSettings().volume == 1)
  #expect(PlayerSettings().hasHaptics)
  var changed = PlayerSettings()
  (changed.controls, changed.volume, changed.hasHaptics, changed.isEdged) = (.oneThumb, 0, false, true)
  changed.starts = 2
  changed.save(to: store)
  #expect(PlayerSettings(from: store) == changed)
  store.set(7.0, forKey: "volume")
  #expect(PlayerSettings(from: store).volume == 1)
  // From a version that had others.
  store.set("feet", forKey: "controls")
  #expect(PlayerSettings(from: store).controls == .twoThumbs)
}

/// What the other one slid before does not count, so it does not take over by itself while the first is put down again.
@Test func aThumbThatSlidWhileItHeldDoesNotTakeOver() {
  var hands = Hands()
  hands.touch(1, right)
  hands.touch(2, left, at: 1)
  hands.move(2, left, by: 40, at: 1.5)
  _ = hands.input()
  hands.lift(1, at: 2)
  hands.move(2, left, by: 40.5, at: 2.1)
  hands.touch(3, right, at: 2.15)
  hands.move(3, right, by: 100, at: 2.3)
  let input = hands.input()
  #expect(!input.jump && input.glide && abs(input.moved! - 100 * Thumb.metres) < 0.001)
}

/// It glides while the one that made the jump is held, and not for the next one.
@Test func theNextThumbDoesNotGlideByItself() {
  var hands = Hands()
  hands.touch(1, right)
  hands.touch(2, left, at: 1)
  hands.lift(1, at: 2)
  hands.move(2, left, by: 20, at: 2.1)
  #expect(hands.input().glide)
  hands.lift(2, at: 3)
  hands.touch(3, right, at: 4)
  #expect(!hands.input().glide)
}

/// The lamps at the back of the car show it, one for each side of the screen.
@Test func eachThumbIsOnItsSide() {
  var hands = Hands()
  hands.wait()
  #expect(hands.thumbs(in: 400) == (false, false))
  hands.touch(1, x: 60, y: 300, at: 0)
  #expect(hands.thumbs(in: 400) == (true, false))
  hands.touch(2, x: 340, y: 300, at: 1)
  #expect(hands.thumbs(in: 400) == (true, true))
  hands.lift(1, at: 2)
  hands.wait()
  // The one that is held through a pause is still there.
  #expect(hands.thumbs(in: 400) == (false, true))
  var one = Hands(controls: .oneThumb)
  one.wait()
  one.touch(1, x: 60, y: 300, at: 0)
  #expect(one.thumbs(in: 400) == (true, true))
}

/// The button for pause comes when no thumb has been on the screen for a while, and is gone when one is.
@Test(arguments: PlayerSettings.Controls.allCases) func thumbsThatAreLiftedAreNotResting(controls: PlayerSettings.Controls) {
  var hands = Hands(controls: controls)
  // At the start of a track none has come yet.
  #expect(hands.areResting(at: 0))
  hands.touch(1, right)
  hands.touch(2, left, at: 1)
  #expect(!hands.areResting(at: 9))
  hands.lift(1, at: 10)
  #expect(!hands.areResting(at: 19))
  hands.lift(2, at: 20)
  #expect(!hands.areResting(at: 20.4) && hands.areResting(at: 20.6))
  // One that is held when the game stops is still there.
  hands.touch(3, right, at: 21)
  hands.wait()
  #expect(!hands.areResting(at: 30))
  hands.lift(3, at: 31)
  hands.wait()
  #expect(!hands.areResting(at: 31.1) && hands.areResting(at: 32))
}

/// Only the ones that are not there are asked for, and none when the car drives.
@Test func theThumbsItWaitsForAreShown() {
  func missing(_ hands: Hands) -> [Bool] { [hands.missing(in: 400).left, hands.missing(in: 400).right] }
  var hands = Hands()
  #expect(missing(hands) == [false, false])
  hands.wait()
  #expect(missing(hands) == [true, true])
  hands.touch(1, x: 340, y: 300, at: 1)
  #expect(missing(hands) == [true, false])
  hands.touch(2, x: 60, y: 300, at: 2)
  #expect(!hands.isWaiting && missing(hands) == [false, false])
  var one = Hands(controls: .oneThumb)
  one.wait()
  #expect(missing(one) == [false, true])
}

/// A thumb that is down before the car goes steers from then, and neither it nor the other one jumps.
@Test(arguments: [PlayerSettings.Controls.twoThumbs, .oneThumb]) func aThumbFromBeforeTheStartSteers(controls: PlayerSettings.Controls) {
  var hands = Hands(controls: controls)
  hands.hold(1, x: left.x, y: left.y, at: 0)
  hands.hold(2, x: right.x, y: right.y, at: 0)
  #expect(!hands.input().jump)
  hands.move(1, left, by: 40, at: 0.1)
  #expect(abs(hands.input().moved! - 40 * Thumb.metres) < 0.001)
  hands.lift(2, at: 0.15)
  hands.lift(1, at: 0.2)
  #expect(!hands.input().jump)
  // The next one is a tap as always.
  hands.touch(3, right, at: 1)
  hands.lift(3, at: 1.1)
  #expect(hands.input().jump == (controls == .twoThumbs))
}
