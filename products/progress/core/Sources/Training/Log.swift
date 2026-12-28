import Foundation

/// Something the app decided or asks about, so that it can be told and undone.
nonisolated struct Change: Codable, Identifiable, Hashable, Sendable {
  enum Kind: Codable, Hashable, Sendable {
    case swap(plan: Int, from: String, to: String)
    case easyWeek(until: Date)
    /// A new goal or a plan made again, with the swaps that were done at the same time.
    case plan(from: Aim?, to: Aim, swaps: [UUID])
  }
  var id = UUID()
  var date: Date, kind: Kind
  /// An exercise is only swapped when the one who trains says yes.
  var answer = Answer.waiting
  enum Answer: String, Codable, Sendable { case waiting, yes, no }
  /// The goal it was made for. Nothing means size, which was the only one at first.
  var goal: Goal?
}

/// Where it hurts, told on the body. It counts for a week, and then it is forgotten.
nonisolated struct Pain: Codable, Hashable, Sendable {
  enum Level: Int, Codable, CaseIterable, Comparable, Sendable {
    case mild, moderate, strong
    static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue }
  }
  /// As the body calls it: "deltoids", "knees".
  var part: String
  var isLeft: Bool?
  var level: Level
  var at: Date
  var isGone = false

  static let lasts: TimeInterval = 7 * 86_400
  func counts(at now: Date) -> Bool { !isGone && now.timeIntervalSince(at) < Self.lasts }

  /// No exercise trains a knee, but some train what pulls on it and more of them bend it.
  fileprivate var muscles: Set<String> { part == "knees" ? ["quadriceps"] : [part] }

  /// Mild pain takes weight off. Moderate pain leaves out what trains it, and strong pain leaves
  /// out everything that uses it.
  func effect(on lift: Lift) -> Effect {
    let trains = !muscles.isDisjoint(with: lift.main)
    let helps =
      !muscles.isDisjoint(with: lift.helps)
      || part == "knees" && lift.way != .stretch && lift.bends?.contains("knee") == true
      || part == "lower-back" && lift.way != .stretch && lift.isHardOnBack == true
    guard trains || helps else { return .none }
    switch level {
    case .mild: return .lighter
    case .moderate: return trains ? .out : .lighter
    case .strong: return .out
    }
  }
  enum Effect: Int, Comparable, Sendable {
    case none, lighter, out
    static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue }
  }
}

/// Everything that has been trained, and what follows from it.
nonisolated struct Log: Codable, Hashable, Sendable {
  var workouts: [Workout] = []
  var changes: [Change] = []
  var pains: [Pain] = []
  var active: Workout?
  /// The one that was ended or thrown away last, so an old copy from the other device stays gone.
  var closed: UUID?
  /// The goal. Files from before there was a choice have none.
  var chosen: Aim?
  /// The places there are to train, and the one that is used now. Older files have none.
  var places: [Spot]?
  var here: UUID?
  /// The place the device last said it was at.
  var seen: UUID?

  private static let day: TimeInterval = 86_400

  /// The times an exercise was done hard. What was fast or held says nothing about strength.
  func history(of id: String) -> [Exposure] {
    workouts.compactMap { workout in
      let entries = workout.entries.filter { $0.lift.id == id && $0.lift.isHard }
      let sets = entries.flatMap(\.working)
      return sets.isEmpty
        ? nil
        : Exposure(
          date: workout.began, sets: sets, isEasy: workout.isEasy, way: entries[0].lift.way,
          limit: entries[0].lift.weights.flatMap { weights in
            sets.contains { $0.kg >= weights.to } ? weights.to : nil
          })
    }
  }

  /// The times an exercise can be compared by, over eight weeks. Easy ones and ones done in another
  /// way say nothing about getting stronger.
  func progress(of lift: Lift, until now: Date) -> [Exposure] {
    history(of: lift.id).filter {
      !$0.isEasy && $0.date > now - 56 * Self.day && $0.way == lift.way
    }
  }
  /// The months with a session, the last one first.
  func months(in calendar: Calendar = .current) -> [Month] {
    let all = Dictionary(grouping: workouts) {
      calendar.dateInterval(of: .month, for: $0.began)?.start ?? $0.began
    }
    return all.map { Month(start: $0.key, workouts: $0.value) }.sorted { $0.start > $1.start }
  }

  /// The plan after the one done last.
  var nextPlan: Int { workouts.last.map { ($0.plan + 1) % plans.count } ?? 0 }

  func isEasy(at now: Date) -> Bool {
    changes.contains {
      if case .easyWeek(let until) = $0.kind {
        return $0.answer == .yes && $0.date <= now && now < until
      }
      return false
    }
  }
  /// The exercises of a plan after the swaps that still stand. Each goal has its own.
  func parts(of plan: Int) -> [Plan.Part] {
    plans[plan].parts.map { part in
      var part = part
      for change in changes where change.answer == .yes && (change.goal ?? .size) == aim.goal {
        if case .swap(plan, part.id, let to) = change.kind { part.id = to }
      }
      return part
    }
  }

  /// What pain does to an exercise now.
  func effect(on lift: Lift, at now: Date) -> Pain.Effect {
    pains.filter { $0.counts(at: now) }.map { $0.effect(on: lift) }.max() ?? .none
  }
  mutating func hurts(_ pain: Pain) {
    pains.removeAll { $0.part == pain.part && $0.isLeft == pain.isLeft }
    pains.append(pain)
    active?.changed = pain.at
    guard var workout = active, !workout.isOver else { return }
    if !pain.isGone { workout.leaveOut(at: pain.at) { pain.effect(on: $0) == .out } }
    // The weights that are left today go down, or back up when it is gone.
    for index in workout.entries.indices where workout.entries[index].done.isEmpty {
      let lift = workout.entries[index].lift
      guard pain.effect(on: lift) != .none else { continue }
      let warmups = workout.entries[index].start.warmups
      workout.entries[index].start = start(lift, now: pain.at)
      workout.entries[index].start.warmups = min(warmups, workout.entries[index].start.warmups)
    }
    active = workout
  }

  /// The next session, with every weight decided. When pain takes most of one, the next comes first.
  func next(in library: [String: Exercise], now: Date) -> Workout {
    let count = plans.count
    func trains(_ way: Way?) -> Bool { way != .stretch }
    let all = (0..<count).map { session((nextPlan + $0) % count, in: library, now: now) }
    return all.first { workout in
      workout.entries.count { trains($0.lift.way) } * 2
        >= plans[workout.plan].parts.count { trains($0.way) }
    }
      ?? all.max { $0.entries.count < $1.entries.count }!
  }
  func session(_ plan: Int, in library: [String: Exercise], now: Date) -> Workout {
    let easy = isEasy(at: now)
    var warm: Set<String> = []
    let entries = zip(plans[plan].parts, parts(of: plan)).compactMap {
      original, part -> Workout.Entry? in
      let id = fitted(part.id, in: plan, library)
      guard let exercise = library[id] else { return nil }
      let lift = spot.lift(exercise, part.way)
      guard effect(on: lift, at: now) < .out else { return nil }
      let start = start(
        lift, replacing: nearest(lift, id == part.id ? original.id : part.id, in: library),
        now: now)
      var entry = Workout.Entry(
        lift: lift, sets: easy && part.way != .stretch ? (part.sets + 1) / 2 : part.sets,
        together: part.together,
        start: start)
      // A muscle that has been warmed up is warm.
      if !warm.isDisjoint(with: lift.main) { entry.start.warmups = min(1, start.warmups) }
      warm.formUnion(lift.main)
      return entry
    }
    return Workout(
      name: plans[plan].name, plan: plan, began: now, changed: now, isEasy: easy,
      entries: entries)
  }
  /// What says most about how strong someone is in an exercise they have not done: the one it
  /// replaces, or the last with the same movement.
  private func nearest(_ lift: Lift, _ original: String, in library: [String: Exercise]) -> Lift? {
    if original != lift.id { return library[original].map { Lift($0) } }
    // A small exercise starts light and finds its weight in a set or two.
    guard lift.isCompound, history(of: lift.id).isEmpty, let movement = library[lift.id]?.movement
    else {
      return nil
    }
    return workouts.reversed().lazy.flatMap(\.entries).map(\.lift).first {
      $0.isHard && library[$0.id]?.movement == movement && Swap.guess(lift, from: $0, at: 1) != nil
    }
  }
  func start(_ lift: Lift, replacing old: Lift? = nil, now: Date) -> Workout.Start {
    var guess: Double?
    if let old, old.id != lift.id, let kg = history(of: old.id).last?.sets.map(\.kg).max() {
      guess = Swap.guess(lift, from: old, at: kg)
    }
    let isLight = isEasy(at: now) || effect(on: lift, at: now) == .lighter
    let target = Coach.start(lift, history(of: lift.id), now: now, isEasy: isLight, guess: guess)
    var gain = 0.0
    if case .up(let kg) = target.reason { gain = kg }
    return .init(
      kg: target.kg, reps: target.reps, isFirst: target.reason == .first,
      warmups: Coach.warmup(lift, to: target.kg).count, gain: gain,
      isNewWay: target.reason == .newWay ? true : nil)
  }

  /// Ends the session. One without a set is not kept.
  mutating func end(at now: Date, in library: [Exercise]) {
    guard var workout = active else { return }
    active = nil
    closed = workout.id
    workout.entries.removeAll { $0.working.isEmpty }
    guard !workout.entries.isEmpty else { return }
    (workout.ended, workout.changed, workout.at) = (now, now, 0)
    (workout.restFrom, workout.restUntil) = (nil, nil)
    workouts.append(workout)
    decide(after: workout, now: now, in: library)
  }

  /// The times when the weights there were did not decide.
  private func free(of id: String) -> [Exposure] { history(of: id).filter { $0.limit == nil } }
  /// Changes the program when the figures ask for it.
  private mutating func decide(after workout: Workout, now: Date, in library: [Exercise]) {
    guard !workout.isEasy else { return }
    let ids = Set(workouts.suffix(10).flatMap { $0.entries.map(\.lift.id) })
    if Coach.needsEasyWeek(ids.map(free), now: now) {
      changes.append(Change(date: now, kind: .easyWeek(until: now + 7 * Self.day), answer: .yes))
      return
    }
    // A question that no longer has a reason is not asked.
    changes = changes.filter {
      guard case .swap(_, let from, _) = $0.kind, $0.answer == .waiting else { return true }
      return Coach.standsStill(free(of: from))
    }
    // One at a time, so it can be seen what helped.
    let recent = changes.contains {
      if case .swap = $0.kind {
        return $0.answer == .waiting || now.timeIntervalSince($0.date) < 7 * Self.day
      }
      return false
    }
    guard !recent else { return }
    // What has been asked about before stays out: a swap may be undone, and each needs its own place.
    let used = Set(
      (Program.plans(for: aim) + plans).flatMap { $0.parts.map(\.id) }
        + changes.flatMap { change -> [String] in
          if case .swap(_, let from, let to) = change.kind { [from, to] } else { [] }
        })
    // The plan is made for where there is most to train with, and a journey does not change it.
    let usual = spots.filter { $0.kind == .gym }.max { $0.has.count < $1.has.count } ?? .gym
    for part in parts(of: workout.plan)
    // The heavy and the fast ones stay: strength is best at what was trained.
    where part.way == nil && Coach.standsStill(free(of: part.id)) {
      let kept = changes.contains {
        if case .swap(workout.plan, part.id, _) = $0.kind {
          return now.timeIntervalSince($0.date) < 42 * Self.day
        }
        return false
      }
      guard !kept, let old = library.first(where: { $0.id == part.id }),
        // The same movement on the same equipment is no change.
        let new = Swap.others(
          for: old, in: library, without: used, onlyOtherEquipment: false, at: usual
        )
        .map(\.exercise).first(where: { $0.family != old.family || $0.load != old.load })
      else { continue }
      changes.append(
        Change(
          date: now, kind: .swap(plan: workout.plan, from: old.id, to: new.id), goal: aim.goal))
      return
    }
  }

  /// Joins what another device has. The one changed last wins.
  mutating func merge(_ other: Log) {
    for workout in other.workouts {
      if let at = workouts.firstIndex(where: { $0.id == workout.id }) {
        if workout.changed > workouts[at].changed { workouts[at] = workout }
      } else {
        workouts.append(workout)
      }
    }
    workouts.sort { $0.began < $1.began }
    for change in other.changes {
      if let at = changes.firstIndex(where: { $0.id == change.id }) {
        if change.answer == .no || changes[at].answer == .waiting {
          changes[at].answer = change.answer
        }
      } else {
        changes.append(change)
      }
    }
    changes.sort { $0.date < $1.date }
    if let theirs = other.chosen, theirs.since > aim.since { chosen = theirs }
    for spot in other.places ?? [] {
      let mine = places?.first { $0.id == spot.id }
      if spot.changed > mine?.changed ?? .distantPast { save(spot, at: spot.changed) }
    }
    for pain in other.pains {
      let mine = pains.firstIndex { $0.part == pain.part && $0.isLeft == pain.isLeft }
      if let mine {
        if pain.at > pains[mine].at { pains[mine] = pain }
      } else {
        pains.append(pain)
      }
    }
    if let theirs = other.active, theirs.id != closed,
      active.map({ theirs.changed > $0.changed }) ?? true
    {
      active = theirs
    }
    let over = Set(workouts.map(\.id)).union([other.closed].compactMap(\.self))
    if let id = active?.id, over.contains(id) { active = nil }
  }
}

nonisolated extension [Exposure] {
  /// How much stronger the last time was than the first, in whole kilos. The ends are rounded first,
  /// so that it is the difference between the two as they are shown.
  var gain: Int? {
    guard count > 1, let first, let last else { return nil }
    return Int(last.strength.rounded()) - Int(first.strength.rounded())
  }
}

nonisolated struct Month: Hashable, Sendable {
  var start: Date, workouts: [Workout]
  /// Counted as in `Log.sets(of:)`, but only from sessions that are over.
  func sets(of group: Set<String>) -> Double {
    workouts.flatMap(\.entries).reduce(0) {
      $0 + Double($1.working.count) * $1.lift.share(of: group)
    }
  }
}
nonisolated extension [Month] {
  /// The one to show first. During the first week that is the month that just ended.
  func likely(at now: Date, in calendar: Calendar = .current) -> Month? {
    guard count > 1, calendar.component(.day, from: now) <= 7,
      calendar.isDate(self[0].start, equalTo: now, toGranularity: .month),
      let before = calendar.date(byAdding: .month, value: -1, to: self[0].start),
      calendar.isDate(self[1].start, equalTo: before, toGranularity: .month)
    else { return first }
    return self[1]
  }
}

/// Figures for the charts.
nonisolated extension Log {
  /// Hard sets for a group of muscles. A set where they only help counts half.
  func sets(of group: Set<String>, from: Date = .distantPast, to: Date = .distantFuture) -> Double {
    worked.reduce(0) { sum, set in
      guard set.1.at >= from, set.1.at < to else { return sum }
      return sum + set.0.share(of: group)
    }
  }
  /// The exercise a group is trained with most, which is the one worth following.
  func mainLift(of group: Set<String>) -> Lift? {
    let lifts = worked.filter { $0.0.isHard && !group.isDisjoint(with: $0.0.main) }.map(\.0)
    let counts = Dictionary(grouping: lifts, by: \.id)
    return counts.values.max { ($0.count, $1[0].id) < ($1.count, $0[0].id) }?.first
  }
  private var worked: [(Lift, Done)] {
    (workouts + [active].compactMap(\.self)).flatMap { workout in
      workout.entries.flatMap { entry in entry.working.map { (entry.lift, $0) } }
    }
  }
  /// From 0 to 1. An estimate: ten sets empty a muscle, and most of it is back after three days.
  func rested(at now: Date) -> [String: Double] {
    var tired: [String: Double] = [:]
    for (lift, done) in worked
    where lift.way != .stretch && now.timeIntervalSince(done.at) < 10 * Self.day {
      let hours = max(0, now.timeIntervalSince(done.at)) / 3600
      let cost = exp(-hours / 36) / 10
      for part in lift.main { tired[part, default: 0] += cost }
      for part in lift.helps { tired[part, default: 0] += cost / 2 }
    }
    return tired.mapValues { max(0, 1 - $0) }
  }
}
