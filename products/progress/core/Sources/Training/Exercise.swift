import Foundation

/// One exercise from the library, merged from every source that has it.
nonisolated struct Exercise: Decodable, Identifiable, Hashable, Sendable {
  struct Origin: Decodable, Hashable, Sendable {
    var source: String
    var id: String
    var licence: String?
    var by: String?
  }
  enum Kind: String, Decodable, CaseIterable, Sendable {
    case strength, power, cardio, stretch, mobility
  }
  var id: String, name: String, also: [String], family: String, kind: Kind
  var main: [String], helps: [String], load: String, needs: [String]
  var pattern: String?, joints: String?
  var move: String?
  var how: [String]?
  var howFrom: Origin?
  var sources: [String]

  static func == (a: Self, b: Self) -> Bool { a.id == b.id }
  func hash(into hasher: inout Hasher) { hasher.combine(id) }

  var equipment: String { Self.equipment(load) }
  static func equipment(_ load: String) -> String {
    switch load {
    case "body": "Bodyweight"
    case "ez-bar": "EZ bar"
    case "smith": "Smith machine"
    case "other": "Special"
    default: load.prefix(1).uppercased() + load.dropFirst().replacing("-", with: " ")
    }
  }
}

/// How an exercise is loaded and counted. All of it follows from what the library says.
nonisolated struct Lift: Codable, Hashable, Sendable {
  var id: String, name: String, main: [String], helps: [String]
  /// The barbell, dumbbell or machine, as the library calls it.
  var load: String
  var move: String?
  /// Works several joints, so it is heavier and needs a longer rest.
  var isCompound: Bool

  init(_ exercise: Exercise) {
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
  var reps: ClosedRange<Int> { isHeavy ? 5...8 : isCompound ? 8...12 : 10...15 }
  /// Seconds.
  var rest: TimeInterval { isHeavy ? 180 : isCompound ? 120 : 75 }
  /// The smallest change there is weights for.
  var step: Double { load == "machine" ? 5 : load == "dumbbell" ? 2 : 2.5 }
  var lightest: Double { isBar ? 20 : load == "ez-bar" ? 10 : load == "body" ? 0 : step }

  /// What one set is worth to a group of muscles.
  func share(of group: Set<String>) -> Double {
    !group.isDisjoint(with: main) ? 1 : !group.isDisjoint(with: helps) ? 0.5 : 0
  }
  /// Where to begin when nothing is known: light enough to be safe, and the sets climb from there.
  var opening: Double {
    switch load {
    case "machine": isCompound ? 30 : 15
    case "cable": isCompound ? 25 : 10
    case "dumbbell": isCompound ? 12 : 6
    default: lightest
    }
  }

  func round(_ kg: Double) -> Double { max(lightest, (kg / step).rounded() * step) }
}
