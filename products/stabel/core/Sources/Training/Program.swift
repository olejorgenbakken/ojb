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

/// Sessions of about an hour, chest and arms most, everything else enough to keep.
/// They follow each other and not the calendar, so one that is missed is simply the next.
///
/// Five of them, or two to four when that is chosen. How the sets are spread over the week matters
/// little when there are as many (10.1080/02640414.2018.1555906), so fewer sessions train more of
/// the body each time, and each muscle still gets its two days.
nonisolated enum Program {
  static let usual = 5
  static let counts = 2...usual

  /// What the plans for power do fast.
  static let fast = Set(
    counts.flatMap { plans(for: Aim(goal: .power, days: $0)) }.flatMap(\.parts)
      .filter { $0.way == .fast }.map(\.id))

  /// The exercises that some plan uses for size, in the same order each time.
  static let known = Set(
    Goal.allCases.flatMap { goal in
      counts.flatMap { weeks(for: Aim(goal: goal, focus: [], days: $0)) }
    }.joined().flatMap(\.parts).filter { $0.way == nil }.map(\.id)
  ).sorted()

  static func plans(for aim: Aim) -> [Plan] { ended(week(for: aim), aim) }
  private static func week(for aim: Aim) -> [Plan] {
    let few = fewer[aim.days ?? usual]
    return switch aim.goal {
    case .size: few?.size ?? size
    case .strength: few?.strength ?? strength
    case .power: few?.power ?? power
    }
  }
  /// The plans as they were before an accepted plan was always stored. A goal without stored plans
  /// is from then, and somebody follows these.
  static func before(for aim: Aim) -> [Plan] {
    var plans = week(for: aim)
    let days = plans.count
    for at in plans.indices {
      for part in plans[at].parts.indices {
        let old: String? =
          switch plans[at].parts[part].id {
          case _ where aim.goal != .size: nil
          case "standing-calf-raise-machine": "machine-seated-calf-raise"
          case "cable-rope-overhead-triceps-extension" where at == 0: "cable-rope-pushdown"
          case "dumbbell-bench-press" where at == 0 && days == 2: "barbell-bench-press"
          case "seated-leg-curl" where at == days - 1 && days > 2: "lying-leg-curl"
          default: nil
          }
        if let old { plans[at].parts[part].id = old }
        // Whole body had one set less for the calves and the abs.
        if at == 0, days < 4, plans[at].parts[part].together == "B" {
          plans[at].parts[part].sets = 3
        }
      }
    }
    return ended(plans, aim)
  }

  /// The usual week, and the others there are to choose from when something else comes first. The
  /// first two sessions and the last hold what the goal is about, so they are always there.
  static func weeks(for aim: Aim) -> [[Plan]] {
    // With fewer than five, every session has something for whatever comes first.
    if aim.areas == Aim.usual || fewer[aim.days ?? usual] != nil { return [plans(for: aim)] }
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
    return weeks.map { ended($0, aim) }
  }
  /// The plans with what comes after the lifting.
  private static func ended(_ plans: [Plan], _ aim: Aim) -> [Plan] {
    var plans = plans
    if aim.balance == true {
      for index in plans.indices {
        plans[index].parts.append(.init(id: balance, sets: 2, way: .stretch))
      }
    }
    return aim.stretches ? stretched(plans) : plans
  }
  /// A minute on each leg. WHO asks for balance on three days a week or more from 65
  /// (10.1136/bjsports-2020-102955). How long is a choice.
  static let balance = "single-leg-balance-ankle-proprioception"
  private static func stretched(_ plans: [Plan]) -> [Plan] {
    let all = Set(stretches.joined()).sorted()
    // With two sessions, each of them has all four.
    return zip(plans, plans.count == 2 ? [all, all] : stretches).map { plan, ids in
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
  /// 2026). The first sets in a week do most, and from five more add little (10.1007/s40279-025-02344-w).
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
      .init(id: "standing-calf-raise-machine", sets: 4, together: "B"),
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
      .init(id: "standing-calf-raise-machine", sets: 3, together: "B"),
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
      .init(id: "standing-calf-raise-machine", sets: 3, together: "C"),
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
        .init(id: "cable-rope-overhead-triceps-extension", sets: 3, together: "A"),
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
        .init(id: "standing-calf-raise-machine", sets: 3, together: "B"),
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
        .init(id: "seated-leg-curl", sets: 3, together: "A"),
        .init(id: "calf-press-on-the-leg-press-machine", sets: 3, together: "A"),
      ]),
  ]

  /// The weeks with fewer sessions. In the ones for power, no lift is both fast and heavy on a day.
  private static let fewer: [Int: (size: [Plan], strength: [Plan], power: [Plan])] = [
    2: (sizeInTwo, strengthInTwo, powerInTwo),
    3: (sizeInThree, strengthInThree, powerInThree),
    4: (sizeInFour, strengthInFour, powerInFour),
  ]
  /// Two sessions have dumbbells, since warming up for a second heavy bar takes the time of the sets.
  private static func wholeBody(_ press: String) -> Plan {
    Plan(
      name: "Whole body",
      parts: [
        .init(id: "barbell-squat", sets: 4),
        .init(id: press, sets: 4),
        .init(id: "lat-pulldown", sets: 4),
        .init(id: "dumbbell-curl", sets: 3, together: "A"),
        .init(id: "cable-rope-overhead-triceps-extension", sets: 3, together: "A"),
        .init(id: "standing-calf-raise-machine", sets: 4, together: "B"),
        .init(id: "kneeling-cable-crunch", sets: 4, together: "B"),
      ])
  }
  private static let sizeInTwo = [
    wholeBody("dumbbell-bench-press"),
    Plan(
      name: "Whole body",
      parts: [
        .init(id: "machine-leg-press", sets: 3),
        .init(id: "barbell-romanian-deadlift", sets: 3),
        .init(id: "dumbbell-incline-bench-press", sets: 4),
        .init(id: "machine-seated-cable-row", sets: 3),
        .init(id: "ez-bar-preacher-curl", sets: 3, together: "A"),
        .init(id: "ez-bar-skullcrusher", sets: 3, together: "A"),
        .init(id: "calf-press-on-the-leg-press-machine", sets: 3, together: "B"),
        .init(id: "dumbbell-lateral-raise", sets: 3, together: "B"),
      ]),
  ]
  private static let sizeInThree = [
    wholeBody("barbell-bench-press"),
    Plan(
      name: "Whole body",
      parts: [
        .init(id: "barbell-romanian-deadlift", sets: 3),
        .init(id: "dumbbell-bench-press", sets: 4),
        .init(id: "machine-seated-cable-row", sets: 4),
        .init(id: "ez-bar-preacher-curl", sets: 3, together: "A"),
        .init(id: "ez-bar-skullcrusher", sets: 3, together: "A"),
        .init(id: "calf-press-on-the-leg-press-machine", sets: 3, together: "B"),
        .init(id: "dumbbell-lateral-raise", sets: 3, together: "B"),
      ]),
    Plan(
      name: "Whole body",
      parts: [
        .init(id: "machine-leg-press", sets: 4),
        .init(id: "incline-machine-chest-press", sets: 3),
        .init(id: "neutral-grip-lat-pulldown", sets: 4),
        .init(id: "seated-leg-curl", sets: 3, together: "C"),
        .init(id: "kneeling-cable-crunch", sets: 3, together: "C"),
        .init(id: "dumbbell-hammer-curl", sets: 3, together: "A"),
        .init(id: "cable-rope-overhead-triceps-extension", sets: 3, together: "A"),
      ]),
  ]
  private static let sizeInFour = [
    Plan(
      name: "Upper body",
      parts: [
        .init(id: "barbell-bench-press", sets: 4),
        .init(id: "lat-pulldown", sets: 4),
        .init(id: "dumbbell-incline-bench-press", sets: 3),
        .init(id: "dumbbell-curl", sets: 3, together: "A"),
        .init(id: "cable-rope-overhead-triceps-extension", sets: 3, together: "A"),
        .init(id: "dumbbell-lateral-raise", sets: 3, together: "B"),
        .init(id: "butterfly-reverse", sets: 3, together: "B"),
      ]),
    Plan(
      name: "Legs and core",
      parts: [
        .init(id: "barbell-squat", sets: 4),
        .init(id: "barbell-romanian-deadlift", sets: 3),
        .init(id: "machine-leg-extension", sets: 3, together: "A"),
        .init(id: "seated-leg-curl", sets: 3, together: "A"),
        .init(id: "standing-calf-raise-machine", sets: 3, together: "B"),
        .init(id: "kneeling-cable-crunch", sets: 3, together: "B"),
      ]),
    Plan(
      name: "Upper body",
      parts: [
        .init(id: "dumbbell-bench-press", sets: 4),
        .init(id: "machine-seated-cable-row", sets: 4),
        .init(id: "machine-pec-fly", sets: 3),
        .init(id: "ez-bar-preacher-curl", sets: 3, together: "A"),
        .init(id: "ez-bar-skullcrusher", sets: 3, together: "A"),
        .init(id: "dumbbell-lateral-raise", sets: 3),
      ]),
    Plan(
      name: "Legs and core",
      parts: [
        .init(id: "machine-leg-press", sets: 4),
        .init(id: "barbell-hip-thrust", sets: 3),
        .init(id: "seated-leg-curl", sets: 3, together: "A"),
        .init(id: "kneeling-cable-crunch", sets: 3, together: "A"),
        .init(id: "calf-press-on-the-leg-press-machine", sets: 3),
      ]),
  ]
  private static let strengthInTwo = [
    Plan(
      name: "Squat and bench",
      parts: [
        .init(id: "barbell-squat", sets: 3, way: .heavy),
        .init(id: "barbell-bench-press", sets: 3, way: .heavy),
        .init(id: "lat-pulldown", sets: 4),
        .init(id: "dumbbell-curl", sets: 3, together: "A"),
        .init(id: "cable-rope-pushdown", sets: 3, together: "A"),
        .init(id: "machine-seated-calf-raise", sets: 4, together: "B"),
        .init(id: "kneeling-cable-crunch", sets: 4, together: "B"),
      ]),
    Plan(
      name: "Squat and bench",
      parts: [
        .init(id: "barbell-squat", sets: 3, way: .heavy),
        .init(id: "barbell-bench-press", sets: 3, way: .heavy),
        .init(id: "barbell-romanian-deadlift", sets: 3),
        .init(id: "machine-seated-cable-row", sets: 3),
        .init(id: "ez-bar-preacher-curl", sets: 3, together: "A"),
        .init(id: "ez-bar-skullcrusher", sets: 3, together: "A"),
        .init(id: "calf-press-on-the-leg-press-machine", sets: 3, together: "B"),
        .init(id: "dumbbell-lateral-raise", sets: 3, together: "B"),
      ]),
  ]
  private static let strengthInThree = [
    strengthInTwo[0],
    Plan(
      name: "Bench and deadlift",
      parts: [
        .init(id: "barbell-bench-press", sets: 3, way: .heavy),
        .init(id: "barbell-deadlift", sets: 2, way: .heavy),
        .init(id: "machine-seated-cable-row", sets: 4),
        .init(id: "machine-pec-fly", sets: 3),
        .init(id: "ez-bar-preacher-curl", sets: 3, together: "A"),
        .init(id: "ez-bar-skullcrusher", sets: 3, together: "A"),
        .init(id: "dumbbell-lateral-raise", sets: 3),
      ]),
    Plan(
      name: "Squat and deadlift",
      parts: [
        .init(id: "barbell-squat", sets: 3, way: .heavy),
        .init(id: "barbell-deadlift", sets: 2, way: .heavy),
        .init(id: "incline-machine-chest-press", sets: 3),
        .init(id: "dumbbell-hammer-curl", sets: 3, together: "A"),
        .init(id: "cable-rope-overhead-triceps-extension", sets: 3, together: "A"),
        .init(id: "calf-press-on-the-leg-press-machine", sets: 3, together: "B"),
        .init(id: "kneeling-cable-crunch", sets: 3, together: "B"),
      ]),
  ]
  private static let strengthInFour = [
    Plan(
      name: "Bench and back",
      parts: [
        .init(id: "barbell-bench-press", sets: 4, way: .heavy),
        .init(id: "lat-pulldown", sets: 4),
        .init(id: "dumbbell-incline-bench-press", sets: 3),
        .init(id: "dumbbell-curl", sets: 3, together: "A"),
        .init(id: "cable-rope-pushdown", sets: 3, together: "A"),
        .init(id: "dumbbell-lateral-raise", sets: 3),
      ]),
    strength[1],
    Plan(
      name: "Bench and back",
      parts: [
        .init(id: "barbell-bench-press", sets: 4, way: .heavy),
        .init(id: "machine-seated-cable-row", sets: 4),
        .init(id: "machine-pec-fly", sets: 3),
        .init(id: "ez-bar-preacher-curl", sets: 3, together: "A"),
        .init(id: "ez-bar-skullcrusher", sets: 3, together: "A"),
        .init(id: "dumbbell-lateral-raise", sets: 3, together: "B"),
        .init(id: "butterfly-reverse", sets: 3, together: "B"),
      ]),
    strength[4],
  ]
  private static let powerInTwo = [
    Plan(
      name: "Fast squat, heavy bench",
      parts: [
        .init(id: "barbell-squat", sets: 5, way: .fast),
        .init(id: "barbell-bench-press", sets: 4, way: .heavy),
        .init(id: "lat-pulldown", sets: 3),
        .init(id: "machine-leg-press", sets: 3),
        .init(id: "dumbbell-curl", sets: 3, together: "A"),
        .init(id: "cable-rope-pushdown", sets: 3, together: "A"),
        .init(id: "machine-seated-calf-raise", sets: 4, together: "B"),
        .init(id: "kneeling-cable-crunch", sets: 4, together: "B"),
      ]),
    Plan(
      name: "Fast bench, heavy squat",
      parts: [
        .init(id: "barbell-bench-press", sets: 5, way: .fast),
        .init(id: "barbell-squat", sets: 3, way: .heavy),
        .init(id: "machine-seated-cable-row", sets: 3),
        .init(id: "barbell-romanian-deadlift", sets: 3),
        .init(id: "ez-bar-preacher-curl", sets: 3, together: "A"),
        .init(id: "ez-bar-skullcrusher", sets: 3, together: "A"),
        .init(id: "calf-press-on-the-leg-press-machine", sets: 3, together: "B"),
        .init(id: "dumbbell-lateral-raise", sets: 3, together: "B"),
      ]),
  ]
  private static let powerInThree = [
    powerInTwo[0],
    sizeInThree[1],
    powerInTwo[1],
  ]
  private static let powerInFour = [
    Plan(
      name: "Fast bench and back",
      parts: [
        .init(id: "barbell-bench-press", sets: 5, way: .fast),
        .init(id: "lat-pulldown", sets: 4),
        .init(id: "dumbbell-incline-bench-press", sets: 3),
        .init(id: "dumbbell-curl", sets: 3, together: "A"),
        .init(id: "cable-rope-pushdown", sets: 3, together: "A"),
        .init(id: "dumbbell-lateral-raise", sets: 3, together: "B"),
        .init(id: "cable-pec-fly", sets: 3, together: "B"),
      ]),
    power[1],
    Plan(
      name: "Heavy bench and back",
      parts: [
        .init(id: "barbell-bench-press", sets: 4, way: .heavy),
        .init(id: "machine-seated-cable-row", sets: 4),
        .init(id: "incline-machine-chest-press", sets: 3),
        .init(id: "ez-bar-preacher-curl", sets: 3, together: "A"),
        .init(id: "ez-bar-skullcrusher", sets: 3, together: "A"),
        .init(id: "dumbbell-lateral-raise", sets: 3),
      ]),
    Plan(
      name: "Heavy squat",
      parts: [
        .init(id: "barbell-squat", sets: 3, way: .heavy),
        .init(id: "barbell-hip-thrust", sets: 3),
        .init(id: "lying-leg-curl", sets: 3, together: "A"),
        .init(id: "kneeling-cable-crunch", sets: 3, together: "A"),
        .init(id: "calf-press-on-the-leg-press-machine", sets: 3),
      ]),
  ]
}
