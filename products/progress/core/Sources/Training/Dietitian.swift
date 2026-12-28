import Foundation

/// How the food plan is made, and how it follows what happens.
nonisolated extension Diary {
  /// How active someone is. Three or more sessions a week is one step up. The limits in steps are
  /// our own judgement, as the equations do not give any.
  func activity(steps: Double?, sessions: Int) -> Person.Activity {
    if let own = person.activity { return own }
    let level = steps.map { $0 < 5000 ? 0 : $0 < 7500 ? 1 : $0 < 10_000 ? 2 : 3 } ?? 1
    return Person.Activity(rawValue: level + (sessions >= 3 ? 1 : 0)) ?? .very
  }
  /// What is used in a day. It starts at the equation and moves to what the weight says as more
  /// days are written down: what was eaten, less what the body put on.
  func burned(_ activity: Person.Activity, at now: Date) -> (kcal: Double, isLearned: Bool)? {
    guard let kg, let guess = person.burns(kg, activity, at: now) else { return nil }
    // The first week of a new plan is mostly water.
    var from = now - 28 * Self.day
    if let chosen, chosen.course != .keep { from = max(from, chosen.since + 7 * Self.day) }
    let count = Int((now.timeIntervalSince(from) / Self.day).rounded())
    let days = count >= 14 ? wholeDays(count, before: now) : []
    // Two of three days are the least that speak for the days that are unknown.
    guard days.count >= 10, days.count * 3 >= count * 2, let slope = slope(from: from, to: now)
    else {
      return plan.flatMap { $0.isLearned ? (Double($0.burned), true) : nil } ?? (guess, false)
    }
    let eaten = days.reduce(0) { $0 + $1.eaten.kcal } / Double(days.count)
    let seen = min(guess * 1.3, max(guess * 0.7, eaten - slope * FoodPlan.perKg))
    let trust = Double(days.count) / 28
    return (guess * (1 - trust) + seen * trust, true)
  }

  /// The lowest weight a plan goes to, which is where underweight begins.
  var lowest: Double? { person.kg(index: 18.5).map { ($0 * 2).rounded(.up) / 2 } }
  /// Nobody who is near underweight is helped to lose weight.
  var canLose: Bool {
    guard let kg, let lowest else { return false }
    return kg >= lowest + 1
  }
  /// What to begin with. The limits are our own judgement: a body mass index does not tell muscle
  /// from fat, so it can always be changed.
  func suggested(for goal: Goal) -> FoodPlan.Course {
    guard let kg, let low = person.kg(index: 18.5), let normal = person.kg(index: 23),
      let high = person.kg(index: 27)
    else { return .keep }
    if kg < low { return .gain }
    if kg >= high { return .lose }
    return goal == .size && kg < normal ? .gain : .keep
  }
  func suggestedGoal(_ course: FoodPlan.Course) -> Double? {
    guard let kg else { return nil }
    return switch course {
    case .keep: nil
    case .lose: max(lowest ?? 0, (kg * 0.95 * 2).rounded() / 2)
    case .gain: max(lowest ?? 0, (kg * 1.03 * 2).rounded() / 2)
    }
  }
  /// A plan for the food. Nothing when something it needs is unknown.
  func draft(
    _ course: FoodPlan.Course, goal: Double?, _ activity: Person.Activity, at now: Date
  ) -> FoodPlan? {
    guard person.isAdult(at: now), let kg, let rests = person.rests(kg, at: now),
      let burned = burned(activity, at: now), course != .lose || canLose
    else { return nil }
    let perDay = FoodPlan.perKg / 7
    let kcal =
      switch course {
      case .keep: burned.kcal
      // Half a percent a week, and at most 500 kcal, as more costs muscle (10.1111/sms.14075).
      // Never under what is used at rest, to stay clear of too little energy
      // (10.1136/bjsports-2023-106994). That limit is our own judgement.
      case .lose: max(min(rests, burned.kcal), burned.kcal - min(500, kg * 0.005 * perDay))
      // Faster gives more fat and little more muscle (10.1186/s40798-023-00651-y).
      case .gain: burned.kcal + min(300, max(200, kg * 0.0025 * perDay))
      }
    let held = course == .lose ? goal.map { max($0, lowest ?? $0) } : goal
    return FoodPlan(
      course, goal: course == .keep ? nil : held, kcal: kcal, burned: burned.kcal,
      isLearned: burned.isLearned, kg: kg, person: person, since: now)
  }

  /// Changes the plan when the figures ask for it. The energy changes at most every two weeks, so
  /// that it can be seen what a change did. `isWeaker` is when the training has gone back. Nothing
  /// changes while a fact about the person has not been read again from Health.
  mutating func decide(_ activity: Person.Activity, isWeaker: Bool, at now: Date) {
    guard isKept != true, !person.isWaiting, let plan, let kg else { return }
    if let goal = plan.goal, plan.course == .lose ? kg <= goal : kg >= goal,
      // One that was taken back is not made again.
      !shifts.contains(where: { $0.isOff && $0.reason == .reached(goal) }),
      let to = draft(.keep, goal: nil, activity, at: now)
    {
      return shift(to, .reached(goal), at: now)
    }
    let last = max(chosen?.since ?? plan.since, shifts.last?.date ?? .distantPast)
    guard now.timeIntervalSince(last) >= 14 * Self.day,
      let new = draft(plan.course, goal: plan.goal, activity, at: now)
    else { return }
    let burned = new.isLearned ? new.burned : plan.burned
    func to(_ kcal: Int) -> FoodPlan {
      FoodPlan(
        plan.course, goal: plan.goal, kcal: Double(kcal), burned: Double(burned),
        isLearned: new.isLearned, kg: kg, person: person, since: now)
    }
    if isWeaker, plan.course == .lose, burned - plan.kcal > 250 {
      return shift(to((burned + plan.kcal) / 2), .weaker, at: now)
    }
    guard new.isLearned, let was = pace(at: now), abs(new.kcal - plan.kcal) >= 100 else { return }
    // More food again while still getting weaker, never less.
    if isWeaker, new.kcal < plan.kcal { return }
    let step = max(-250, min(250, new.kcal - plan.kcal))
    shift(to(plan.kcal + step), .pace(was: was, wanted: plan.pace), at: now)
  }
  private mutating func shift(_ to: FoodPlan, _ reason: Shift.Reason, at now: Date) {
    guard let plan else { return }
    shifts.append(Shift(date: now, from: plan, to: to, reason: reason, changed: now))
  }
  /// A change stands on the one before it, so only the last can be taken back.
  func canUndo(_ shift: Shift) -> Bool {
    isKept != true && shift.id == shifts.last?.id
      && shift.date >= (chosen?.since ?? .distantFuture)
  }
  mutating func set(_ shift: Shift, isOff: Bool, at now: Date) {
    guard canUndo(shift) else { return }
    shifts[shifts.count - 1].isOff = isOff
    shifts[shifts.count - 1].changed = now
  }

  /// What would help, the most important first. Pulse and variation are never a reason, as too
  /// little is known about training by them.
  /// Most of the gain comes by 7 000 a day (10.1016/s2468-2667(25)00164-1), and about 8 500 helps
  /// when losing weight (10.3390/ijerph23040522).
  var stepGoal: Int { plan?.course == .lose ? 8500 : 7000 }

  func advice(sleep: Vital, steps: Vital, at now: Date) -> [Advice] {
    guard let plan else { return [] }
    var all: [Advice] = []
    let weighed = weighings.last.map { Int(now.timeIntervalSince($0.at) / Self.day) }
    if weighed ?? 7 >= 7 { all.append(.weigh(days: weighed)) }
    let eaten = average(at: now)
    if let eaten, eaten.protein < Double(plan.protein) * 0.85 {
      all.append(.protein(average: Int(eaten.protein), target: plan.protein))
    }
    if let hours = sleep.average(7, at: now), hours < 7 { all.append(.sleep(hours: hours)) }
    if let average = steps.average(7, at: now), average < Double(stepGoal) {
      all.append(.steps(average: Int(average), target: stepGoal))
    }
    if let fibre = eaten?.fibre, fibre < Double(plan.fibre) * 0.75 {
      all.append(.fibre(average: Int(fibre), target: plan.fibre))
    }
    return all
  }
}
