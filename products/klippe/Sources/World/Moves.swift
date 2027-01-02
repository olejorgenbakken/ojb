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

  // MARK: Who paid

  /// The signs that say who paid come one after the other, and are away before the workshop comes.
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

  // MARK: Nuts

  public static let stuckLasts = 0.5
  /// There are too few, and the nut at the top shakes. In degrees.
  public static func stuck(_ time: Double) -> Double { 20 * swing(time, pace: 48, rest: 0.15) }
}
