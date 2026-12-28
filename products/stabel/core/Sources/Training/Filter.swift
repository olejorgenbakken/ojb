import Foundation

/// What to look for in the library. Nothing chosen is every strength exercise.
nonisolated struct Filter: Hashable, Sendable {
  /// What it is to be good for, by the same rules as the goals.
  enum Purpose: String, CaseIterable, Sendable {
    case size, strength, power, flexibility, cardio
  }
  /// A part of the body that is to be left in peace.
  enum Spared: String, CaseIterable, Sendable { case back, knees, shoulders }

  var purpose: Purpose?
  var sparing: Set<Spared> = []
  var movement: String?
  var load: String?
  var level: Exercise.Level?
  var isOneSided = false

  var isEmpty: Bool { self == Filter() }

  func fits(_ exercise: Exercise) -> Bool {
    isRight(exercise) && sparing.allSatisfy { spares(exercise, $0) }
      && (movement == nil || movement == exercise.movement)
      && (load == nil || load == exercise.load)
      && (level == nil || level == exercise.level)
      && (!isOneSided || exercise.oneSided == true)
  }
  private func isRight(_ exercise: Exercise) -> Bool {
    switch purpose {
    case nil: exercise.kind == .strength
    case .size: exercise.suits(.size)
    case .strength: exercise.suits(.strength)
    case .power: exercise.suits(.power)
    case .flexibility: exercise.stretches
    case .cardio: exercise.kind == .cardio
    }
  }
  /// An exercise nothing is known about is not said to be easy on anything.
  private func spares(_ exercise: Exercise, _ part: Spared) -> Bool {
    switch part {
    case .back: exercise.back == 0
    case .knees: exercise.bends.map { !$0.contains("knee") } ?? false
    case .shoulders: exercise.bends.map { !$0.contains("shoulder") } ?? false
    }
  }
}
