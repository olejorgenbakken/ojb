import Foundation

/// What becomes of one session, so it can be seen before anything is changed.
nonisolated struct Fitting: Identifiable, Sendable {
  struct Part: Identifiable, Sendable {
    /// No sets before means that it is new, and none after that it is left out.
    var id: String, from: Int, to: Int
  }
  var id: Int
  /// What the session was called, and what it will be. Nothing when there was or will be none.
  var was: String?, name: String?
  var from: Int, to: Int, parts: [Part]
}

/// Makes the sessions do the most for the goal in the time there is.
///
/// Growth follows the square root of the sets in a week (10.1007/s40279-025-02344-w), so what a
/// set is worth can be worked out, and so can what is lost for each second saved.
nonisolated struct Fit {
  var minutes: Int
  /// What comes first counts three times as much.
  var areas: Set<Area>

  static let usual = 60
  static let lengths = 30...90

  /// Under four sets a week, no growth can be counted on. Over eighteen, more gives little.
  private static let least = 4.0
  private static let most = 18.0
  /// From thirty sets a week it takes over twelve more to see any difference.
  private static let full = 30.0
  /// What moves sets from one muscle to another leaves both here or above, where each set does most.
  private static let steady = 5.0
  private static let muscles = Area.allCases.map { (area: $0, group: Set([$0.rawValue])) }
  private func weight(_ area: Area) -> Double { areas.contains(area) ? 3 : 1 }

  /// The week that is best for the goal, how far it is over the time, and what it is worth.
  /// Nothing when a muscle would get too little, or what comes first less than in the usual week.
  func best(_ week: [Workout], usual: [Workout]?) -> (week: [Workout], over: Double, worth: Double)?
  {
    guard volumes(week).allSatisfy({ $0 >= Self.least }) else { return nil }
    // The usual week as it would be cut or filled without anything else coming first.
    let known = Fit(minutes: minutes, areas: Aim.usual).sized(usual ?? week)
    let floor = firsts(volumes(known))
    let isEnough = { (week: [Workout]) in zip(floor, firsts(volumes(week))).allSatisfy(<=) }
    var week = traded(sized(week), floor: floor)
    if usual == nil, !isEnough(week) { week = traded(known, floor: floor) }
    guard isEnough(week) else { return nil }
    let over = week.reduce(0) { max($0, $1.seconds - Double(minutes * 60)) }
    let now = volumes(week)
    // Taking from what was not asked about has a price, so no more is changed than it takes.
    let lost = zip(Self.muscles, zip(volumes(usual ?? week), now)).reduce(0) {
      $0 + (areas.contains($1.0.area) ? 0 : max(0, $1.1.0 - $1.1.1))
    }
    return (week, over, worth(now) + held(week) - lost / 10)
  }

  /// The sessions with sets taken away or added, where none means that an exercise is left out.
  private func sized(_ week: [Workout]) -> [Workout] {
    var week = week
    let limit = Double(minutes * 60)
    let isOver = week.map { $0.seconds > limit }
    let whole = week.map { $0.entries.map(\.sets) }
    while let best = best(
      of: week, where: { $0.seconds > limit }, cuts,
      isAllowed: { old, new in
        zip(old, new).allSatisfy { $1 >= min(Self.least, $0) }
      }, by: { $0.worth / $0.time < $1.worth / $1.time }, over: limit)
    {
      week[best.session] = best.workout
    }
    // A whole exercise may have saved more than was needed, and then some of it comes back.
    while let best = best(
      of: week, where: { isOver[$0.plan] },
      { workout in
        additions(workout).filter { new in
          zip(new.entries, whole[workout.plan]).allSatisfy { $0.sets <= $1 }
        }
      }, isAllowed: { _, _ in true }, by: { $0.worth / $0.time > $1.worth / $1.time }, limit: limit)
    {
      week[best.session] = best.workout
    }
    // The plans are made for an hour. With more than that, there is room for more.
    guard minutes > Self.usual else { return week }
    while let best = best(
      of: week, where: { !isOver[$0.plan] }, additions,
      isAllowed: { old, new in
        zip(old, new).allSatisfy { $1 <= max(Self.most, $0) }
      }, by: { $0.worth / $0.time > $1.worth / $1.time }, limit: limit)
    {
      week[best.session] = best.workout
    }
    return week
  }
  /// Moves sets within each session to what comes first, one round at a time.
  private func traded(_ week: [Workout], floor: [Double]) -> [Workout] {
    guard areas != Aim.usual else { return week }
    var week = week
    while true {
      let old = volumes(week)
      let now = worth(old)
      var best: (session: Int, workout: Workout, gain: Double)?
      for (index, workout) in week.enumerated() {
        let (before, limit) = (volumes([workout]), max(workout.seconds, Double(minutes * 60)))
        for less in rounds(workout, isTrade: true) {
          for choice in additions(less) where choice.seconds <= limit {
            let after = volumes([choice])
            let new = old.indices.map { old[$0] - before[$0] + after[$0] }
            let isFine =
              zip(old, new).allSatisfy {
                $1 >= min(Self.steady, $0) && $1 <= max(Self.most, $0)
              }
              && zip(zip(firsts(old), firsts(new)), floor).allSatisfy { $0.1 >= min($0.0, $1) }
            let gain = worth(new) - now
            guard isFine, gain > max(best?.gain ?? 0, 0.1) else { continue }
            best = (index, choice, gain)
          }
        }
      }
      guard let best else { return week }
      week[best.session] = best.workout
    }
  }

  private struct Choice {
    var session: Int, workout: Workout, worth: Double, time: Double
  }
  private func best(
    of week: [Workout], where isOpen: (Workout) -> Bool, _ choices: (Workout) -> [Workout],
    isAllowed: ([Double], [Double]) -> Bool, by isBetter: (Choice, Choice) -> Bool,
    limit: Double = .infinity, over: Double = 0
  ) -> Choice? {
    let old = volumes(week)
    let (oldWorth, oldHeld) = (worth(old), held(week))
    var best: Choice?
    for (index, workout) in week.enumerated() where isOpen(workout) {
      let (before, seconds) = (volumes([workout]), workout.seconds)
      for choice in choices(workout) where choice.seconds <= limit {
        // Only this session changes, so only this session is counted again.
        let after = volumes([choice])
        let new = old.indices.map { old[$0] - before[$0] + after[$0] }
        guard isAllowed(old, new) else { continue }
        var changed = week
        changed[index] = choice
        let found = Choice(
          session: index, workout: choice,
          worth: abs(oldWorth - worth(new)) + abs(oldHeld - held(changed)),
          // Saving more than what is needed is worth nothing.
          time: min(abs(seconds - choice.seconds), seconds - over))
        if best.map({ isBetter(found, $0) }) ?? true { best = found }
      }
    }
    return best
  }
  private func volumes(_ week: [Workout]) -> [Double] {
    let entries = week.flatMap(\.entries)
    return Self.muscles.map { muscle in
      entries.reduce(0) { $0 + Double($1.sets) * $1.lift.share(of: muscle.group) }
    }
  }
  /// The sets each muscle that comes first gets.
  private func firsts(_ volumes: [Double]) -> [Double] {
    zip(Self.muscles, volumes).filter { areas.contains($0.0.area) }.map(\.1)
  }
  private func worth(_ volumes: [Double]) -> Double {
    zip(Self.muscles, volumes).reduce(0) {
      $0 + weight($1.0.area) * min($1.1, Self.full).squareRoot()
    }
  }
  /// The minutes a week each side is stretched, on the same curve. No study compares the two, so
  /// that they weigh the same is a choice.
  private func held(_ week: [Workout]) -> Double {
    var minutes: [String: Double] = [:]
    for entry in week.flatMap(\.entries) where entry.lift.way == .stretch {
      minutes[entry.lift.id, default: 0] += Double(entry.sets) * entry.lift.work / 120
    }
    return minutes.values.sorted().reduce(0) { $0 + $1.squareRoot() }
  }

  /// One round less, or one exercise less. The first in a session is what it is built around, so it
  /// is never left out, even if warming up makes it slow. What the goal is about stays: every fast
  /// set, and three heavy ones (the ACSM position stand of 2026 says two or three).
  private func cuts(_ workout: Workout) -> [Workout] {
    let without = workout.entries.indices.compactMap { index -> Workout? in
      let entry = workout.entries[index]
      guard index > 0, entry.lift.way == nil, entry.sets > 0 else { return nil }
      var new = workout
      new.entries[index].sets = 0
      return new
    }
    return rounds(workout) + without
  }
  /// What is trained heavy, fast or held is never given away for something else.
  private func rounds(_ workout: Workout, isTrade: Bool = false) -> [Workout] {
    units(workout).compactMap { unit in
      if isTrade, unit.contains(where: { workout.entries[$0].lift.way != nil }) { return nil }
      var new = workout
      for index in unit {
        let step = workout.entries[index].lift.way == .stretch ? 2 : 1
        new.entries[index].sets -= step
        guard new.entries[index].sets >= fewest(workout.entries[index].lift) else { return nil }
      }
      return new
    }
  }
  private func fewest(_ lift: Lift) -> Int {
    switch lift.way {
    case .fast: .max
    case .heavy: 3
    case .stretch, nil: 2
    }
  }
  /// One round more, up to five.
  private func additions(_ workout: Workout) -> [Workout] {
    units(workout).compactMap { unit in
      guard unit.allSatisfy({ workout.entries[$0].lift.way == nil && workout.entries[$0].sets < 5 })
      else { return nil }
      var new = workout
      for index in unit { new.entries[index].sets += 1 }
      return new
    }
  }
  /// What is done in turn changes together, so nobody waits for the other half of a pair.
  private func units(_ workout: Workout) -> [[Int]] {
    let kept = workout.entries.indices.filter { workout.entries[$0].sets > 0 }
    return kept.compactMap { index in
      guard let letter = workout.entries[index].together else { return [index] }
      let unit = kept.filter { workout.entries[$0].together == letter }
      return unit.first == index ? unit : nil
    }
  }
}

nonisolated extension Log {
  /// The goal with the week that does the most for it in the time there is. Nothing is changed
  /// before it is chosen.
  func fitted(_ aim: Aim, in library: [String: Exercise], now: Date) -> Aim {
    let fit = Fit(minutes: aim.minutes ?? Fit.usual, areas: aim.areas)
    let weeks = Program.weeks(for: aim)
    var made: [Int: [Plan: Workout]] = [:]
    var usual: [Workout]?
    var best: (plans: [Plan], over: Double, worth: Double)?
    for week in weeks {
      var new = aim
      new.fitted = week
      let whole = settled(new)
      let sessions = week.indices.map { at in
        if let session = made[at]?[week[at]] { return session }
        let session = whole.session(at, in: library, now: now)
        made[at, default: [:]][week[at]] = session
        return session
      }
      guard let done = fit.best(sessions, usual: usual) else { continue }
      usual = usual ?? sessions
      // Another week has to be clearly better, or what is known stays.
      if let best, (done.over, -done.worth * 0.995) >= (best.over, -best.worth) { continue }
      best = (whole.plans(with: done.week, in: library), done.over, done.worth)
    }
    var aim = aim
    aim.fitted = best.flatMap { $0.plans == weeks[0] ? nil : $0.plans }
    return aim
  }
  private func plans(with week: [Workout], in library: [String: Exercise]) -> [Plan] {
    zip(plans, week).map { plan, workout in
      var plan = plan
      // An exercise the library does not have is in no session.
      let ids = parts(of: workout.plan).map(\.id)
      let known = plan.parts.indices.filter { library[ids[$0]] != nil }
      for (at, entry) in zip(known, workout.entries) { plan.parts[at].sets = entry.sets }
      plan.parts.removeAll { $0.sets == 0 }
      for at in plan.parts.indices {
        let letter = plan.parts[at].together
        if plan.parts.count(where: { $0.together == letter }) == 1 { plan.parts[at].together = nil }
      }
      return plan
    }
  }

  /// Whether there is nothing to gain from making the plan again.
  func isFitted(_ aim: Aim, in library: [String: Exercise], now: Date) -> Bool {
    guard self.aim.asks(aim), pending.isEmpty else { return false }
    let longest = outlook(self.aim, in: library, now: now).minutes
    return longest <= aim.minutes ?? Fit.usual
      || fitted(aim, in: library, now: now).fitted == self.aim.fitted
  }
  /// The swaps that wait for an answer and still have something to swap.
  var pending: [Change] {
    changes.filter {
      guard $0.answer == .waiting, ($0.goal ?? .size) == aim.goal,
        case .swap(let plan, let from, _) = $0.kind
      else { return false }
      return parts(of: plan).contains { $0.id == from }
    }
  }
  /// Follows a goal, with the swaps that wait, as one change that can be undone.
  mutating func follow(_ aim: Aim, at now: Date) {
    var new = aim
    new.since = now
    new.minutes = aim.minutes ?? Fit.usual
    let old = chosen
    let waiting = pending.map(\.id)
    chosen = new
    let swaps = pending.map(\.id)
    for at in changes.indices where swaps.contains(changes[at].id) {
      (changes[at].answer, changes[at].date) = (.yes, now)
    }
    // There is nothing left to swap, so there is nothing to ask about.
    changes = changes.filter { swaps.contains($0.id) || !waiting.contains($0.id) }
    changes.append(
      Change(date: now, kind: .plan(from: old, to: new, swaps: swaps), answer: .yes, goal: new.goal)
    )
  }
  /// Takes a change back, or does it again.
  mutating func answer(_ id: UUID, _ answer: Change.Answer, at now: Date) {
    guard let at = changes.firstIndex(where: { $0.id == id }) else { return }
    changes[at].answer = answer
    guard case .plan(let from, let to, let swaps) = changes[at].kind else {
      if answer == .yes { changes[at].date = now }
      return
    }
    chosen = answer == .yes ? to : from ?? Aim()
    chosen!.since = now
    for at in changes.indices where swaps.contains(changes[at].id) {
      changes[at].answer = answer == .yes ? .yes : .waiting
    }
  }

  /// What a goal would change in each session, compared with the plan that is followed.
  func fittings(_ aim: Aim, in library: [String: Exercise], now: Date) -> [Fitting] {
    var next = self
    next.follow(aim, at: now)
    let (old, new) = (settled(self.aim), next.settled(next.aim))
    let all = 0..<max(old.plans.count, new.plans.count)
    func minutes(_ log: Log, _ plan: Int) -> Int {
      plan < log.plans.count ? log.session(plan, in: library, now: now).minutes : 0
    }
    return all.compactMap { plan in
      let (was, will) = (old.parts(of: plan), new.parts(of: plan))
      let parts =
        will.compactMap { part -> Fitting.Part? in
          let from = was.first { $0.id == part.id }?.sets ?? 0
          return from == part.sets ? nil : .init(id: part.id, from: from, to: part.sets)
        }
        + was.filter { part in !will.contains { $0.id == part.id } }.map {
          .init(id: $0.id, from: $0.sets, to: 0)
        }
      guard !parts.isEmpty else { return nil }
      return Fitting(
        id: plan, was: plan < old.plans.count ? old.plans[plan].name : nil,
        name: plan < new.plans.count ? new.plans[plan].name : nil,
        from: minutes(old, plan), to: minutes(new, plan), parts: parts)
    }
  }
  /// The log with a goal, and without what passes: pain and an easy week make any plan look small.
  func settled(_ aim: Aim) -> Log {
    var log = self
    log.chosen = aim
    log.pains = []
    log.changes = log.changes.filter {
      if case .easyWeek = $0.kind { false } else { true }
    }
    return log
  }
}
