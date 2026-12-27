import Foundation

/// What to do in one session. Exercises beside each other in `together` share their rest.
nonisolated struct Plan: Codable, Hashable, Sendable {
  struct Part: Codable, Hashable, Sendable {
    var id: String, sets: Int
    /// Parts with the same letter are done in turn.
    var together: String?
    var way: Way?
  }
  var name: String, parts: [Part]
}

/// Five sessions of about an hour, chest and arms most, everything else enough to keep.
/// They follow each other and not the calendar, so one that is missed is simply the next.
///
/// Every goal has five, so the next is the same number whichever is chosen.
nonisolated enum Program {
  static func plans(for aim: Aim) -> [Plan] {
    let plans =
      switch aim.goal {
      case .size: size
      case .strength: strength
      case .power: power
      }
    guard aim.stretches else { return plans }
    return zip(plans, stretches).map { plan, ids in
      var plan = plan
      // Two minutes for each side, in turn.
      plan.parts += ids.map { .init(id: $0, sets: 4, way: .stretch) }
      return plan
    }
  }

  /// Each area gets four to six minutes a week for each side. The most that helps is about ten, and
  /// four in one session (10.1007/s40279-024-02143-9), so this is half of it and not all.
  private static let stretches = [
    ["doorway-pectoral-stretch", "kneeling-hip-flexor"],
    ["leg-up-hamstring-stretch", "standing-gastrocnemius-calf-stretch"],
    ["doorway-pectoral-stretch", "kneeling-hip-flexor"],
    ["leg-up-hamstring-stretch", "standing-gastrocnemius-calf-stretch"],
    ["leg-up-hamstring-stretch", "kneeling-hip-flexor"],
  ]

  /// The heavy exercises come first and twice a week, at over 80 % (the ACSM position stand of
  /// 2026). Two sets a week do most, and after five more do little (10.1007/s40279-025-02344-w).
  /// Bench press has more, since chest and arms are what matters most here.
  private static let strength = [
    Plan(
      name: "Bench and arms",
      parts: [
        .init(id: "barbell-bench-press", sets: 4, way: .heavy),
        .init(id: "dumbbell-incline-bench-press", sets: 3),
        .init(id: "dumbbell-curl", sets: 3, together: "A"),
        .init(id: "cable-rope-pushdown", sets: 3, together: "A"),
        .init(id: "dumbbell-lateral-raise", sets: 3),
      ]),
    Plan(
      name: "Squat and deadlift",
      parts: [
        .init(id: "barbell-squat", sets: 3, way: .heavy),
        .init(id: "barbell-deadlift", sets: 2, way: .heavy),
        .init(id: "machine-leg-extension", sets: 2, together: "A"),
        .init(id: "seated-leg-curl", sets: 2, together: "A"),
        .init(id: "machine-seated-calf-raise", sets: 3, together: "B"),
        .init(id: "kneeling-cable-crunch", sets: 3, together: "B"),
      ]),
    Plan(
      name: "Back and arms",
      parts: [
        .init(id: "lat-pulldown", sets: 4),
        .init(id: "machine-seated-cable-row", sets: 4),
        .init(id: "butterfly-reverse", sets: 3, together: "A"),
        .init(id: "dumbbell-lateral-raise", sets: 3, together: "A"),
        .init(id: "dumbbell-hammer-curl", sets: 4, together: "B"),
        .init(id: "cable-rope-overhead-triceps-extension", sets: 4, together: "B"),
      ]),
    Plan(
      name: "Bench and arms",
      parts: [
        .init(id: "barbell-bench-press", sets: 4, way: .heavy),
        .init(id: "incline-machine-chest-press", sets: 3),
        .init(id: "ez-bar-preacher-curl", sets: 3, together: "A"),
        .init(id: "ez-bar-skullcrusher", sets: 3, together: "A"),
        .init(id: "machine-pec-fly", sets: 3),
      ]),
    Plan(
      name: "Squat and deadlift",
      parts: [
        .init(id: "barbell-squat", sets: 3, way: .heavy),
        .init(id: "barbell-deadlift", sets: 2, way: .heavy),
        .init(id: "neutral-grip-lat-pulldown", sets: 3),
        .init(id: "lying-leg-curl", sets: 2, together: "A"),
        .init(id: "calf-press-on-the-leg-press-machine", sets: 3, together: "A"),
        .init(id: "kneeling-cable-crunch", sets: 3),
      ]),
  ]

  /// Each of the two is fast on one day and heavy on another: light and fast makes power, at 30 to
  /// 70 % and no more than 24 repetitions in a session (the ACSM position stand of 2026), and
  /// strength is what there is to be fast with.
  private static let power = [
    Plan(
      name: "Fast bench and arms",
      parts: [
        .init(id: "barbell-bench-press", sets: 5, way: .fast),
        .init(id: "dumbbell-incline-bench-press", sets: 3),
        .init(id: "dumbbell-curl", sets: 3, together: "A"),
        .init(id: "cable-rope-pushdown", sets: 3, together: "A"),
        .init(id: "dumbbell-lateral-raise", sets: 3, together: "B"),
        .init(id: "cable-pec-fly", sets: 3, together: "B"),
      ]),
    Plan(
      name: "Fast squat",
      parts: [
        .init(id: "barbell-squat", sets: 5, way: .fast),
        .init(id: "barbell-romanian-deadlift", sets: 3),
        .init(id: "machine-leg-extension", sets: 3, together: "A"),
        .init(id: "seated-leg-curl", sets: 3, together: "A"),
        .init(id: "machine-seated-calf-raise", sets: 3, together: "B"),
        .init(id: "kneeling-cable-crunch", sets: 3, together: "B"),
      ]),
    size[2],
    Plan(
      name: "Heavy bench and arms",
      parts: [
        .init(id: "barbell-bench-press", sets: 4, way: .heavy),
        .init(id: "incline-machine-chest-press", sets: 3),
        .init(id: "ez-bar-preacher-curl", sets: 4, together: "A"),
        .init(id: "ez-bar-skullcrusher", sets: 4, together: "A"),
        .init(id: "kneeling-cable-crunch", sets: 3),
      ]),
    Plan(
      name: "Heavy squat and back",
      parts: [
        .init(id: "barbell-squat", sets: 3, way: .heavy),
        .init(id: "barbell-bent-over-row", sets: 3),
        .init(id: "neutral-grip-lat-pulldown", sets: 3),
        .init(id: "lying-leg-curl", sets: 3, together: "A"),
        .init(id: "calf-press-on-the-leg-press-machine", sets: 3, together: "A"),
      ]),
  ]

  private static let size = [
    Plan(
      name: "Chest and arms",
      parts: [
        .init(id: "barbell-bench-press", sets: 4),
        .init(id: "dumbbell-incline-bench-press", sets: 3),
        .init(id: "dumbbell-curl", sets: 3, together: "A"),
        .init(id: "cable-rope-pushdown", sets: 3, together: "A"),
        .init(id: "dumbbell-lateral-raise", sets: 3, together: "B"),
        .init(id: "cable-pec-fly", sets: 3, together: "B"),
      ]),
    Plan(
      name: "Legs",
      parts: [
        .init(id: "barbell-squat", sets: 4),
        .init(id: "barbell-romanian-deadlift", sets: 3),
        .init(id: "machine-leg-extension", sets: 3, together: "A"),
        .init(id: "seated-leg-curl", sets: 3, together: "A"),
        .init(id: "machine-seated-calf-raise", sets: 3, together: "B"),
        .init(id: "kneeling-cable-crunch", sets: 3, together: "B"),
      ]),
    Plan(
      name: "Back and arms",
      parts: [
        .init(id: "lat-pulldown", sets: 4),
        .init(id: "machine-seated-cable-row", sets: 4),
        .init(id: "butterfly-reverse", sets: 3, together: "A"),
        .init(id: "dumbbell-lateral-raise", sets: 3, together: "A"),
        .init(id: "dumbbell-hammer-curl", sets: 4, together: "B"),
        .init(id: "cable-rope-overhead-triceps-extension", sets: 4, together: "B"),
      ]),
    Plan(
      name: "Chest and arms",
      parts: [
        .init(id: "dumbbell-bench-press", sets: 4),
        .init(id: "incline-machine-chest-press", sets: 3),
        .init(id: "machine-pec-fly", sets: 3),
        .init(id: "ez-bar-preacher-curl", sets: 4, together: "A"),
        .init(id: "ez-bar-skullcrusher", sets: 4, together: "A"),
        .init(id: "dumbbell-lateral-raise", sets: 3, together: "B"),
        .init(id: "kneeling-cable-crunch", sets: 3, together: "B"),
      ]),
    Plan(
      name: "Legs and back",
      parts: [
        .init(id: "machine-leg-press", sets: 4),
        .init(id: "barbell-bent-over-row", sets: 3),
        .init(id: "neutral-grip-lat-pulldown", sets: 3),
        .init(id: "barbell-hip-thrust", sets: 3),
        .init(id: "lying-leg-curl", sets: 3, together: "A"),
        .init(id: "calf-press-on-the-leg-press-machine", sets: 3, together: "A"),
      ]),
  ]
}
