#if DEBUG
  import Foundation

  nonisolated extension Log {
    /// Eight weeks with someone who gets a little stronger every week, for tests and for looking at
    /// the pages. `stuck` is an exercise that goes nowhere, and `form` is how strong a day is. It is
    /// not how anyone has trained.
    static func example(
      in library: [String: Exercise], until end: Date, weekly: Double = 0.012,
      stuck: String? = nil, form: (Date) -> Double = { _ in 1 }
    ) -> Log {
      var log = Log()
      for number in 0..<40 {
        let days = Double(number / 5) * 7 + [0.0, 1, 3, 4, 5][number % 5]
        let now = end - (56 - days) * 86_400
        guard now < end - 86_400 else { break }
        log.active = log.next(in: library, now: now)
        while let workout = log.active, !workout.isOver {
          let lift = workout.current.lift
          let target = workout.target
          let best =
            max(lift.opening, 10) * 2.3 * (1 + (lift.id == stuck ? 0 : weekly) * days / 7) * form(now)
          let set = workout.current.working.count
          let able = target.kg > 0 ? Int(30 * (best / target.kg - 1)) - set / 2 : target.reps + 2
          let reps = max(1, min(target.reps, able))
          log.active?.log(
            kg: target.kg, reps: reps, left: min(4, max(0, able - reps)),
            at: now + Double(workout.entries.reduce(0) { $0 + $1.done.count }) * 170)
        }
        log.end(at: now + 3600, in: Array(library.values))
      }
      return log
    }
  }
#endif
