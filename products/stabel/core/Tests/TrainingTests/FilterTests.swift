import Foundation
import Testing

@testable import Training

private let library: [Exercise] = {
  let file = URL(filePath: #filePath).appending(path: "../../../../library/exercises.json")
    .standardized
  return try! JSONDecoder().decode([Exercise].self, from: Data(contentsOf: file))
}()

@Suite struct Filters {
  private func found(_ filter: Filter) -> Set<String> {
    Set(library.filter(filter.fits).map(\.id))
  }
  @Test func whatIsSparedDoesNotWork() {
    let legs = library.filter(Filter(sparing: [.back], movement: "squat").fits)
    #expect(legs.contains { $0.load == "machine" })
    #expect(!legs.contains { $0.id == "barbell-squat" })
    #expect(!found(Filter(sparing: [.knees])).contains("barbell-squat"))
    #expect(!found(Filter(sparing: [.shoulders])).contains("barbell-bench-press"))
  }
  @Test func eachPurposeHasWhatItsPlansUse() {
    let purposes: [(Filter.Purpose, Goal, Way?)] = [
      (.size, .size, nil), (.strength, .strength, .heavy),
      (.power, .power, .fast), (.flexibility, .size, .stretch),
    ]
    for (purpose, goal, way) in purposes {
      let aim = Aim(goal: goal, stretches: true, since: .distantPast)
      let parts = Program.plans(for: aim).flatMap(\.parts)
      let used = Set(parts.filter { $0.way == way }.map(\.id))
      #expect(!used.isEmpty && used.isSubset(of: found(Filter(purpose: purpose))), "\(purpose)")
    }
  }
  @Test func strengthIsTheMainLifts() {
    let strength = found(Filter(purpose: .strength))
    for id in ["barbell-squat", "dumbbell-row-unilateral", "machine-hip-thrust"] {
      #expect(strength.contains(id), "\(id)")
    }
    for id in ["cable-pallof-press", "barbell-ab-rollout", "barbell-upright-row", "sled-pull"] {
      #expect(!strength.contains(id), "\(id)")
    }
  }
  @Test func everyChoiceFindsSomething() {
    for purpose in Filter.Purpose.allCases { #expect(!found(Filter(purpose: purpose)).isEmpty) }
    for level in Exercise.Level.allCases { #expect(!found(Filter(level: level)).isEmpty) }
    #expect(!found(Filter(isOneSided: true)).isEmpty)
  }
}
