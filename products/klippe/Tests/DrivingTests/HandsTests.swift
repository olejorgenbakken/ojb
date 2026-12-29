import Foundation
import Testing

@testable import Driving

private let left = (x: 100.0, y: 300.0), right = (x: 700.0, y: 300.0)

extension Hands {
  fileprivate mutating func touch(_ finger: Int, _ at: (x: Double, y: Double), at time: Double = 0) {
    touch(finger, x: at.x, y: at.y, width: 800, at: time)
  }

  fileprivate mutating func move(_ finger: Int, _ at: (x: Double, y: Double), by x: Double, up: Double = 0, at time: Double) {
    move(finger, x: at.x + x, y: at.y - up, width: 800, at: time)
  }
}

@Test(arguments: [(left, right), (right, left)])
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
  hands.lift(2)
  #expect(hands.input() == Input(moved: 0))
}

/// The thumb that steers is lifted now and then, to begin again from the middle.
@Test func theOtherThumbJumpsAlsoWhenNothingSteers() {
  var hands = Hands()
  hands.touch(1, right)
  hands.lift(1)
  hands.touch(2, left, at: 1)
  #expect(hands.input() == Input(jump: true, glide: true, moved: 0))
  hands.touch(3, right, at: 2)
  hands.move(3, right, by: -20, at: 2.1)
  #expect(hands.input().moved! < -0.9)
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
    hands.lift(1)
    #expect(!hands.input().glide)
  }
}

@Test func withOneThumbAnotherDoesNothing() {
  var hands = Hands(controls: .oneThumb)
  hands.touch(1, right)
  hands.touch(2, left)
  hands.lift(2)
  #expect(hands.input() == Input(glide: true, moved: 0))
  // It can go on from the other side.
  hands.lift(1)
  hands.touch(3, left, at: 1)
  hands.move(3, left, by: 20, at: 1.1)
  #expect(hands.input().moved! > 0.9)
}

@Test func theGameWaitsForTheFingersItIsDrivenWith() {
  var two = Hands()
  two.touch(1, right)
  two.wait()
  #expect(two.isWaiting)
  two.touch(2, left, at: 1)
  #expect(two.isWaiting)
  two.touch(3, right, at: 2)
  #expect(!two.isWaiting)
  // To get ready is no jump, and the same side steers as before.
  #expect(two.input() == Input(glide: true, moved: 0))
  two.move(3, right, by: 20, at: 2.1)
  #expect(two.input().moved! > 0.9)

  // One that is lifted again is not there.
  two.wait()
  two.touch(4, left, at: 3)
  two.lift(4)
  two.touch(5, right, at: 4)
  #expect(two.isWaiting)

  var one = Hands(controls: .oneThumb)
  one.wait()
  one.touch(1, left)
  #expect(!one.isWaiting && !one.input().jump)
}

/// When the phone is turned the fingers may stay on it. They count when they move, and that does not steer.
@Test func fingersThatNeverLeftAreFoundAgain() {
  var hands = Hands()
  hands.touch(1, left)
  hands.touch(2, right)
  _ = hands.input()
  hands.wait()
  hands.move(1, left, by: 1, at: 1)
  hands.move(1, left, by: 90, at: 1.5)
  #expect(hands.isWaiting)
  hands.move(2, right, by: 1, at: 2)
  #expect(!hands.isWaiting && hands.input() == Input(glide: true, moved: 0))
}

@Test func theSettingsAreKept() throws {
  let name = "klippe-\(UUID().uuidString)"
  let store = try #require(UserDefaults(suiteName: name))
  defer { store.removePersistentDomain(forName: name) }
  #expect(PlayerSettings(from: store) == PlayerSettings() && PlayerSettings().controls == .twoThumbs && PlayerSettings().volume == 1)
  #expect(PlayerSettings().hasHaptics)
  var changed = PlayerSettings()
  (changed.controls, changed.volume, changed.hasHaptics, changed.isEdged) = (.oneThumb, 0, false, true)
  changed.save(to: store)
  #expect(PlayerSettings(from: store) == changed)
  // From a version that had others.
  store.set("feet", forKey: "controls")
  #expect(PlayerSettings(from: store).controls == .twoThumbs)
}
