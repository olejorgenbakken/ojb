import Foundation

/// What moves on the pages after a touch, from the seconds since it. Past the end of each it stands still, so a view that is given
/// `.infinity` is drawn as it is without movement.
public enum Moves {
  /// How far away what was pushed is, from -1 to 1 and at rest again.
  private static func swing(_ time: Double, pace: Double, rest: Double) -> Double {
    guard time > 0, time < 5 else { return 0 }
    return exp(-rest * pace * time) * sin(pace * (1 - rest * rest).squareRoot() * time)
  }

  // MARK: New offers, and a level

  /// Each sign starts so long after the one to its left.
  public static let offersApart = 0.05
  public static let offerLasts = 0.5
  /// When the new one is seen. A touch before that was meant for the old one.
  public static let offerSeen = 0.144
  private static let turns = 0.26

  /// A sign turns once about its post, and the new one is on the back. `light` runs over what is of metal, from 0 to 1.
  public static func offer(_ time: Double) -> (degrees: Double, isNew: Bool, light: Double?) {
    guard time < offerLasts else { return (0, true, nil) }
    let share = max(0, time / turns)
    guard share < 1 else { return (9.0 / 0.57 * swing(time - turns, pace: 26, rest: 0.38), true, light(time)) }
    // It still has some speed when it is around, and goes a little too far.
    let turned = share * share * (3 - 2 * share) + 0.55 * share * share * (share - 1)
    return turned < 0.5 ? (180 * turned, false, nil) : (180 * (turned - 1), true, light(time))
  }

  private static func light(_ time: Double) -> Double? {
    let share = (time - turns / 2) / 0.29
    return share > 0 && share < 1 ? share : nil
  }

  // MARK: What a tool does

  public static let weldLasts = 0.62
  /// When what is lost is gone into the other, which is there from then on.
  public static let weldHits = 0.3

  /// What is lost goes into the other: how much of the way is done, and how far up it is, in points. It is slow at first, since it is
  /// let go and not thrown.
  public static func weld(_ time: Double) -> (share: Double, up: Double) {
    let share = pow(max(0, min(1, time / weldHits)), 2)
    return (share, 46 * 4 * share * (1 - share))
  }

  /// The other gives way when it is hit, and is as large as before when it rests.
  public static func hit(_ time: Double) -> Double { 1 + 0.26 * max(-0.3, swing(time - weldHits, pace: 26, rest: 0.4)) }

  // MARK: Who paid

  /// The signs beside the nut that counts come one after the other, and are away before it falls.
  public static let paidApart = 0.09
  public static let paidLasts = 1.1

  /// How far a sign is turned away from the eye, in degrees. At 90 it cannot be seen. 0 is when the count begins.
  public static func paid(_ time: Double) -> Double {
    guard time > 0, time < paidLasts else { return 90 }
    let away = max(0, (time - paidLasts + 0.16) / 0.16)
    guard away == 0 else { return 90 * away * away }
    let share = min(1, time / 0.16)
    return 90 * (1 - share) * (1 - share) - 14 * swing(time - 0.16, pace: 26, rest: 0.38)
  }

  // MARK: A sign by a track

  public static let tapLasts = 0.6

  /// Down, and then two taps into the ground. How far up it is, in points, and how far it leans.
  public static func tap(_ time: Double) -> (up: Double, degrees: Double) {
    func fall(_ from: Double, _ lasts: Double) -> Double { pow(max(0, min(1, (time - from) / lasts)), 2) }
    return (26 * (1 - fall(0, 0.09)) + 7 * (1 - fall(0.09, 0.03)) + 7 * (1 - fall(0.2, 0.03)), 6.2 * swing(time - 0.23, pace: 24, rest: 0.22))
  }

  // MARK: Nuts

  /// How much of the count is done, fast at first.
  public static func count(_ time: Double, of seconds: Double) -> Double {
    time < seconds ? 1 - pow(1 - max(0, time) / seconds, 2) : 1
  }

  /// How far the nut turns when there are more or fewer, in degrees and to the right for more, and how long it takes. It ends as it
  /// began, since it has six sides.
  public static func nuts(from old: Int, to new: Int) -> (degrees: Double, seconds: Double) {
    guard old != new else { return (0, 0) }
    let count = Double(abs(new - old))
    return ((new > old ? 1 : -1) * min(360, max(180, (26 * count / 60).rounded() * 60)), min(0.4, 0.25 + 0.01 * count))
  }

  public static let stuckLasts = 0.5
  /// There are too few, and it does not turn. In degrees.
  public static func stuck(_ time: Double) -> Double { 20 * swing(time, pace: 48, rest: 0.15) }
}
