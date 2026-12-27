import Foundation

/// What to do in one session. Exercises beside each other in `together` share their rest.
nonisolated struct Plan: Codable, Hashable, Sendable {
  struct Part: Codable, Hashable, Sendable {
    var id: String, sets: Int
    /// Parts with the same letter are done in turn.
    var together: String?
  }
  var name: String, parts: [Part]
}

/// Five sessions of about an hour, chest and arms most, everything else enough to keep.
/// They follow each other and not the calendar, so one that is missed is simply the next.
nonisolated enum Program {
  static let plans = [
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

/// Finds something else that trains the same, for when it is taken, hurts or has stopped helping.
nonisolated enum Swap {
  /// In the library for those who look for them, but hard on the neck, shoulders or knees, so the
  /// app never asks for them.
  private static let avoided: Set<String> = [
    "barbell-guillotine-bench-press", "neck-press", "behind-the-neck-press",
    "bradford-rocky-presses", "rocky-pull-ups-pulldowns", "wide-grip-pulldown-behind-the-neck",
    "wide-grip-rear-pull-up", "seated-barbell-twist", "seated-head-harness-neck-resistance",
    "weighted-jump-squat", "frankenstein-squat", "kneeling-jump-squat",
  ]
  static func others(
    for exercise: Exercise, in library: [Exercise], without used: Set<String> = [],
    onlyOtherEquipment: Bool = true
  ) -> [Exercise] {
    let gym: Set<String> = ["barbell", "dumbbell", "cable", "machine", "ez-bar", "smith"]
    func score(_ other: Exercise) -> Int {
      (other.main == exercise.main ? 4 : 0) + (other.joints == exercise.joints ? 6 : 0)
        + (other.pattern == exercise.pattern ? 2 : 0) + (other.family == exercise.family ? 3 : 0)
        + other.sources.count * 2 + (other.move == nil ? 0 : 1)
    }
    return library.filter {
      $0.kind == .strength && $0.id != exercise.id && !avoided.contains($0.id)
        && !used.contains($0.id)
        && gym.contains($0.load) && !Set($0.main).isDisjoint(with: exercise.main.prefix(1))
        && !(onlyOtherEquipment && $0.load == exercise.load)
    }
    .map { ($0, score($0)) }
    .sorted { ($1.1, $0.0.name) < ($0.1, $1.0.name) }
    .map(\.0)
  }

  /// A careful first weight from the exercise it replaces.
  static func guess(_ lift: Lift, from other: Lift, at kg: Double) -> Double? {
    // One dumbbell is under half of a bar, and a cable or machine differs from gym to gym.
    let share = [
      "barbell": 1, "smith": 1, "trap-bar": 1, "ez-bar": 0.9, "dumbbell": 0.4, "machine": 0.8,
      "cable": 0.7,
    ]
    guard lift.isCompound == other.isCompound, let to = share[lift.load],
      let from = share[other.load]
    else { return nil }
    return kg * to / from * 0.85
  }
}
