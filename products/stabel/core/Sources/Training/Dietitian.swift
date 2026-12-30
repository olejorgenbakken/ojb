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
  struct Burned {
    var kcal: Double, isLearned: Bool
    /// How far chance alone moves it, as a standard deviation.
    var spread: Double
    /// The food that is written down is too little to explain the weight.
    var isShort = false
  }
  /// What is used in a day. It starts at the equation and moves to what the weight says: what was
  /// eaten, less what the body put on. Each counts by how sure it is.
  /// `forgets` is when what was learned before came from a weighing that was wrong.
  func burned(_ activity: Person.Activity, forgets: Bool = false, at now: Date) -> Burned? {
    guard let kg, let guess = person.burns(kg, activity, at: now) else { return nil }
    // Half of all are within a tenth of the equation at best (10.1038/s41598-024-66767-7).
    let doubt = guess * 0.1
    let before =
      plan.flatMap { plan in
        plan.isLearned && !forgets
          ? Burned(kcal: Double(plan.burned), isLearned: true, spread: doubt) : nil
      } ?? Burned(kcal: guess, isLearned: false, spread: doubt)
    // The first week of a new plan is mostly water.
    var from = now - 28 * Self.day
    if let chosen, chosen.course != .keep { from = max(from, chosen.since + 7 * Self.day) }
    let count = Int((now.timeIntervalSince(from) / Self.day).rounded())
    let days = count >= 14 ? wholeDays(count, before: now) : []
    // Two of three days are the least that speak for the days that are unknown.
    guard days.count >= 10, days.count * 3 >= count * 2, let slope = slope(from: from, to: now)
    else { return before }
    let eaten = days.reduce(0) { $0 + $1.eaten.kcal } / Double(days.count)
    let seen = eaten - slope.perDay * FoodPlan.perKg
    // The days that are unknown may have been a fifth more or less.
    let unknown = guess * 0.2 * (max(0, 1 / Double(days.count) - 1 / Double(count))).squareRoot()
    let noise = hypot(slope.error * FoodPlan.perKg, unknown)
    // Food that is not written down is far more usual than using this little
    // (10.3389/fendo.2019.00850), and a plan made from it would be too low. Half within a tenth is
    // a standard deviation of 15 %, and one who only uses less is not told to write down more.
    if guess - seen > Self.sure * hypot(guess * 0.15, noise) {
      var short = before
      short.isShort = true
      return short
    }
    let trust = doubt * doubt / (doubt * doubt + noise * noise)
    return Burned(
      kcal: guess * (1 - trust) + min(guess * 1.3, seen) * trust, isLearned: true,
      spread: trust * noise)
  }
  /// Standard deviations that chance passes one time in twenty.
  private static let sure = 2.0

  /// The lowest weight a plan goes to. It is where underweight begins, and higher for losing
  /// from 65 years, as more die under 23 then (10.3945/ajcn.113.068122).
  func lowest(_ course: FoodPlan.Course, at now: Date) -> Double? {
    let index = course == .lose && person.isOlder(at: now) ? 23 : 18.5
    return person.kg(index: index).map { ($0 * 2).rounded(.up) / 2 }
  }
  /// Nobody who is near underweight is helped to lose weight, nor one who can be harmed by it.
  func canLose(at now: Date) -> Bool {
    guard needsCare != true, let kg, let lowest = lowest(.lose, at: now) else { return false }
    return kg >= lowest + 1
  }
  /// What to begin with. The limits are our own judgement: a body mass index does not tell muscle
  /// from fat, so it can always be changed. From 65 years the index says too little to begin
  /// losing by.
  func suggested(for goal: Goal, at now: Date) -> FoodPlan.Course {
    guard let kg, let low = person.kg(index: 18.5), let normal = person.kg(index: 23),
      let high = person.kg(index: 27)
    else { return .keep }
    if kg < low { return .gain }
    if kg >= high, needsCare != true, !person.isOlder(at: now) { return .lose }
    return goal == .size && kg < normal ? .gain : .keep
  }
  func suggestedGoal(_ course: FoodPlan.Course, at now: Date) -> Double? {
    let lowest = lowest(course, at: now)
    guard let kg else { return nil }
    return switch course {
    case .keep: nil
    case .lose: max(lowest ?? 0, (kg * 0.95 * 2).rounded() / 2)
    case .gain: max(lowest ?? 0, (kg * 1.03 * 2).rounded() / 2)
    }
  }
  /// The food plan another training goal gives. Nothing when the food stays as it is, as it does
  /// for one who chose another course than the one that was suggested. It never begins or ends
  /// losing weight, which is about health and not about the training.
  func refitted(
    for goal: Goal, _ activity: Person.Activity, training: Double = 0, at now: Date
  ) -> FoodPlan? {
    guard isKept != true, needsCare != true, !person.isWaiting, let plan, let aim, aim != goal,
      plan.course != .lose
    else { return nil }
    let course = suggested(for: goal, at: now)
    guard course != .lose, course != plan.course else { return nil }
    let to = draft(
      course, goal: suggestedGoal(course, at: now), activity, training: training, at: now)
    guard course == .keep, let to, to.kcal < plan.kept.kcal, !mayLower(at: now) else { return to }
    return plan.kept
  }
  /// Lets the food follow a training goal, unless it was chosen to do something else.
  mutating func follow(_ goal: Goal, at now: Date) {
    if aim == nil, plan?.course != suggested(for: goal, at: now) { return }
    aim = goal
  }
  /// A plan for the food. Nothing when something it needs is unknown. `training` is the energy
  /// that goes to it in a day. Without `wishes`, those of the plan that is followed are kept.
  func draft(
    _ course: FoodPlan.Course, goal: Double?, _ activity: Person.Activity, training: Double = 0,
    forgets: Bool = false, wishes: FoodPlan.Wishes? = nil, at now: Date
  ) -> FoodPlan? {
    guard person.isAdult(at: now), let kg, let rests = person.rests(kg, at: now),
      let burned = burned(activity, forgets: forgets, at: now), course != .lose || canLose(at: now)
    else { return nil }
    let perDay = FoodPlan.perKg / 7
    let wishes = allowed(wishes ?? kept(for: course), course)
    let tempo = wishes?.tempo
    // The fastest kept lean mass in people who lift (10.1123/ijsnem.21.2.97). From 65 years it is
    // not offered, which is our own judgement.
    let share =
      tempo == .slower ? 0.0025 : tempo == .faster && !person.isOlder(at: now) ? 0.007 : 0.005
    let kcal =
      switch course {
      case .keep: burned.kcal
      // Half a percent a week when nothing else is chosen, and at most 500 kcal, as more costs lean mass
      // (10.1111/sms.14075).
      // Never under what is used at rest and in training, to stay clear of too little energy
      // (10.1136/bjsports-2023-106994). That limit is our own judgement.
      case .lose:
        max(min(rests + training, burned.kcal), burned.kcal - min(500, kg * share * perDay))
      // Faster gives more fat and little more muscle (10.1186/s40798-023-00651-y).
      case .gain:
        burned.kcal
          + (tempo == .slower
            ? 100 : tempo == .faster ? 300 : min(300, max(200, kg * 0.0025 * perDay)))
      }
    let held = course == .lose ? goal.map { max($0, lowest(.lose, at: now) ?? $0) } : goal
    return FoodPlan(
      course, goal: course == .keep ? nil : held, kcal: kcal, burned: burned.kcal,
      isLearned: burned.isLearned, kg: kg, person: person, since: now, wishes: wishes)
  }
  /// A date is for one goal, so it does not follow to another course.
  private func kept(for course: FoodPlan.Course) -> FoodPlan.Wishes? {
    var wishes = plan?.wishes
    if plan?.course != course { wishes?.by = nil }
    return wishes
  }
  /// Nobody who can be harmed by it gets figures or a date of their own to go by.
  private func allowed(
    _ wishes: FoodPlan.Wishes?, _ course: FoodPlan.Course
  ) -> FoodPlan.Wishes? {
    guard needsCare != true, var wishes else { return nil }
    if course == .keep { wishes.by = nil }
    return wishes
  }
  /// How many weeks a plan takes at its own pace. The energy that is burned is an estimate that can
  /// miss by enough to double it, so it is never said as a date.
  func weeks(_ plan: FoodPlan) -> Double? {
    guard needsCare != true, let goal = plan.goal, let kg, abs(plan.pace) >= 0.05 else {
      return nil
    }
    let weeks = (goal - kg) / plan.pace
    return weeks > 0 && weeks <= 52 ? weeks : nil
  }
  /// Takes the answer to what is asked before losing weight, a date and own figures. A yes ends all
  /// of them at once, and the plan is made again without.
  mutating func answer(
    needsCare: Bool, _ activity: Person.Activity, training: Double = 0, at now: Date
  ) {
    self.needsCare = needsCare
    guard needsCare, let plan, plan.course == .lose || plan.wishes != nil else { return }
    let isLosing = plan.course == .lose
    if let new = draft(
      isLosing ? .keep : plan.course, goal: isLosing ? nil : plan.goal, activity,
      training: training, at: now)
    {
      chosen = new
    } else {
      // Nothing can be made from what is known now, and the old figures must not stay.
      chosen = nil
    }
  }
  /// What the weight is likely to be on the date that was chosen, when that is too soon for the
  /// goal. Nothing when there is time enough. It is to the nearest half kilo that is reached.
  func likely(_ plan: FoodPlan, at now: Date) -> Double? {
    guard needsCare != true, let goal = plan.goal, let kg, let by = plan.wishes?.by, by > now
    else { return nil }
    let then = kg + plan.pace * by.timeIntervalSince(now) / Self.day / 7
    if plan.course == .lose {
      let half = (then * 2).rounded(.up) / 2
      return half > goal ? min(half, kg) : nil
    }
    let half = (then * 2).rounded(.down) / 2
    return half < goal ? max(half, kg) : nil
  }

  /// Changes the plan when the figures ask for it. The energy changes at most every two weeks, so
  /// that it can be seen what a change did. `isWeaker` is when the training has gone back. Nothing
  /// changes while a fact about the person has not been read again from Health. Another training
  /// goal does not wait for the two weeks.
  mutating func decide(
    _ activity: Person.Activity, training: Double = 0, isWeaker: Bool, for goal: Goal? = nil,
    at now: Date
  ) {
    guard isKept != true, !person.isWaiting, let plan, let kg else { return }
    if let goal {
      let to = refitted(for: goal, activity, training: training, at: now)
      follow(goal, at: now)
      if let to {
        // A goal that was changed back at once gives the old plan back.
        if let last = shifts.last, case .goal = last.reason, last.from.course == to.course,
          last.date > now - Self.day, canUndo(last), !last.isOff
        {
          set(last, isOff: true, at: now)
          aim = goal
          return
        }
        return shift(to, .goal(goal), at: now)
      }
    }
    // Nobody underweight goes on losing, whatever the goal is.
    if plan.course == .lose, isUnderweight,
      let to = draft(.keep, goal: nil, activity, training: training, at: now)
    {
      return shift(to.kcal >= plan.kcal ? to : plan.kept, .underweight, at: now)
    }
    if let goal = plan.goal, plan.course == .lose ? kg <= goal : kg >= goal,
      // One that was taken back is not made again.
      !shifts.contains(where: { $0.isOff && $0.reason == .reached(goal) }),
      let to = draft(.keep, goal: nil, activity, training: training, at: now)
    {
      // Ending to lose weight is never less food. Ending to gain takes away the extra food, and no
      // more than that when what is written down cannot be trusted.
      let least = plan.course == .lose ? plan.kcal : mayLower(at: now) ? 0 : plan.kept.kcal
      return shift(to.kcal >= least ? to : plan.kept, .reached(goal), at: now)
    }
    let since = chosen?.since ?? plan.since
    let last = max(since, shifts.last?.date ?? .distantPast)
    guard now.timeIntervalSince(last) >= 14 * Self.day else { return }
    // There is none close to the lowest weight, where falling too fast matters the most.
    let new = draft(plan.course, goal: plan.goal, activity, training: training, at: now)
    let isLearned = new?.isLearned ?? plan.isLearned
    let burned = new.flatMap { $0.isLearned ? $0.burned : nil } ?? plan.burned
    func to(_ kcal: Int) -> FoodPlan {
      FoodPlan(
        plan.course, goal: plan.goal, kcal: Double(kcal), burned: Double(burned),
        isLearned: isLearned, kg: kg, person: person, since: now,
        wishes: new?.wishes ?? plan.wishes)
    }
    // So fast costs muscle and can do harm, so it does not wait for what is burned to be learned.
    if plan.course == .lose, let fall = fall(at: now) {
      let more = min(plan.kcal + 250, burned)
      if more - plan.kcal >= 50 { return shift(to(more), .fast(fall.perWeek), at: now) }
    }
    guard let new, let spread = self.burned(activity, at: now)?.spread else { return }
    // It did not help to lose more slowly, so the weight is kept, but never with less food.
    if isWeaker, plan.course == .lose,
      shifts.contains(where: {
        $0.reason == .weaker && !$0.isOff && $0.date >= since
          && now.timeIntervalSince($0.date) >= 28 * Self.day
      }),
      !shifts.contains(where: {
        $0.isOff && $0.reason == .weaker && $0.to.course == .keep && $0.date >= since
      }),
      let to = draft(.keep, goal: nil, activity, training: training, at: now),
      to.kcal >= plan.kcal
    {
      return shift(to, .weaker, at: now)
    }
    if isWeaker, plan.course == .lose, burned - plan.kcal > 250 {
      return shift(to((burned + plan.kcal) / 2), .weaker, at: now)
    }
    // A smaller difference may be water and chance.
    guard new.isLearned, let was = pace(at: now),
      abs(Double(new.kcal - plan.kcal)) >= max(100, Self.sure * spread)
    else { return }
    // More food again while still getting weaker, never less.
    if isWeaker, new.kcal < plan.kcal { return }
    if new.kcal < plan.kcal, !mayLower(at: now) { return }
    let step = max(-250, min(250, new.kcal - plan.kcal))
    shift(to(plan.kcal + step), .pace(was: was, wanted: plan.pace), at: now)
  }
  /// Whether the targets there are now are those a day had. A plan that was changed later says nothing
  /// about the days before it.
  func hadTargets(on day: Date) -> Bool {
    guard let plan = chosen else { return false }
    let since = max(plan.since, shifts.last?.changed ?? .distantPast)
    return day >= Calendar.current.startOfDay(for: since)
  }
  var isUnderweight: Bool {
    guard let kg, let low = person.kg(index: 18.5) else { return false }
    return kg < low
  }
  /// What is not written down looks like food that is not needed. Less food is therefore not given
  /// when so little is written down that it is asked about, or where eating less can do harm.
  private func mayLower(at now: Date) -> Bool {
    needsCare != true && !isUnderweight && !signs(at: now).contains(.little)
  }
  /// What a body or a diary says that has to be looked at before anything else. The app sees a
  /// weight and never why it moved, so it names no illness.
  enum Sign: Hashable, Identifiable, Sendable {
    /// Under where underweight begins.
    case underweight
    /// Kilos a week, over three weeks. It is long when it has gone on for four more.
    case falling(perWeek: Double, isLong: Bool)
    /// Kilos lost in half a year with no plan to lose any.
    case unplanned(Double)
    /// Less is written down than the plan gives, on most days in two weeks.
    case little
    var id: Self { self }
  }
  /// The most important first. The limits are our own judgement, but for underweight.
  func signs(at now: Date) -> [Sign] {
    guard person.isAdult(at: now) else { return [] }
    var signs: [Sign] = []
    if kg != nil, let last = weighings.last?.at, now.timeIntervalSince(last) <= 14 * Self.day {
      if isUnderweight { signs.append(.underweight) }
      if let fall = fall(at: now) {
        signs.append(.falling(perWeek: fall.perWeek, isLong: fall.isLong))
      } else if let lost = lostUnplanned(at: now) {
        signs.append(.unplanned(lost))
      }
    }
    if let plan, isKept != true, needsCare != true, let chosen,
      // Days before a change were not eaten by the plan there is now.
      now.timeIntervalSince(max(chosen.since, shifts.last?.changed ?? .distantPast))
        >= 14 * Self.day,
      wholeDays(14, before: now, from: 1).count(where: { $0.eaten.kcal < Double(plan.kcal) * 0.75 })
        >= 10
    {
      signs.append(.little)
    }
    return signs
  }
  /// Losing more than one percent a week over three weeks, beyond chance and faster than planned.
  /// Most of the first week of a plan is water.
  private func fall(at now: Date) -> (perWeek: Double, isLong: Bool)? {
    guard let kg, now.timeIntervalSince(chosen?.since ?? .distantPast) >= 28 * Self.day
    else { return nil }
    let wanted = max(0, -(plan?.pace ?? 0))
    func perWeek(_ days: Double) -> Double? {
      let from = now - days * Self.day
      let known = weighings.filter { $0.at >= from && $0.at <= now }
      guard known.count >= 6, let first = known.first?.at, let last = known.last?.at,
        last.timeIntervalSince(first) >= (days - 7) * Self.day,
        let slope = slope(from: from, to: now)
      else { return nil }
      let pace = -slope.perDay * 7
      return pace > kg * 0.01 && pace - 2 * slope.error * 7 > wanted ? pace : nil
    }
    guard let pace = perWeek(21) else { return nil }
    let isOld = now.timeIntervalSince(chosen?.since ?? .distantPast) >= 56 * Self.day
    return (pace, isOld && perWeek(49) != nil)
  }
  /// Five percent in half a year. What was lost before there was a plan is not known to be unplanned,
  /// and what was lost while a plan was to lose it is not.
  private func lostUnplanned(at now: Date) -> Double? {
    guard let chosen, let kg, plan?.course != .lose else { return nil }
    let stopped = shifts.last { $0.from.course == .lose && $0.to.course != .lose }?.changed
    let from = max(chosen.since, stopped ?? .distantPast, now - 182 * Self.day)
    guard let most = trend.filter({ $0.date >= from }).map(\.value).max(), kg <= most * 0.95
    else { return nil }
    return most - kg
  }
  /// Works the plan out again when an earlier weighing was corrected, without waiting for the two
  /// weeks. The course and the goal stay. `date` is when the weighing was. The limits are our own
  /// judgement: a wrong figure can move what was learned by hundreds of kcal, and less food than
  /// before comes in the usual steps.
  mutating func correct(
    weighedAt date: Date, by kilos: Double? = nil, _ activity: Person.Activity,
    training: Double = 0, isWeaker: Bool, at now: Date
  ) {
    guard isKept != true, !person.isWaiting, let chosen, let kg else { return }
    // The goal was only reached by the wrong figure. It has to be gone, as one that is taken back is
    // not made again when the goal is reached.
    if let last = shifts.last, case .reached(let goal) = last.reason, !last.isOff,
      last.date >= max(chosen.since, now - 14 * Self.day)
    {
      let isLosing = last.from.course == .lose
      let then = trend.last { $0.date <= last.date }?.value ?? kg
      let isReached = { (kg: Double) in isLosing ? kg <= goal : kg >= goal }
      if !isReached(then), !isReached(kg), !isLosing || canLose(at: now) { shifts.removeLast() }
    }
    // The same when it was only the wrong figure that was underweight.
    if let last = shifts.last, last.reason == .underweight, canLose(at: now),
      let low = person.kg(index: 18.5), kg >= low,
      (trend.last { $0.date <= last.date }?.value ?? kg) >= low,
      last.date >= max(chosen.since, now - 14 * Self.day)
    {
      shifts.removeLast()
    }
    // So little moves nothing. What was learned meanwhile would be told as if it did.
    if let kilos, abs(kilos) < 1 { return }
    // More than one correction in a day is one change, from what the plan was before them.
    if let last = shifts.last, last.reason == .corrected, !last.isOff,
      Calendar.current.isDate(last.date, inSameDayAs: now)
    {
      shifts.removeLast()
    }
    guard let plan else { return }
    // `decide` does this one.
    if let goal = plan.goal, plan.course == .lose ? kg <= goal : kg >= goal { return }
    let forgets = date <= plan.since && date >= plan.since - 28 * Self.day
    guard
      let new = draft(
        plan.course, goal: plan.goal, activity, training: training, forgets: forgets, at: now),
      let spread = burned(activity, forgets: forgets, at: now)?.spread
    else { return }
    let more = new.kcal - plan.kcal
    let isEnough =
      new.isLearned
      ? Double(abs(more)) >= max(100, Self.sure * spread)
      : abs(more) >= 100 || abs(new.protein - plan.protein) >= 10
    guard isEnough, more >= 0 || !isWeaker && mayLower(at: now) else { return }
    let step = new.isLearned || plan.isLearned ? max(-250, more) : more
    let to = FoodPlan(
      plan.course, goal: plan.goal, kcal: Double(plan.kcal + step), burned: Double(new.burned),
      isLearned: new.isLearned, kg: kg, person: person, since: now, wishes: new.wishes)
    shift(to, .corrected, at: now)
  }
  private mutating func shift(_ to: FoodPlan, _ reason: Shift.Reason, at now: Date) {
    guard let plan else { return }
    shifts.append(Shift(date: now, from: plan, to: to, reason: reason, changed: now))
  }
  /// A change stands on the one before it, so only the last can be taken back. One that ends losing
  /// weight while underweight cannot.
  func canUndo(_ shift: Shift) -> Bool {
    isKept != true && shift.id == shifts.last?.id && shift.reason != .underweight
      && shift.date >= (chosen?.since ?? .distantFuture)
  }
  mutating func set(_ shift: Shift, isOff: Bool, at now: Date) {
    guard canUndo(shift) else { return }
    shifts[shifts.count - 1].isOff = isOff
    shifts[shifts.count - 1].changed = now
    if case .goal(let goal) = shift.reason { aim = isOff ? nil : goal }
  }

  /// More movement is not for the app to advise when a doctor should.
  func mayMove(at now: Date) -> Bool {
    needsCare != true && person.age(at: now) ?? 18 >= 18
  }
  /// Most of the gain comes by 7 000 a day (10.1016/s2468-2667(25)00164-1), and about 8 500 goes
  /// with keeping lost weight off (10.3390/ijerph23040522).
  var mostSteps: Int { plan?.course == .lose ? 8500 : 7000 }
  /// The steps to go for now. For one who walks less it is what was reached on four of ten days in
  /// the two weeks before this one, as a goal that follows what is done gave more steps than one
  /// that stands still (10.1371/journal.pone.0082901).
  func stepGoal(_ steps: Vital, at now: Date) -> Int {
    let old = steps.values(14, at: now, skipping: 7).sorted()
    guard old.count >= 7 else { return mostSteps }
    let reached = old[Int((Double(old.count) * 0.6).rounded(.up)) - 1]
    return min(mostSteps, max(1000, (Int(reached / 500) + 1) * 500))
  }

  /// Hours. Those whose bedtime moved more had about twice the heart disease of those it moved up
  /// to half an hour for (10.1016/j.jacc.2019.12.054). It goes with it, and may not be the cause.
  static let irregular = 1.5

  /// What would help, the most important first. Pulse and variation are never a reason, as too
  /// little is known about training by them. What is not known gives no advice, and what is known
  /// gives it with no plan for food too.
  func advice(
    sleep: Vital, bed: Vital, steps: Vital, cardio: Cardio, _ log: Log,
    _ activity: Person.Activity, at now: Date
  ) -> [Advice] {
    // The sources are for adults.
    guard person.age(at: now) ?? 18 >= 18 else { return [] }
    let mayMove = mayMove(at: now)
    var all: [Advice] = []
    if plan != nil {
      if burned(activity, at: now)?.isShort == true { all.append(.unwritten) }
      let weighed = weighings.last.map { Int(now.timeIntervalSince($0.at) / Self.day) }
      if weighed ?? 7 >= 7 { all.append(.weigh(days: weighed)) }
    }
    // Strength takes two days a week (10.1249/mss.0000000000003897). One who has just begun, or
    // hurts, is not told to do more.
    let sessions = log.workouts.count { $0.began > now - 7 * Self.day }
    if mayMove, sessions < 2, !log.pains.contains(where: { $0.counts(at: now) }),
      log.workouts.contains(where: { $0.began < now - 14 * Self.day })
    {
      all.append(.train(sessions: sessions))
    }
    let eaten = average(at: now)
    if let plan, let eaten, eaten.protein < Double(plan.protein) * 0.85 {
      all.append(.protein(average: Int(eaten.protein), target: plan.protein))
    }
    if let hours = sleep.average(7, at: now, withToday: true), hours < 7 {
      all.append(.sleep(hours: hours))
    } else if let spread = bed.spread(at: now), spread > Self.irregular {
      all.append(.bedtime(minutes: Int((spread * 60).rounded())))
    }
    if mayMove, cardio.isKnown(at: now), cardio.counted(at: now) < cardio.goal(at: now) {
      all.append(
        .cardio(minutes: cardio.counted(at: now), target: cardio.goal(at: now)))
    }
    let stepGoal = stepGoal(steps, at: now)
    if mayMove, let average = steps.average(7, at: now), average < Double(stepGoal) {
      all.append(.steps(average: Int(average), target: stepGoal))
    }
    // Nothing is said when much of the food does not say its fibre.
    let (bites, days) = week(at: now)
    let fibre = Intake.fibre(in: bites)
    if let plan, eaten != nil, fibre.known >= 0.9 {
      let average = fibre.amount / Double(days)
      if average < Double(plan.fibre) * 0.75 {
        all.append(.fibre(average: Int(average), target: plan.fibre))
      }
    }
    return all
  }
}
