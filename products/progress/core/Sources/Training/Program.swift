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
    return aim.stretches ? stretched(plans) : plans
  }

  /// The usual week, and the others there are to choose from when something else comes first. The
  /// first two sessions and the last hold what the goal is about, so they are always there.
  static func weeks(for aim: Aim) -> [[Plan]] {
    if aim.areas == Aim.usual { return [plans(for: aim)] }
    // Another session is there for the muscles it is about, and only when one of them comes first.
    func open(_ others: KeyValuePairs<Plan, Set<Area>>) -> [Plan] {
      others.filter { aim.areas.isEmpty || !aim.areas.isDisjoint(with: $0.value) }.map(\.key)
    }
    let backs = open([backAndShoulders: [.back, .shoulders], backAndCore: [.back, .abs]])
    let weeks: [[Plan]] =
      switch aim.goal {
      case .size:
        ([size[2]] + backs).flatMap { back in
          ([size[3]]
            + open([
              legs: Area.legs, legsAndChest: Area.legs, legsAndShoulders: Area.legs,
              backAndChest: [.back, .chest], shouldersAndArms: [.shoulders, .biceps, .triceps],
              chestAndCore: [.chest, .abs],
            ])).map { [size[0], size[1], back, $0, size[4]] }
        }
      case .strength, .power:
        ([size[2]] + backs
          + open([legsAndBack: Area.legs, shouldersAndArms: [.shoulders, .biceps, .triceps]])).map {
            let usual = aim.goal == .strength ? strength : power
            return [usual[0], usual[1], $0, usual[3], usual[4]]
          }
      }
    return aim.stretches ? weeks.map(stretched) : weeks
  }
  private static func stretched(_ plans: [Plan]) -> [Plan] {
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

  private static let legs = Plan(
    name: "Legs",
    parts: [
      .init(id: "machine-hack-squat", sets: 4),
      .init(id: "machine-hip-abduction", sets: 3),
      .init(id: "machine-leg-extension", sets: 4, together: "A"),
      .init(id: "seated-leg-curl", sets: 4, together: "A"),
      .init(id: "machine-seated-calf-raise", sets: 4, together: "B"),
      .init(id: "kneeling-cable-crunch", sets: 3, together: "B"),
    ])
  private static let legsAndBack = Plan(
    name: "Legs and back",
    parts: [
      .init(id: "machine-hack-squat", sets: 4),
      .init(id: "lat-pulldown", sets: 4),
      .init(id: "machine-hip-abduction", sets: 3),
      .init(id: "machine-leg-extension", sets: 3, together: "A"),
      .init(id: "seated-leg-curl", sets: 3, together: "A"),
      .init(id: "machine-seated-calf-raise", sets: 3, together: "B"),
      .init(id: "dumbbell-hammer-curl", sets: 3, together: "B"),
    ])
  private static let legsAndChest = Plan(
    name: "Legs and chest",
    parts: [
      .init(id: "machine-hack-squat", sets: 4),
      .init(id: "dumbbell-bench-press", sets: 4),
      .init(id: "machine-leg-extension", sets: 3, together: "A"),
      .init(id: "seated-leg-curl", sets: 3, together: "A"),
      .init(id: "machine-pec-fly", sets: 3),
      .init(id: "machine-seated-calf-raise", sets: 3, together: "B"),
      .init(id: "ez-bar-preacher-curl", sets: 3, together: "B"),
    ])
  private static let legsAndShoulders = Plan(
    name: "Legs and shoulders",
    parts: [
      .init(id: "machine-hack-squat", sets: 4),
      .init(id: "leverage-shoulder-press", sets: 4),
      .init(id: "machine-leg-extension", sets: 3, together: "A"),
      .init(id: "seated-leg-curl", sets: 3, together: "A"),
      .init(id: "butterfly-reverse", sets: 3, together: "B"),
      .init(id: "dumbbell-lateral-raise", sets: 3, together: "B"),
      .init(id: "machine-seated-calf-raise", sets: 3, together: "C"),
      .init(id: "ez-bar-preacher-curl", sets: 3, together: "C"),
    ])
  private static let backAndShoulders = Plan(
    name: "Back and shoulders",
    parts: [
      .init(id: "lat-pulldown", sets: 4),
      .init(id: "machine-seated-cable-row", sets: 4),
      .init(id: "leverage-shoulder-press", sets: 3),
      .init(id: "butterfly-reverse", sets: 3, together: "A"),
      .init(id: "dumbbell-lateral-raise", sets: 3, together: "A"),
      .init(id: "dumbbell-hammer-curl", sets: 3, together: "B"),
      .init(id: "cable-rope-overhead-triceps-extension", sets: 3, together: "B"),
    ])
  private static let backAndCore = Plan(
    name: "Back and core",
    parts: [
      .init(id: "lat-pulldown", sets: 4),
      .init(id: "machine-seated-cable-row", sets: 4),
      .init(id: "machine-crunch", sets: 4, together: "A"),
      .init(id: "dumbbell-lateral-raise", sets: 4, together: "A"),
      .init(id: "dumbbell-hammer-curl", sets: 3, together: "B"),
      .init(id: "cable-rope-overhead-triceps-extension", sets: 3, together: "B"),
    ])
  private static let backAndChest = Plan(
    name: "Back and chest",
    parts: [
      .init(id: "neutral-grip-lat-pulldown", sets: 4),
      .init(id: "dumbbell-bench-press", sets: 4),
      .init(id: "machine-seated-cable-row", sets: 3),
      .init(id: "machine-pec-fly", sets: 3),
      .init(id: "ez-bar-preacher-curl", sets: 3, together: "A"),
      .init(id: "ez-bar-skullcrusher", sets: 3, together: "A"),
      .init(id: "kneeling-cable-crunch", sets: 3),
    ])
  private static let shouldersAndArms = Plan(
    name: "Shoulders and arms",
    parts: [
      .init(id: "leverage-shoulder-press", sets: 4),
      .init(id: "machine-pec-fly", sets: 3),
      .init(id: "dumbbell-lateral-raise", sets: 4, together: "A"),
      .init(id: "butterfly-reverse", sets: 4, together: "A"),
      .init(id: "ez-bar-preacher-curl", sets: 4, together: "B"),
      .init(id: "ez-bar-skullcrusher", sets: 4, together: "B"),
      .init(id: "kneeling-cable-crunch", sets: 3),
    ])
  private static let chestAndCore = Plan(
    name: "Chest and core",
    parts: [
      .init(id: "dumbbell-bench-press", sets: 4),
      .init(id: "incline-machine-chest-press", sets: 3),
      .init(id: "machine-crunch", sets: 4, together: "A"),
      .init(id: "dumbbell-lateral-raise", sets: 4, together: "A"),
      .init(id: "ez-bar-preacher-curl", sets: 3, together: "B"),
      .init(id: "ez-bar-skullcrusher", sets: 3, together: "B"),
      .init(id: "kneeling-cable-crunch", sets: 3),
    ])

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
