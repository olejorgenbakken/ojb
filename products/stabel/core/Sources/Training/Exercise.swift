import Foundation

/// One exercise from the library, merged from every source that has it.
nonisolated struct Exercise: Decodable, Identifiable, Hashable, Sendable {
  struct Origin: Decodable, Hashable, Sendable {
    var source: String
    var id: String
    var own: Bool?
    var licence: String?
    var by: String?
  }
  enum Kind: String, Decodable, CaseIterable, Sendable {
    case strength, power, cardio, stretch, mobility
  }
  enum Level: String, Decodable, CaseIterable, Sendable { case beginner, intermediate, advanced }
  enum Support: String, Decodable, CaseIterable, Sendable { case guided, supported, free }
  enum Length: String, Decodable, Sendable { case long, short }
  var id: String, name: String, also: [String], family: String, kind: Kind
  var main: [String], helps: [String], load: String, needs: [String]
  var joints: String?
  var oneSided: Bool?
  var level: Level?
  /// Worked out by the library from the name, the resistance and the muscles.
  var movement: String?, bends: [String]?, support: Support?
  /// How much the back has to carry, from 0 to 2.
  var back: Int?
  /// How long the muscle is while it works, only where it was measured to matter.
  var length: Length?
  /// Held still, so it has seconds and not repetitions.
  var isHeld: Bool?
  var move: String?
  var how: [String]?
  var howFrom: Origin?
  var sources: [String]

  static func == (a: Self, b: Self) -> Bool { a.id == b.id }
  func hash(into hasher: inout Hasher) { hasher.combine(id) }

  /// If each repetition moves a watch on the wrist enough to be counted.
  ///
  /// Where the hands are still or the load is on the legs there is nothing to count. A lunge or
  /// one leg at a time is left out too: the watch feels both sides and cannot tell them apart.
  var movesWrist: Bool {
    guard kind == .strength || kind == .power, isHeld != true else { return false }
    func isCalled(_ words: String...) -> Bool { words.contains { id.contains($0) } }
    switch movement {
    case "squat", "hinge":
      return !isCalled("leg-press", "hack") && oneSided != true
    case "pulldown":
      return load != "body" && !isCalled("pull-up", "chin-up", "assisted")
    case "row":
      return load != "body" && load != "suspension" && !isCalled("inverted")
    case "trunk-flexion":
      return load == "body" && !isCalled("reverse")
    case "press", "overhead-press", "chest-fly", "elbow-flexion", "elbow-extension",
      "front-raise", "shoulder-raise", "rear-raise", "shoulder-rotation", "shrug", "pullover",
      "olympic":
      return true
    default:
      return false
    }
  }
  var equipment: String { Self.equipment(load) }
  static func equipment(_ load: String) -> String {
    switch load {
    case "body": "Bodyweight"
    case "ez-bar": "EZ curl bar"
    case "smith": "Smith machine"
    case "bench": "Flat bench"
    case "back-extension-bench": "45 degree bench"
    case "box": "Plyo box"
    case "ball": "Stability ball"
    case "Hip machine": "Hip abductor and adductor"
    case "Hip thrust": "Hip thrust machine"
    case "Glute machine": "Glute kickback machine"
    case "Fly": "Pec fly and rear delt"
    case "Row": "Seated row machine"
    case "Pulldown": "Lat pulldown"
    case "Assisted pull-up": "Assisted pull-up and dip"
    case "Arm curl": "Biceps curl machine"
    case "Back extension": "Back extension machine"
    case "Ab machine": "Ab crunch machine"
    case "other": "Special"
    default: load.prefix(1).uppercased() + load.dropFirst().replacing("-", with: " ")
    }
  }
}

/// How an exercise is loaded and counted. All of it follows from what the library says.
/// A part of a muscle. It is only shown: the plan counts whole muscles. Which exercise trains which
/// part is in `.claude/areas/adviser-training.md`.
nonisolated enum MusclePart: CaseIterable, Sendable {
  case upperChest, middleChest, lats, rhomboids, frontShoulder, sideShoulder, rearShoulder
  var muscle: String {
    switch self {
    case .upperChest, .middleChest: "chest"
    case .lats, .rhomboids: "upper-back"
    case .frontShoulder, .sideShoulder, .rearShoulder: "deltoids"
    }
  }
  var name: String {
    switch self {
    case .upperChest: "Upper pecs"
    case .middleChest: "Mid and lower pecs"
    case .lats: "Lats"
    case .rhomboids: "Rhomboids"
    case .frontShoulder: "Front delts"
    case .sideShoulder: "Side delts"
    case .rearShoulder: "Rear delts"
    }
  }
  private var movements: Set<String> {
    switch self {
    // A high-incline press counts as an overhead press.
    case .upperChest: ["press", "chest-fly", "overhead-press"]
    case .middleChest: ["press", "chest-fly"]
    // A straight-arm pulldown is a pullover.
    case .lats: ["pulldown", "row", "pullover"]
    case .rhomboids: ["row", "rear-raise"]
    case .frontShoulder: ["press", "overhead-press", "front-raise", "chest-fly"]
    case .sideShoulder: ["shoulder-raise", "overhead-press"]
    case .rearShoulder: ["rear-raise", "row"]
    }
  }
  func has(_ exercise: Exercise) -> Bool {
    guard let movement = exercise.movement, movements.contains(movement),
      (exercise.main + exercise.helps).contains(muscle)
    else { return false }
    return switch self {
    case .upperChest: Self.isUpperChest(exercise)
    case .middleChest: !Self.isUpperChest(exercise)
    default: true
    }
  }
  /// An incline bench or a cable from low to high. A push-up is turned around: the upper chest
  /// works when the feet are raised, and not the hands.
  private static func isUpperChest(_ exercise: Exercise) -> Bool {
    let name = exercise.name.lowercased()
    if ["push-up", "push up", "press up"].contains(where: name.contains) {
      return ["decline", "feet elevated", "feet-elevated", "feet on", "pike"].contains {
        name.contains($0)
      }
    }
    return name.contains("incline") || exercise.move == "fly cable up"
      || exercise.move?.contains("press high") == true
      || exercise.move?.contains("incline") == true
  }
}

nonisolated struct Lift: Codable, Hashable, Sendable {
  var id: String, name: String, main: [String], helps: [String]
  /// The barbell, dumbbell or machine, as the library calls it.
  var load: String
  var move: String?
  /// Works several joints, so it is heavier and needs a longer rest.
  var isCompound: Bool
  var way: Way?
  /// The joints that work, for when one of them hurts.
  var bends: [String]?
  var isHardOnBack: Bool?
  /// Each side is trained by itself, so a set is done twice.
  var isOneSided: Bool?
  /// The weights there are where it is done, when they are known.
  var weights: Weights?
  /// The heaviest there is, when that was said in a session and nothing else is known.
  var top: Double?
  var machine: Apparatus?
  /// Where it is done, when it is on a machine.
  var place: UUID?
  var separatesMachines: Bool { ["machine", "cable", "smith"].contains(load) }
  var unit: WeightUnit { machine?.unit ?? .kg }

  init(_ exercise: Exercise, _ way: Way? = nil) {
    self.way = way
    bends = exercise.bends
    isHardOnBack = exercise.back == 2
    isOneSided = exercise.oneSided
    id = exercise.id
    name = exercise.name
    main = exercise.main
    helps = exercise.helps
    load = exercise.load
    move = exercise.move
    isCompound = exercise.joints == "compound"
  }
  private var isBar: Bool { ["barbell", "smith", "trap-bar"].contains(load) }
  var isHeavy: Bool { isCompound && isBar }
  /// Done for strength or size, so it says how strong someone is and counts as a set.
  var isHard: Bool { way != .fast && way != .stretch }
  var reps: ClosedRange<Int> {
    switch way {
    case .heavy: 3...5
    case .fast: 3...3
    case .stretch: 60...60
    case nil: isHeavy ? 5...8 : isCompound ? 8...12 : 10...15
    }
  }
  /// Seconds.
  var rest: TimeInterval {
    switch way {
    case .heavy: 180
    case .fast: 120
    case .stretch: 10
    case nil: isHeavy ? 180 : isCompound ? 120 : 75
    }
  }
  /// Seconds one set takes, with both sides in it. A stretch has a set for each side.
  var work: TimeInterval {
    way == .stretch ? 60 : (way == .fast ? 15 : 40) * (isOneSided == true ? 2 : 1)
  }
  /// The smallest change there is weights for.
  var step: Double { weights?.step ?? (load == "machine" ? 5 : load == "dumbbell" ? 2 : 2.5) }
  var lightest: Double {
    weights?.from ?? (isBar ? 20 : load == "ez-bar" ? 10 : body > 0 ? 0 : step)
  }
  /// What a body counts for. It is only compared with itself, so the number matters just when a
  /// weight is added, and it stays the same so that losing weight does not look like losing strength.
  var body: Double { ["body", "suspension"].contains(load) ? 70 : 0 }
  func strength(_ set: Done) -> Double {
    set.strength + body * (1 + Double(set.able) / 30)
  }
  /// Without a weight there are more repetitions, not a weight that may be impossible to hold.
  /// Light and heavy give the same growth near failure (10.1249/mss.0000000000003897).
  func growsInReps(at kg: Double) -> Bool { body > 0 && kg == 0 }
  var heaviest: Double {
    // A "Heaviest here" under all there is now was said of other weights.
    let cap = top.flatMap { $0 < (weights?.from ?? 0) - 0.000_001 ? nil : $0 }
    return min(weights?.to ?? .infinity, cap ?? .infinity)
  }
  /// More repetitions than usual make up for the weight that is missing.
  func isCapped(_ target: Target) -> Bool {
    isHard && heaviest > 0 && target.kg >= heaviest - 0.05 && target.reps > reps.upperBound
      && target.reason != .warmup
  }
  /// What a place calls the weights it is done with. Free weights are the same for all exercises,
  /// and a machine has its own.
  var stock: String { separatesMachines || body > 0 ? machine?.id.uuidString ?? id : load }

  /// What one set is worth to a group of muscles. Abs that only hold the body still get nothing,
  /// which is our own judgement: half is right on average, and was not measured for each muscle.
  func share(of group: Set<String>) -> Double {
    !isHard
      ? 0
      : !group.isDisjoint(with: main)
        ? 1 : !group.subtracting(["abs"]).isDisjoint(with: helps) ? 0.5 : 0
  }
  /// Where to begin when nothing is known: light enough to be safe, and the sets climb from there.
  var opening: Double {
    switch load {
    case "machine": isCompound ? 30 : 15
    case "cable": isCompound ? 25 : 10
    case "dumbbell": round(isCompound ? 12 : 6)
    default: lightest
    }
  }

  /// Rounded down, so that a light weight is not rounded back to what it was.
  func lighter(_ kg: Double) -> Double {
    min(heaviest, weights?.floor(kg) ?? max(lightest, (kg / step + 0.001).rounded(.down) * step))
  }
  func round(_ kg: Double) -> Double {
    if machine != nil { return min(heaviest, weights?.floor(kg) ?? kg) }
    return min(heaviest, weights?.round(kg) ?? max(lightest, (kg / step).rounded() * step))
  }
  /// Where a weight is among those there are, and a number between two is at the lower one. None at
  /// all comes before the lightest, when it is not known what there is.
  func position(of kg: Double) -> Int { max(0, below(kg)) }
  /// The weight some steps from a number somebody chose, which may be between two of them.
  func turned(_ kg: Double, by steps: Int) -> Double {
    let here = below(kg)
    let isBetween = here < 0 || kg > weight(at: here) + 0.000_001
    let there = weight(at: here + steps + (isBetween && steps < 0 ? 1 : 0))
    // One under all there is does not get heavier by turning down.
    return steps < 0 ? min(there, kg) : there
  }
  /// Where the crown can be. A number just over the lightest has one step under it, to get there.
  func crownRange(for kg: Double) -> ClosedRange<Double> {
    let here = position(of: kg)
    let low = here == 0 && kg > weight(at: 0) + 0.000_001 ? -1.0 : 0
    return low...Double(max(1, position(of: min(heaviest, 500)), here))
  }
  private var hasNone: Bool { weights == nil && lightest > 0 }
  private func weight(at position: Int) -> Double {
    if hasNone, position <= 0 { return 0 }
    return min(heaviest, lightest + Double(max(0, position - (hasNone ? 1 : 0))) * step)
  }
  /// One before the first when it is lighter than all.
  private func below(_ kg: Double) -> Int {
    guard kg >= lightest - 0.000_001 else { return hasNone ? 0 : -1 }
    // The heaviest may be less than a whole step from the one before.
    // Anything can be typed, and a huge number would not fit in the count of steps.
    let steps = (min(kg, heaviest, 1_000_000) - lightest) / step
    let whole =
      kg < heaviest ? (steps + 0.000_001).rounded(.down) : (steps - 0.000_001).rounded(.up)
    return Int(whole) + (hasNone ? 1 : 0)
  }
}
