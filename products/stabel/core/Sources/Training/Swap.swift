import Foundation

/// One exercise in place of another, how alike they are, and why it is a good choice.
nonisolated struct Match: Identifiable, Hashable, Sendable {
  enum Why: Hashable, Sendable {
    case easierOnBack, longer, sameMovement, sameMuscles, easier
  }
  var id: String { exercise.id }
  var exercise: Exercise
  /// From 0 to 1.
  var score: Double
  var why: [Why]
}

/// Finds something else that trains the same, for when it is taken, hurts or has stopped helping.
///
/// The score is Gower's similarity (1971): each trait is compared by itself from 0 to 1, and the
/// score is their weighted mean over the traits that are known. The weights are our own judgement.
nonisolated enum Swap {
  /// In the library for those who look for them, but hard on the neck, shoulders, back or knees, or
  /// a test for a physiotherapist and not training, or need a partner or something to hold the
  /// feet, or too light or awkward to stand in for another, so the app never asks for them.
  private static let avoided: Set<String> = [
    "barbell-guillotine-bench-press", "neck-press", "behind-the-neck-press",
    "bradford-rocky-presses", "rocky-pull-ups-pulldowns", "wide-grip-pulldown-behind-the-neck",
    "wide-grip-rear-pull-up", "seated-barbell-twist", "seated-head-harness-neck-resistance",
    "weighted-jump-squat", "frankenstein-squat", "kneeling-jump-squat", "dumbbell-bradford-press",
    "push-press-behind-the-neck", "weighted-neck-flexion", "lying-face-down-plate-neck-resistance",
    "lying-face-up-plate-neck-resistance", "barbell-spinal-jefferson-curl",
    "kettlebell-spinal-jefferson-curl", "dumbbell-spinal-jefferson-curl",
    "hip-extension-test-thomas-test", "knee-to-wall-test-weight-bearing-ankle-dorsiflexion-lunge",
    "supine-shoulder-flexion-arms-overhead-to-the-floor",
    "seated-hip-rotation-internal-external-rotation-range",
    "seated-knee-extension-with-overpressure", "timed-side-hop-test",
    "rotator-cuff-endurance-test-internal-rotation-resistance-band",
    "adductor-slide-slider-adduction-test", "neck-extension-2", "neck-curl",
    "floor-glute-ham-raise", "natural-glute-ham-raise", "eccentric-nordic-assisted",
    "band-terminal-knee-extension", "glute-bridge-single-arm-press", "glute-bridge",
    "heel-elevated-dumbbell-front-squat", "dumbbell-side-squat", "reverse-nordic-curl",
    "dumbbell-decline-crunch-behind-head", "freehand-jump-squat",
    // They need a machine, a bar or a plate that the library does not say.
    "pendulum-squat-2", "mixed-grip-chin", "braced-squat",
    "prone-manual-hamstring", "nordic-curl", "nordic-hamstring-curl", "board-press",
    "weighted-sissy-squat", "wide-grip-barbell-bench-press", "reverse-grip-barbell-bench-press",
    // The same as dumbbell-leg-curl, and kept for what is saved.
    "hamstring-curl",
    // Machines that few gyms have, and that no place can say it has.
    "belt-squat", "pendulum-squat", "reverse-v-squat", "reverse-hyperextension",
    "reverse-hyperextension-2", "selectorized-torso-rotation-machine",
  ]
  /// Movements that are near each other.
  private static let near: [Set<String>] = [
    ["press", "overhead-press"], ["row", "pulldown"], ["row", "rear-raise"],
    ["pulldown", "pullover"], ["squat", "lunge"], ["hinge", "hip-extension"],
    ["hinge", "trunk-extension"], ["trunk-flexion", "hip-flexion", "brace"],
    ["trunk-rotation", "side-bend"], ["press", "chest-fly"], ["shoulder-raise", "front-raise"],
    ["front-raise", "overhead-press"], ["squat", "knee-extension"], ["hinge", "knee-flexion"],
  ]

  static func others(
    for exercise: Exercise, _ way: Way? = nil, in library: [Exercise],
    without used: Set<String> = [], onlyOtherEquipment: Bool = true,
    at spot: Spot = .gym
  ) -> [Match] {
    let isLoaded = exercise.kind == .strength
    return library.filter {
      $0.kind == exercise.kind && $0.id != exercise.id && !avoided.contains($0.id)
        && !used.contains($0.id) && $0.isHeld == exercise.isHeld
        && !Set($0.main).isDisjoint(with: exercise.main.prefix(1))
        && (!isLoaded
          || spot.offers($0)
            && !(onlyOtherEquipment && isTaken($0, with: exercise)))
    }
    .map { Match(exercise: $0, score: score($0, for: exercise, way), why: why($0, exercise)) }
    .sorted {
      let (one, two) = (place($0), place($1))
      return one == two ? $0.exercise.name < $1.exercise.name : one > two
    }
  }
  /// What is a good match and says how it is done comes first, and then what is most alike.
  private static func place(_ match: Match) -> (Int, Double, Double) {
    (
      match.exercise.how != nil && match.score >= poor ? 1 : 0, (match.score * 100).rounded(),
      trust(match.exercise)
    )
  }
  /// Under this it trains the muscle in another way, such as a squat for a leg extension. The limit is
  /// our own judgement.
  static let poor = 0.6

  /// There is one rack and one row of dumbbells, but each machine and cable stands by itself.
  /// The same family is the same machine, unless it is built for another length of the muscle.
  private static func isTaken(_ other: Exercise, with exercise: Exercise) -> Bool {
    let standsAlone = ["machine", "cable"].contains(exercise.load)
    return other.load == exercise.load
      && !(standsAlone
        && (other.family != exercise.family || other.length != exercise.length))
  }

  static func score(_ other: Exercise, for exercise: Exercise, _ way: Way? = nil) -> Double {
    var sum = 0.0
    var all = 0.0
    func trait(_ weight: Double, _ likeness: Double?) {
      guard let likeness else { return }
      sum += weight * likeness
      all += weight
    }
    trait(4, muscles(other, exercise))
    // Strength grows most in the kind of equipment that was trained (10.1186/s13102-023-00713-4).
    // That the movement counts more too is our own judgement.
    let isStrength = way == .heavy || way == .fast
    trait(isStrength ? 4 : 3, movement(other, exercise))
    trait(isStrength ? 2 : 0.5, other.load == exercise.load ? 1 : 0)
    if let one = other.joints, let two = exercise.joints { trait(2, one == two ? 1 : 0) }
    // Less for the back to carry is never worse.
    trait(1, 1 - Double(max(0, (other.back ?? 0) - (exercise.back ?? 0))) / 2)
    trait(1, other.length.map { $0 == .long ? 1 : exercise.length == .long ? 0 : 0.5 })
    trait(1, other.level.map { $0 == .advanced ? 0 : 1 })
    // What is not lifted cannot be made heavier, so weights come first where there are some.
    if exercise.load != "body", ["body", "band", "suspension"].contains(other.load) {
      trait(1.5, 0)
    }
    trait(1, angle(other, exercise))
    return all > 0 ? sum / all : 0
  }

  /// The angle between what each trains, where a muscle that helps is worth half.
  private static func muscles(_ one: Exercise, _ two: Exercise) -> Double {
    func size(_ all: Exercise) -> Double {
      (Double(all.main.count) + Double(all.helps.count) / 4).squareRoot()
    }
    func worth(_ part: String, _ all: Exercise) -> Double {
      all.main.contains(part) ? 1 : all.helps.contains(part) ? 0.5 : 0
    }
    let shared = (one.main + one.helps).reduce(0) { $0 + worth($1, one) * worth($1, two) }
    return shared / (size(one) * size(two))
  }
  private static func movement(_ one: Exercise, _ two: Exercise) -> Double? {
    guard let a = one.movement, let b = two.movement else { return nil }
    return a == b ? 1 : near.contains { $0.contains(a) && $0.contains(b) } ? 0.5 : 0
  }
  /// Up, straight ahead or down, for what trains the chest.
  private static func angle(_ one: Exercise, _ two: Exercise) -> Double? {
    func slope(_ exercise: Exercise) -> Double? {
      guard ["press", "chest-fly"].contains(exercise.movement ?? "") else { return nil }
      return exercise.id.contains("incline") ? 1 : exercise.id.contains("decline") ? -1 : 0
    }
    guard let a = slope(one), let b = slope(two) else { return nil }
    return 1 - abs(a - b) / 2
  }
  /// Several sources, a picture and an explanation mean that it is known and can be shown. It only
  /// says which of two that are as alike comes first.
  private static func trust(_ exercise: Exercise) -> Double {
    (Double(min(exercise.sources.count, 3)) / 3 + (exercise.move == nil ? 0 : 1)
      + (exercise.how == nil ? 0 : 1)) / 3
  }
  /// What sets it apart comes before what is the same.
  private static func why(_ other: Exercise, _ exercise: Exercise) -> [Match.Why] {
    var why: [Match.Why] = []
    if (other.back ?? 0) < (exercise.back ?? 0) { why.append(.easierOnBack) }
    if other.length == .long, exercise.length != .long { why.append(.longer) }
    if exercise.level == .advanced, let level = other.level, level != .advanced {
      why.append(.easier)
    }
    if let movement = other.movement, movement == exercise.movement { why.append(.sameMovement) }
    if Set(other.main) == Set(exercise.main) { why.append(.sameMuscles) }
    return Array(why.prefix(2))
  }

  /// Exercises that are so alike that a weight in one says what to start with in another. All else
  /// starts light and climbs with the sets, since too heavy can hurt and too light costs a set. Not
  /// for one arm or leg, where the weight is another. The choice is our own judgement.
  private static let alike: [Set<String>] = [
    [
      "barbell-bench-press", "bench-press-powerlifting", "barbell-incline-bench-press",
      "decline-barbell-bench-press", "barbell-close-grip-bench-press", "dumbbell-bench-press",
      "dumbbell-incline-bench-press", "dumbbell-decline-bench-press",
      "neutral-grip-dumbbell-bench-press", "smith-machine-bench-press",
      "smith-machine-incline-bench-press", "smith-machine-decline-bench-press",
      "machine-bench-press", "machine-chest-press", "incline-machine-chest-press",
    ],
    [
      "barbell-overhead-press", "seated-barbell-military-press", "dumbbell-seated-overhead-press",
      "seated-dumbbell-press", "standing-dumbbell-press", "smith-machine-overhead-press",
      "smith-machine-seated-overhead-press", "machine-shoulder-military-press",
      "selectorized-overhead-press-machine",
    ],
    [
      "barbell-bent-over-row", "barbell-bent-over-row-overhand", "underhand-barbell-row",
      "reverse-grip-bent-over-rows", "pendlay-row", "dumbbell-row-bilateral",
      "bent-over-two-dumbbell-row-palms-in", "smith-machine-bent-over-row",
      "machine-seated-cable-row", "wide-grip-seated-cable-row", "machine-neutral-row",
      "machine-underhand-row",
    ],
    [
      "lat-pulldown", "close-grip-front-lat-pulldown", "neutral-grip-lat-pulldown",
      "shoulder-width-neutral-grip-bar-lat-pulldown", "underhand-cable-pulldowns",
      "v-bar-pulldown", "machine-pulldown",
    ],
    [
      "barbell-squat", "wide-stance-barbell-squat", "front-squat", "smith-machine-squat",
      "dumbbell-squat", "machine-leg-press",
    ],
    ["barbell-deadlift", "sumo-deadlift", "trap-bar-deadlift", "barbell-romanian-deadlift"],
  ]

  /// Less is lifted in these than in the others they are alike.
  private static let harder: Set<String> = [
    "front-squat", "barbell-incline-bench-press", "smith-machine-incline-bench-press",
    "dumbbell-incline-bench-press", "incline-machine-chest-press",
  ]

  /// A careful first weight from an exercise that is much like it, and none when it is not.
  static func guess(_ lift: Lift, from other: Lift, at kg: Double) -> Double? {
    guard alike.contains(where: { $0.contains(lift.id) && $0.contains(other.id) }) else {
      return nil
    }
    // Far less is lifted in a Romanian deadlift than in a deadlift, so it only says something the
    // other way.
    guard lift.id != "barbell-romanian-deadlift" else { return nil }
    // A machine or a cable carries part of the weight, and how much differs from gym to gym.
    switch other.load {
    case "machine", "cable": guard lift.load == other.load else { return nil }
    case "smith": guard ["smith", "machine"].contains(lift.load) else { return nil }
    default: break
    }
    // One dumbbell is under half of a bar. From dumbbells it counts as half, so that the bar is
    // never heavier than the two of them.
    let share = [
      "barbell": 1, "smith": 1, "trap-bar": 1, "dumbbell": 0.4, "machine": 0.8, "cable": 0.7,
    ]
    guard let to = share[lift.load], var from = share[other.load] else { return nil }
    if other.load == "dumbbell", lift.load != "dumbbell" { from = 0.5 }
    // In a front squat 74 % of a back squat was lifted (10.3389/fphys.2025.1727141), and
    // on an incline 82 % of a flat bench (10.1515/hukin-2017-0047). The margin is our own.
    let isHarder = harder.contains(lift.id) && !harder.contains(other.id)
    return kg * to / from * (isHarder ? 0.7 : 0.85)
  }
}
