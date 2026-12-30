/// How a muscle is seen up close: from which side, around which point, and how much around it.
struct Focus {
  var middle: V3, size: Float, turn: Float
  /// Of a part, or of one side of it, as in "right deltoids". They are measured on the left side.
  static func on(_ part: String) -> Focus? {
    if let focus = all[part] { return focus }
    guard let side = ["left ", "right "].first(where: part.hasPrefix),
      var focus = all[String(part.dropFirst(side.count))]
    else { return nil }
    if side == "right " { (focus.middle.x, focus.turn) = (-focus.middle.x, -focus.turn) }
    return focus
  }
  static let all: [String: Focus] = [
    "chest": Focus(middle: V3(0, 5, 0), size: 2.9, turn: 0.25),
    "deltoids": Focus(middle: V3(0.3, 5.6, 0), size: 3.2, turn: 0.5),
    "biceps": Focus(middle: V3(2.2, 4, 0), size: 2.1, turn: 0.5),
    "triceps": Focus(middle: V3(2.3, 4.7, 0), size: 2.2, turn: 2.5),
    "forearm": Focus(middle: V3(2.75, 2.3, 0), size: 2.2, turn: 0.5),
    "upper-back": Focus(middle: V3(0, 4.1, 0), size: 3.4, turn: 2.8),
    "trapezius": Focus(middle: V3(0, 5.4, 0), size: 2.9, turn: 2.8),
    "lower-back": Focus(middle: V3(0, 2, 0), size: 2.3, turn: 2.8),
    "abs": Focus(middle: V3(0, 2.1, 0), size: 2.7, turn: 0.3),
    "obliques": Focus(middle: V3(0.3, 2.65, 0), size: 2.6, turn: 0.8),
    "quadriceps": Focus(middle: V3(0, -1.2, 0), size: 3.2, turn: 0.35),
    "hamstring": Focus(middle: V3(0, -1.5, 0), size: 3, turn: 2.8),
    "gluteal": Focus(middle: V3(0, 0.6, 0), size: 2.6, turn: 2.7),
    "calves": Focus(middle: V3(0, -5, 0), size: 3, turn: 2.8),
    "tibialis": Focus(middle: V3(0, -5, 0), size: 3, turn: 0.35),
    "neck": Focus(middle: V3(0, 6.6, 0), size: 2.4, turn: 0.4),
    "adductors": Focus(middle: V3(0, -0.6, 0), size: 2.6, turn: 0.15),
    "knees": Focus(middle: V3(1.5, -3, 0), size: 1.8, turn: 0.4),
  ]
}
