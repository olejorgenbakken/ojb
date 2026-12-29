import Foundation

/// The one answer the body gives for a muscle.
nonisolated enum MuscleState: String, CaseIterable, Sendable {
  case ready, done, resting, pain
}
