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
  /// It had no reason any more before anyone answered. Its date still counts for when to ask again.
  /// The answer is then no, so that an older app on the other device can read it.
  var isGone: Bool?
  /// The goal it was made for. Nothing means size, which was the only one at first.
  var goal: Goal?
  /// The one who trains has made this swap by hand two times in a row.
  var isRepeated: Bool?
  /// The place it is about. Nothing means the plan, wherever it is done.
  var place: UUID?
}
/// A session that was chosen before its turn. It counts until another is done or the goal changes.
/// The one that was skipped comes back within the round.
nonisolated struct Picked: Codable, Hashable, Sendable {
  var plan: Int, aim: Aim, after: UUID?, at: Date
}

/// Where it hurts, told on the body. It counts for a week.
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
  /// When it began, and the worst it was, while it was told again and again.
  var since: Date?, worst: Level?
  /// When it stops counting, if that is not a week after it was told. Only after Undo.
  var until: Date?
  /// The times it hurt there before. What was lifted then does not say how strong someone is.
  var earlier: [Pain]?
  #if OWN
    /// When how much it hurts was told last, and what was answered since. One with answers lasts until
    /// it is said to be gone.
    var toldAt: Date?, answers: PainAnswers?
    /// When the level was told or undone, so that an answer given elsewhere does not change it.
    var levelAt: Date?
    var lastTold: Date { toldAt ?? at }
  #endif

  static let lasts: TimeInterval = 7 * 86_400
  /// How long it is known after it is over, so that the weights from before it are found.
  static let kept: TimeInterval = 63 * 86_400
  var began: Date { since ?? at }
  var ended: Date {
    #if OWN
      if !isGone, until == nil, answers != nil { return .distantFuture }
    #endif
    return isGone ? at : until ?? at + Self.lasts
  }
  func counts(at now: Date) -> Bool { !isGone && now < ended }
  /// All the times, each as bad as it was at the worst. One that was undone never was.
  var times: [Pain] {
    ((earlier ?? []) + [self]).filter { $0.began < $0.ended }.map {
      var pain = $0
      (pain.level, pain.earlier) = (max($0.level, $0.worst ?? $0.level), nil)
      return pain
    }
  }
  /// The same pain told anew. One that is over is remembered, and a new one begins.
  func told(_ new: Pain) -> Pain {
    var new = new
    if counts(at: new.at) {
      (new.since, new.earlier) = (began, earlier)
      new.worst = max(worst ?? level, new.level)
      #if OWN
        new.answers = answers
        if new.level > level { new.answers?.warnAgain(at: new.at) }
      #endif
    } else {
      let known = times.filter { new.at < $0.ended + Self.kept }
      new.earlier = known.isEmpty ? nil : known
    }
    return new
  }
  /// The one that was told last. What either device knows of earlier times is kept.
  func merged(with other: Pain) -> Pain {
    var new = other.at > at ? other : self
    let old = other.at > at ? self : other
    let all = (new.earlier ?? []) + old.times.filter { $0.ended <= new.began }
    let known = Dictionary(all.map { ($0.began, $0) }) { $0.ended > $1.ended ? $0 : $1 }.values
    new.earlier = known.isEmpty ? nil : known.sorted { $0.began < $1.began }
    #if OWN
      // The same time with the pain, though it can have been told on each device before they met.
      if old.ended > new.began, !(new.earlier ?? []).contains(where: { $0.began == old.began }) {
        new.answers =
          new.answers.map { mine in old.answers.map(mine.merged) ?? mine } ?? old.answers
        if new.answers != nil, !new.isGone, !old.isGone {
          let levels = new.level == old.level ? [] : [new.level, old.level]
          new.worst = ([new.worst, old.worst].compactMap(\.self) + levels).max()
          // A build without this moves the time it was told with each answer, so its time counts only
          // for another level.
          let known = old.level == new.level ? [new, old].filter { $0.levelAt != nil } : []
          let late = known.count == 1 ? known[0] : old.leveled > new.leveled ? old : new
          (new.level, new.toldAt, new.levelAt) = (late.level, late.lastTold, late.leveled)
        }
      }
    #endif
    return new
  }
  #if OWN
    private var leveled: Date { levelAt ?? lastTold }
  #endif
  /// More than the first time after it can be lighter.
  fileprivate var isInSteps: Bool {
    #if OWN
      return answers != nil
    #else
      return false
    #endif
  }
  /// So long that the weights from before it are no longer what to go back to.
  var isLong: Bool { ended.timeIntervalSince(began) > 21 * 86_400 }
  /// As it was before it was told, for Undo. `old` is nothing when it was not known.
  func undone(to old: Pain?, after: Pain, at now: Date) -> Pain {
    var back = old ?? self
    if let old, old.counts(at: now) {
      (back.since, back.until, back.at) = (old.began, old.ended, now)
      #if OWN
        back.levelAt = after.levelAt == old.levelAt ? old.levelAt : now
        if let before = old.answers {
          (back.until, back.toldAt) = (old.until, old.lastTold)
          let answers = answers ?? before
          back.answers = answers.undone(to: before, after: after.answers ?? answers, at: now)
        }
        // A level told on the other device since the tap stays.
        if leveled != after.leveled {
          (back.level, back.worst, back.toldAt, back.levelAt) = (level, worst, toldAt, levelAt)
        }
      #endif
    } else {
      let known = old?.times ?? []
      (back.since, back.at, back.isGone, back.worst) = (now, now, true, nil)
      back.earlier = known.isEmpty ? nil : known
    }
    return back
  }

  /// No exercise trains a knee, but some train what pulls on it and more of them bend it.
  fileprivate var muscles: Set<String> { part == "knees" ? ["quadriceps"] : [part] }

  /// What moves a joint is not always what trains the muscle over it: a pull-up says nothing about the
  /// shoulder, but moves it a long way.
  private var joint: String? {
    ["knees": "knee", "deltoids": "shoulder", "lower-back": "back"][part]
  }

  /// Mild pain takes weight off. Moderate pain leaves out what trains it, and strong pain leaves
  /// out everything that uses it.
  func effect(on lift: Lift) -> Effect {
    #if OWN
      return answered(plain(on: lift), on: lift)
    #else
      return plain(on: lift)
    #endif
  }
  #if OWN
    func uses(_ lift: Lift) -> Bool { plain(on: lift) != .none }
  #endif
  private func plain(on lift: Lift) -> Effect {
    let trains = !muscles.isDisjoint(with: lift.main)
    let helps =
      !muscles.isDisjoint(with: lift.helps)
      || lift.way != .stretch && joint.map { lift.bends?.contains($0) == true } ?? false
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
  var otherSessions: [Workout]?
  /// The one that was ended or thrown away last, so an old copy from the other device stays gone.
  var closed: UUID?
  var closedWorkouts: [UUID]?
  /// Sets that were undone in a session that was not kept.
  var undone: [Done]?
  /// The goal. Files from before there was a choice have none.
  var chosen: Aim?
  /// The places there are to train, and the one that is used now. Older files have none.
  var places: [Spot]?
  var here: UUID?
  /// The gym that sets without a place were done at, and when that was decided. It is decided once,
  /// so that it does not move, and the first decision counts on both devices.
  var origin: Origin?
  struct Origin: Codable, Hashable, Sendable {
    var place: UUID, since: Date
  }
  /// When it was chosen.
  var chose: Date?
  /// The place the device last said it was at.
  var seen: UUID?
  var picked: Picked?
  /// How sessions are done, once it was chosen.
  var options: Options?
  /// When everything was deleted. Nothing from before it counts, whatever the other device has.
  private(set) var cleared: Date?

  static let day: TimeInterval = 86_400

  /// The times an exercise was done hard. What was fast or held says nothing about strength.
  func history(of id: String) -> [Exposure] {
    let last = workouts.reversed().flatMap(\.entries).first {
      $0.lift.id == id && !$0.working.isEmpty
    }
    guard let last else { return [] }
    var lift = last.lift
    (lift.machine, lift.place) = (last.working.last?.machine, last.working.last?.place)
    return history(for: lift, includeConflicts: false)
  }
  /// The machine a set was done on: one with a name, or the one at a place.
  private func stand(_ machine: Apparatus?, _ place: UUID?) -> UUID {
    machine?.id ?? home(of: place)
  }
  /// An exercise as it was done the most times since a date, or in the sixteen weeks before the last
  /// time. The same number is not the same weight on two machines, so what is compared over time is
  /// from one of them.
  private func usual(_ id: String, since: Date? = nil) -> Lift? {
    let all = workouts.flatMap { workout in
      workout.entries.filter { $0.lift.id == id && !$0.working.isEmpty }.map {
        (workout.began, $0)
      }
    }
    guard let last = all.last else { return nil }
    var lift = last.1.lift
    let from = since ?? last.0 - 112 * Self.day
    let sets = all.filter { $0.0 > from }.compactMap(\.1.working.last)
    let counts = Dictionary(grouping: sets.indices) { stand(sets[$0].machine, sets[$0].place) }
    let most = counts.values.max { ($0.count, $0.last!) < ($1.count, $1.last!) }?.last
    guard let most else { return nil }
    (lift.machine, lift.place) = (sets[most].machine, sets[most].place)
    return lift
  }
  /// The name of the machine or the place that `progress(of:)` is from, when there is more than one.
  func site(of id: String, until now: Date) -> String? {
    let sets = workouts.flatMap(\.entries).filter { $0.lift.id == id }.flatMap(\.working)
    guard let lift = usual(id, since: now - Self.shown), lift.separatesMachines,
      Set(sets.map { stand($0.machine, $0.place) }).count > 1
    else { return nil }
    let home = home(of: lift.place)
    return lift.machine?.name ?? choices.first { $0.id == home }?.name
  }

  func history(for lift: Lift, includeConflicts: Bool = true) -> [Exposure] {
    let linked = spots.flatMap { $0.machines ?? [] }.contains {
      $0.id == lift.machine?.id && $0.linksOldSets && $0.exercise == lift.id
    }
    return workouts.compactMap { workout in
      // One that was done on a machine before says nothing about a dumbbell.
      let entries = workout.entries.filter {
        $0.lift.id == lift.id && $0.lift.isHard
          && $0.lift.separatesMachines == lift.separatesMachines
      }
      let sets = entries.flatMap(\.working).filter {
        (includeConflicts || $0.alternatives == nil)
          && (!lift.separatesMachines
            || stand($0.machine, $0.place) == stand(lift.machine, lift.place)
            || linked && $0.machine == nil && ($0.place == nil || $0.place == lift.place))
      }
      return sets.isEmpty
        ? nil
        : Exposure(
          date: workout.began, sets: sets, isEasy: workout.isEasy, way: entries[0].lift.way,
          limit: sets.contains { $0.kg >= entries[0].lift.heaviest - 0.000_001 }
            ? entries[0].lift.heaviest : nil, body: entries[0].lift.body)
    }
  }

  /// How far back the line of strength goes.
  private static let shown = 56 * day
  /// The times an exercise can be compared by, over eight weeks. Easy ones and ones done in another
  /// way say nothing about getting stronger.
  func progress(of lift: Lift, until now: Date) -> [Exposure] {
    (usual(lift.id, since: now - Self.shown).map(strong(for:)) ?? []).filter {
      !$0.isEasy && $0.date > now - Self.shown && $0.way == lift.way
    }.comparable
  }
  /// The exercises that say how strength went over eight weeks, the one done most first. Three times
  /// are the least, and one that is only known from repetitions done says too little.
  func climbs(of groups: [Set<String>], until now: Date) -> [(lift: Lift, times: [Exposure])] {
    var seen: Set<String> = []
    return groups.compactMap(mainLift(of:)).filter { seen.insert($0.id).inserted }
      .map { ($0, progress(of: $0, until: now).filter { !$0.isFromRepsDone }) }
      .filter { $0.1.count > 2 }
      .sorted { ($1.1.count, $0.0.id) < ($0.1.count, $1.0.id) }
  }
  /// How many sessions were done over the same eight weeks, and how many the plan has in as long.
  /// Somebody who began or chose another plan later is not behind for the weeks before.
  func kept(until now: Date) -> (done: Int, planned: Int)? {
    guard let first = workouts.first?.began, first <= now else { return nil }
    let from = max(first, aim.since, now - Self.shown)
    let done = workouts.count { $0.began >= from && $0.began <= now }
    guard done > 0 else { return nil }
    let weeks = now.timeIntervalSince(from) / Self.day / 7
    // The week that is on counts for as much of it as has gone.
    let planned = max(plans.count, Int((weeks * Double(plans.count)).rounded()))
    return (done, planned)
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
  /// The plan that was chosen, when that still counts.
  var pickedPlan: Int? {
    guard let picked, picked.aim == aim, picked.after == workouts.last?.id,
      plans.indices.contains(picked.plan)
    else { return nil }
    return picked.plan
  }
  mutating func pick(_ plan: Int, at now: Date) {
    picked = Picked(plan: plan, aim: aim, after: workouts.last?.id, at: now)
  }
  /// Whole weeks since the last session, when that is why this one is lighter.
  func weeksAway(before workout: Workout, at now: Date) -> Int? {
    guard let last = workouts.last?.began,
      workout.entries.contains(where: { $0.start.isAway == true })
    else { return nil }
    let weeks = Int(now.timeIntervalSince(last) / Self.day / 7)
    return weeks >= 3 ? weeks : nil
  }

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
    // A swap or a session can be from a week that had more of them.
    guard plans.indices.contains(plan) else { return [] }
    let ids = plans[plan].parts.map(\.id)
    return plans[plan].parts.map { part in
      let others = ids.filter { $0 != part.id }
      var part = part
      for change in changes
      where change.answer == .yes && change.place == nil
        && (change.goal ?? .size) == aim.goal
      {
        if case .swap(plan, part.id, let to) = change.kind, !others.contains(to) { part.id = to }
      }
      return part
    }
  }

  /// What pain does to an exercise now.
  func effect(on lift: Lift, at now: Date) -> Pain.Effect {
    pains.filter { $0.counts(at: now) }.map { $0.effect(on: lift) }.max() ?? .none
  }
  /// What pain did to an exercise, for each time it hurt.
  private func times(of lift: Lift) -> [Pain] {
    #if OWN
      return pains.flatMap(\.times).compactMap { time in
        // It hurt no more after the session where it was fine.
        guard time.isFine(lift), let said = time.answers?.lifts[lift.id] else {
          return time.effect(on: lift) == .none ? nil : time
        }
        let done = (workouts + [active].compactMap(\.self)).first {
          $0.began <= said.first && said.first < $0.began + 12 * 3600
            && $0.entries.contains { $0.lift.id == lift.id }
        }
        let last = done?.entries.flatMap(\.done).map(\.at).max() ?? said.first
        var time = time
        (time.isGone, time.at) = (true, min(time.ended, max(said.first, last) + 1))
        return time
      }
    #else
      return pains.flatMap(\.times).filter { $0.effect(on: lift) != .none }
    #endif
  }
  /// The same times, without what was lifted with pain or the first time after it. A set is judged by
  /// when it was done. One with nothing else in it is marked, so that it is not taken as weakness.
  private func fair(_ history: [Exposure], _ lift: Lift) -> [Exposure] {
    let times = times(of: lift)
    if times.isEmpty { return history }
    return history.reduce(into: []) { known, exposure in
      var one = exposure
      one.sets.removeAll { set in times.contains { $0.began <= set.at && set.at < $0.ended } }
      if one.sets.isEmpty {
        (one.sets, one.isHurt) = (exposure.sets, true)
      } else if let last = known.last,
        let time = times.filter({ $0.ended <= one.sets[0].at }).max(by: { $0.ended < $1.ended }),
        last.date < time.ended || time.isInSteps && last.isHurt, !time.isLong,
        let base = known.last(where: { !$0.isHurt && !$0.isEasy })
      {
        let dates = known.map(\.date).filter { $0 >= base.date } + [one.date]
        let isAway = zip(dates, dates.dropFirst()).contains {
          $1.timeIntervalSince($0) > 21 * Self.day
        }
        one.isHurt = !isAway && one.kg < base.kg - 0.05
      }
      known.append(one)
    }
  }
  /// The times that say how strong someone is.
  func strong(of id: String) -> [Exposure] {
    usual(id).map(strong(for:)) ?? []
  }
  func strong(for lift: Lift) -> [Exposure] {
    fair(history(for: lift, includeConflicts: false), lift).filter { !$0.isHurt }
  }
  /// What an exercise starts from when it hurts, or did since it was last done as usual.
  private struct Care {
    var history: [Exposure]
    /// 90% of what was lifted before the pain.
    var isLight = false
    /// Not more than this.
    var most: Double?
    /// Nor later in the session.
    var holds = false
  }
  /// The limits are our own judgement. Full weight comes back at once only when the pain was said to
  /// be gone, and the exercise was done while it hurt.
  private func care(for lift: Lift, _ all: [Exposure], at now: Date) -> Care {
    let known = fair(all, lift)
    let usual = Care(history: known.filter { !$0.isHurt })
    guard let time = times(of: lift).filter({ $0.began <= now }).max(by: { $0.ended < $1.ended })
    else { return usual }
    func plain(_ exposure: Exposure) -> Exposure {
      var plain = exposure
      plain.isHurt = false
      return plain
    }
    let before = usual.history.last { !$0.isEasy }
    let last = known.last { $0.isHurt && $0.date < time.ended && $0.sets.last!.at >= time.began }
    if now < time.ended {
      guard let last else { return Care(history: usual.history, isLight: true, holds: true) }
      guard before != nil else {
        return Care(history: [plain(last)], most: last.kg, holds: true)
      }
      let next = Coach.start(lift, [plain(last)], now: now).kg
      return Care(history: usual.history, isLight: true, most: min(last.kg, next), holds: true)
    }
    guard let before else { return Care(history: known.map(plain)) }
    let after = known.filter { $0.sets.last!.at >= time.ended }
    #if OWN
      // It comes back in steps, and each again until it is enough. One that a whole session did not
      // hurt is as usual at once.
      let isOut = time.wasLeftOut(lift, after: last?.date)
      if time.answers != nil, isOut || !time.isFine(lift) && !(time.isLong && last != nil) {
        let steps = isOut ? Self.steps : Array(Self.steps.dropFirst())
        let enough = after.count { exposure in
          exposure.sets.allSatisfy {
            $0.reps >= lift.reps.lowerBound && $0.left ?? Coach.aim >= Coach.aim
          }
        }
        guard after.allSatisfy(\.isHurt), enough < steps.count else { return usual }
        let share = steps[enough]
        return Care(
          history: usual.history, isLight: share < 1, most: before.kg * share, holds: share < 1)
      }
    #endif
    if after.isEmpty {
      if time.isLong, let last {
        return Care(history: known.map(plain), most: last.kg, holds: true)
      }
      if time.isGone, let last, last.kg >= lift.lighter(before.kg * 0.9) {
        return Care(history: usual.history, most: before.kg, holds: true)
      }
      return Care(history: usual.history, isLight: true, holds: true)
    }
    guard after.count == 1, let first = after.first, first.isHurt else { return usual }
    let isEnough = first.sets.allSatisfy {
      $0.reps >= lift.reps.lowerBound && ($0.left ?? 0) >= Coach.aim
    }
    return Care(history: usual.history, most: isEnough ? before.kg : first.kg)
  }
  /// Whether something in the session is lighter since it was left out for pain, or hurt until now.
  func isAfterPain(_ workout: Workout, at now: Date) -> Bool {
    workout.entries.contains { entry in
      entry.lift.isHard && effect(on: entry.lift, at: now) == .none
        && care(for: entry.lift, history(for: entry.lift), at: now).isLight
    }
  }
  /// Pain that has been over for so long is of no use. It is asked for after each merge too, or the
  /// other device would bring it back.
  mutating func forget(at now: Date) {
    pains.removeAll { now >= $0.ended + Pain.kept }
    for index in pains.indices {
      let known = pains[index].earlier?.filter { now < $0.ended + Pain.kept } ?? []
      pains[index].earlier = known.isEmpty ? nil : known
    }
  }
  /// Before the app knew when a pain began, each time it was told took 10% off the last weight. The
  /// first of them, in a row without a longer break, is taken to be when it began. Nothing else
  /// lowers the first weight by so much after sets with enough repetitions.
  mutating func findBeginnings() {
    for index in pains.indices where pains[index].since == nil {
      let pain = pains[index]
      let lifts = Set(workouts.flatMap(\.entries).map(\.lift)).filter {
        $0.isHard && pain.effect(on: $0) != .none
      }
      let began = lifts.compactMap { lift -> Date? in
        let all = workouts.filter { !$0.isEasy && $0.began <= pain.ended }.compactMap {
          workout -> (Date, Workout.Entry)? in
          workout.entries.first { $0.lift == lift && !$0.working.isEmpty }.map {
            (workout.began, $0)
          }
        }
        var first: Date?
        for ((before, old), (date, new)) in zip(all, all.dropFirst()) {
          let kg = old.working.map(\.kg).max()!
          // At the lightest it stays, which is no end to the fall.
          let isLowered =
            (new.start.kg < kg || first != nil && kg <= lift.lightest)
            && new.start.kg == lift.lighter(kg * 0.9)
            && old.working.allSatisfy { $0.reps >= lift.reps.lowerBound }
            && date.timeIntervalSince(before) <= 21 * Self.day
          first = isLowered ? first ?? date : nil
        }
        return first
      }.min()
      if let began, began < pain.at { pains[index].since = began }
    }
  }
  mutating func hurts(_ pain: Pain) {
    let old = pains.first { $0.part == pain.part && $0.isLeft == pain.isLeft }
    var pain = old?.told(pain) ?? pain
    pain.since = pain.since ?? pain.at
    #if OWN
      // One from before there were answers ends as it was told to.
      if !pain.isGone {
        (pain.toldAt, pain.levelAt) = (pain.at, pain.at)
        pain.answers = pain.answers ?? .init()
      }
    #endif
    pains.removeAll { $0.part == pain.part && $0.isLeft == pain.isLeft }
    pains.append(pain)
    forget(at: pain.at)
    apply(pain, at: pain.at)
  }
  /// What a pain does to the session that is on.
  mutating func apply(_ pain: Pain, at now: Date) {
    active?.changed = now
    guard active?.isOver == false else { return }
    if !pain.isGone { carry { $0.leaveOut(at: now) { pain.effect(on: $0) == .out } } }
    guard var workout = active else { return }
    // The weights that are left today go down. They go up again by Undo, and not when it is gone.
    for lift in Set(workout.entries.map(\.lift)) where pain.counts(at: now) {
      if pain.effect(on: lift) == .lighter {
        workout.lighten(lift, to: start(lift, now: now), at: now)
      }
    }
    active = workout
  }
  /// Changes the session, which is over when nothing is left of it.
  mutating func carry(_ change: (inout Workout) -> Void) {
    guard var workout = active else { return }
    let undone = workout.undone
    change(&workout)
    guard !workout.entries.isEmpty else {
      close(workout.id)
      return remember(undone)
    }
    active = workout
  }

  /// A session is done today, or as many as were chosen in the last seven days with this one.
  func hasTrainedEnough(at now: Date, _ calendar: Calendar = .current) -> Bool {
    let today = calendar.startOfDay(for: now)
    return workouts.contains { $0.began >= today }
      || sessionsInWeek(to: now, calendar) >= plans.count
  }
  /// How many sessions were done in the last seven days with this one.
  func sessionsInWeek(to now: Date, _ calendar: Calendar = .current) -> Int {
    let week = Self.week(to: now, calendar)
    return workouts.count { $0.began >= week }
  }
  /// Where the last seven days begin: today and the six before, as the week is shown.
  static func week(to now: Date, _ calendar: Calendar = .current) -> Date {
    let today = calendar.startOfDay(for: now)
    // Today begins at one where the clock skips midnight.
    return calendar.startOfDay(for: calendar.date(byAdding: .day, value: -6, to: today) ?? today)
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
    var workout = whole(plan, in: library, now: now)
    var all: [Workout.Entry] = []
    for entry in workout.entries {
      // One that has nothing like it here gives its sets to another for the same muscle.
      if let index = all.firstIndex(where: { $0.lift.id == entry.lift.id }) {
        let most = entry.lift.way == nil && all[index].lift.way == nil ? Fit.sets : Fit.heavy
        all[index].sets = max(all[index].sets, min(most, all[index].sets + entry.sets))
      } else {
        all.append(entry)
      }
    }
    workout.entries = all
    return workout
  }
  /// One entry for each part of the plan, also when two of them are the same exercise here.
  func whole(_ plan: Int, in library: [String: Exercise], now: Date) -> Workout {
    let easy = isEasy(at: now)
    var warm: Set<String> = []
    let entries = zip(plans[plan].parts, parts(of: plan)).compactMap {
      original, part -> Workout.Entry? in
      guard let id = fitted(part.id, in: plan, library), let exercise = library[id] else {
        return nil
      }
      let lift = spot.lift(exercise, part.way)
      guard effect(on: lift, at: now) < .out else { return nil }
      let start = start(
        lift, replacing: nearest(lift, id == part.id ? original.id : part.id, in: library),
        now: now)
      let isHalf = part.way != .stretch && (easy || isUnused(lift, at: now))
      var entry = Workout.Entry(
        lift: lift, sets: isHalf ? (part.sets + 1) / 2 : part.sets,
        start: start)
      if entry.cannotBeLighter { entry.sets = max(1, entry.sets - 1) }
      // A muscle that has been warmed up is warm.
      if !warm.isDisjoint(with: lift.main) { entry.start.warmups = min(1, start.warmups) }
      // What was lifted fast is too light to warm up for something heavy.
      if lift.way != .fast { warm.formUnion(lift.main) }
      return entry
    }
    return Workout(
      name: plans[plan].name, plan: plan, began: now, changed: now, isEasy: easy,
      options: options, entries: entries)
  }
  /// Done before, but neither it nor anything else for the same muscles for so long that a whole
  /// session would leave them sore.
  private func isUnused(_ lift: Lift, at now: Date) -> Bool {
    func isDone(where counts: (Workout, Lift) -> Bool) -> Bool {
      workouts.contains { workout in
        workout.entries.contains { !$0.working.isEmpty && counts(workout, $0.lift) }
      }
    }
    return isDone { $1.id == lift.id }
      && !isDone {
        now.timeIntervalSince($0.began) <= Coach.long * Self.day
          && $1.isHard && !Set($1.main).isDisjoint(with: lift.main)
      }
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
    let care = care(for: lift, history(for: lift), at: now)
    let isEasy = isEasy(at: now)
    let isLight = isEasy || care.isLight
    var isNewCable = false
    // Only from what was lifted lately, and never when it is to be light or fast.
    if var old, old.id != lift.id, !isLight, lift.way != .fast,
      let last = known(&old, at: lift.place).last,
      now.timeIntervalSince(last.date) <= 21 * Self.day,
      let kg = last.sets.map(\.kg).max()
    {
      // Few repetitions with a heavy weight are not the weight for more of them.
      let able = last.strength / (1 + Double(lift.reps.upperBound + Coach.aim) / 30)
      // The number on a machine at another place says less, and least on a cable.
      let isElsewhere =
        old.separatesMachines && lift.separatesMachines
        && home(of: old.place) != home(of: lift.place)
      let share = isElsewhere ? Coach.share(lift) : 1
      guess = Swap.guess(lift, from: old, at: min(kg, able) * share)
      isNewCable = guess != nil && isElsewhere && lift.load == "cable"
    }
    var history = care.history
    let all = workouts.flatMap { workout in
      workout.entries.filter { $0.lift.id == lift.id && $0.lift.isHard }
        .flatMap(\.working).map { (workout, $0) }
    }
    let done = workouts.filter {
      $0.entries.contains { $0.lift.id == lift.id && !$0.done.isEmpty }
    }.map(\.began).sorted()
    // The exercise is kept up on other machines, so what counts since a set is the longest break
    // from the exercise and not from the machine.
    func rested(since date: Date) -> Date {
      let after = [date] + done.filter { $0 > date } + [now]
      return now - zip(after, after.dropFirst()).map { $1.timeIntervalSince($0) }.max()!
    }
    let isMoved =
      lift.machine != nil
      || lift.separatesMachines
        && all.contains { stand($0.1.machine, $0.1.place) != stand(nil, lift.place) }
    let lastMachine = history.last(where: { !$0.isEasy && $0.way == lift.way })
    if history.isEmpty, lift.separatesMachines, lift.isHard,
      let last = all.last(where: { !$0.0.isEasy && $0.1.alternatives == nil })
    {
      // All that was done on this one can have been with pain.
      let isSame = stand(last.1.machine, last.1.place) == stand(lift.machine, lift.place)
      let able =
        last.1.strength / (1 + Double(lift.reps.upperBound + Coach.aim) / 30)
        * (isSame ? 0.9 : Coach.share(lift))
      isNewCable = lift.load == "cable" && !isSame
      let kg = Coach.back(
        to: able, lift, last: rested(since: last.0.began), now: now, isEasy: isLight)
      guess = isLight ? lift.lighter(kg) : kg
    }
    if isMoved || !times(of: lift).isEmpty {
      history = history.map { exposure in
        var copy = exposure
        copy.date = rested(since: exposure.date)
        return copy
      }
    }
    var target = Coach.start(lift, history, now: now, isEasy: isLight, guess: guess)
    if isMoved, lift.isHard, let lastMachine {
      let previous = lastMachine.sets.map(\.kg).max() ?? target.kg
      if isLight || target.reason == .away {
        let raw = Coach.back(
          to: previous, lift, last: rested(since: lastMachine.date), now: now, isEasy: isLight)
        target.kg = lift.lighter(raw)
        if !care.isLight, target.kg > 0 {
          let reps = min(
            30,
            max(
              1,
              Coach.whole(
                30 * (raw * (1 + Double(lift.reps.lowerBound + Coach.aim) / 30) / target.kg - 1))
                - Coach.aim))
          // An easy session does not make up for a lighter weight with more repetitions.
          target.reps = isEasy ? min(lift.reps.lowerBound, reps) : reps
        }
      } else if now.timeIntervalSince(lastMachine.date) > 21 * Self.day,
        now.timeIntervalSince(rested(since: lastMachine.date)) <= 21 * Self.day
      {
        target.kg = lift.round(previous)
        target.reason = .same
      }
      if case .up = target.reason {
        target.reason = target.kg > previous ? .up(target.kg - previous) : .same
      }
      if case .down = target.reason {
        target.reason = target.kg < previous ? .down(previous - target.kg) : .same
      }
    }
    var tooHeavy = false
    if isMoved, lift.isHard, target.reason == .first {
      let raw = guess ?? lift.opening
      let strength = raw * (1 + Double(lift.reps.upperBound + Coach.aim) / 30)
      if target.kg > 0, abs(target.kg - raw) > 0.000_001 {
        let able = Coach.whole(30 * (strength / target.kg - 1)) - Coach.aim
        target.reps = min(isEasy ? lift.reps.upperBound : 30, max(1, able))
        tooHeavy = able < 1
      }
    }
    if let most = care.most, target.kg > most {
      target = Target(kg: lift.lighter(most), reps: lift.reps.lowerBound, reason: .same)
    }
    if care.holds, lift.isHard, target.kg > 0 {
      target.reps = min(target.reps, lift.reps.upperBound)
    }
    var gain = 0.0
    if case .up(let kg) = target.reason { gain = kg }
    return .init(
      kg: target.kg, reps: target.reps, isFirst: target.reason == .first,
      warmups: options?.warmsUp == false ? 0 : Coach.warmup(lift, to: target.kg).count, gain: gain,
      isNewWay: target.reason == .newWay ? true : nil, tooHeavy: tooHeavy ? true : nil,
      most: care.holds && lift.isHard ? target.kg : nil,
      isAway: target.reason == .away ? true : nil,
      isNewCable: isNewCable && target.reason == .first ? true : nil)
  }
  /// What is known of an exercise at a place, or at the usual one when it was not done there.
  private func known(_ lift: inout Lift, at place: UUID?) -> [Exposure] {
    (lift.machine, lift.place) = (nil, place)
    let here = strong(for: lift)
    guard here.isEmpty, let usual = usual(lift.id) else { return here }
    (lift.machine, lift.place) = (usual.machine, usual.place)
    return strong(for: lift)
  }

  /// Ends the session. One without a set is not kept.
  mutating func end(at now: Date, in library: [Exercise]) {
    guard var workout = active else { return }
    close(workout.id)
    forget(at: now)
    guard workout.hasSets else { return remember(workout.undone) }
    (workout.ended, workout.changed) = (now, max(now, workout.changed))
    workout.tidy()
    workouts.append(workout)
    decide(after: workout, now: now, in: library)
  }

  /// Ends a session that was forgotten, as if Done was tapped after the last set.
  mutating func endForgotten(at now: Date, in library: [Exercise]) -> Bool {
    guard let last = active?.forgotten(at: now) else { return false }
    end(at: last, in: library)
    return true
  }

  /// Takes back that pain was told, with what it did to the session. `old` is the pain as it was
  /// before, and `before` the session. Sets that were done since stay.
  mutating func undo(_ pain: Pain, to old: Pain?, _ before: Workout?, at now: Date) {
    if let index = pains.firstIndex(where: { $0.part == pain.part && $0.isLeft == pain.isLeft }) {
      pains[index] = pains[index].undone(to: old, after: pain, at: now)
    }
    let was = active
    if let before {
      putBack(before, at: now)
      // Undo of an answer gives back all it did, also what it did for another pain.
      #if OWN
        let isAnswer = old.map { $0.lastTold == pain.lastTold } ?? false
      #else
        let isAnswer = false
      #endif
      if !isAnswer { keepOthers(than: pain, from: was, at: now) }
    }
    #if OWN
      // One answer after a set is for every pain it was asked about, so all of them take it back,
      // each to what was said of it before.
      if let asked = old?.answers, let said = pain.answers, old?.lastTold == pain.lastTold {
        for (id, answer) in said.lifts where asked.lifts[id] != answer {
          for index in pains.indices
          where pains[index].part != pain.part || pains[index].isLeft != pain.isLeft {
            guard let theirs = pains[index].answers?.lifts[id],
              theirs.how == answer.how, theirs.at == answer.at
            else { continue }
            pains[index].answers?.lifts[id] = .init(
              how: theirs.was ?? .nothing, at: now, from: theirs.wasFirst)
            pains[index].at = now
          }
        }
      }
    #endif
    // What it took out, or an answer brought back, goes out again.
    if let back = pains.first(where: { $0.part == pain.part && $0.isLeft == pain.isLeft }),
      back.counts(at: now)
    {
      apply(back, at: now)
    }
  }
  /// What another pain did to the session stays when one is taken back. `was` is the session before
  /// it was.
  private mutating func keepOthers(than pain: Pain, from was: Workout?, at now: Date) {
    let others = pains.filter {
      $0.counts(at: now) && ($0.part != pain.part || $0.isLeft != pain.isLeft)
    }
    func effect(on lift: Lift) -> Pain.Effect { others.map { $0.effect(on: lift) }.max() ?? .none }
    guard !others.isEmpty, let lifts = active?.entries.map(\.lift) else { return }
    let lighter = Set(lifts.filter { effect(on: $0) == .lighter })
      .map { ($0, start($0, now: now)) }
    carry { workout in
      for (lift, start) in lighter {
        var isBack = false
        for index in workout.entries.indices where workout.entries[index].lift == lift {
          let entry = workout.entries[index]
          // What only the pain that is taken back had stopped is open again.
          if pain.effect(on: lift) != .out,
            let mine = was?.entries.first(where: { $0.isSame(as: entry) })
          {
            if entry.start.most != mine.start.most { workout.entries[index].painChanged = now }
            (workout.entries[index].start, workout.entries[index].sets) = (mine.start, mine.sets)
          } else {
            isBack = true
          }
        }
        if isBack { workout.lighten(lift, to: start, at: now) }
      }
      workout.leaveOut(at: now) { lift in
        effect(on: lift) == .out && was?.entries.contains { $0.lift == lift && !$0.isDone } != true
      }
    }
  }
  /// The session as it was before pain changed it.
  mutating func putBack(_ before: Workout, at now: Date) {
    if active?.id == before.id {
      active?.restore(before, at: now)
    } else if active == nil, isOver(before.id), !workouts.contains(where: { $0.id == before.id }) {
      // The other device knows that one as closed, so it goes on as a new one.
      var again = before
      (again.id, again.changed) = (UUID(), now)
      active = again
    }
    // It can have been said after that.
    keepHeaviest()
  }
  private mutating func close(_ id: UUID) {
    active = nil
    closed = id
    closedWorkouts = Array(Set((closedWorkouts ?? []) + [id]))
      .sorted { $0.uuidString < $1.uuidString }
  }

  /// The times when the weights there were did not decide.
  private func free(of id: String) -> [Exposure] {
    strong(of: id).filter { $0.limit == nil }
  }
  /// A question that no longer has a reason is not asked.
  private mutating func dropQuestions() {
    for at in changes.indices where changes[at].answer == .waiting {
      guard case .swap(let plan, let from, let to) = changes[at].kind else { continue }
      let isAsked =
        changes[at].isRepeated == true
        ? swapped(from, in: plan)?.to == to : Coach.standsStill(free(of: from))
      if !isAsked { (changes[at].answer, changes[at].isGone) = (.no, true) }
    }
  }
  /// What was done in place of an exercise the last two times, when it was the same, and when that
  /// began. An easy session, and one without either of them, say nothing.
  private func swapped(_ from: String, in plan: Int) -> (to: String, since: Date)? {
    let last = workouts.reversed().lazy
      .filter { !$0.isEasy && $0.plan == plan && $0.began >= aim.since }
      .compactMap { workout -> (to: String, since: Date)? in
        let done = workout.entries.filter { !$0.working.isEmpty && $0.lift.way == nil }
        let entry = done.first { $0.replaced == from } ?? done.first { $0.lift.id == from }
        return entry.map { ($0.lift.id, workout.began) }
      }.prefix(2)
    let two = Array(last)
    guard two.count == 2, two[0].to == two[1].to, two[0].to != from,
      two[0].since.timeIntervalSince(two[1].since) <= 56 * Self.day
    else { return nil }
    return two[1]
  }
  /// Asks to change the plan when the same swap was made by hand two times in a row. The limits are
  /// our own judgement.
  private func repeatedSwap(in plan: Int, at usual: Spot, now: Date, _ library: [Exercise])
    -> Change.Kind?
  {
    // Elsewhere it is the place that decides, and a place has its own swaps.
    // A goal with fewer sessions can be chosen while the last one of the old week is on.
    guard plans.indices.contains(plan), spot.id == usual.id,
      !changes.contains(where: { $0.answer == .waiting })
    else { return nil }
    let known = Set((plans[plan].parts + parts(of: plan)).map(\.id))
    let byID = Dictionary(library.map { ($0.id, $0) }) { first, _ in first }
    // The heavy and the fast ones stay: strength is best at what was trained.
    for part in parts(of: plan) where part.way == nil {
      guard let (to, since) = swapped(part.id, in: plan), !known.contains(to),
        let old = byID[part.id], let new = byID[to], usual.fits(old), usual.fits(new)
      else { continue }
      let kind = Change.Kind.swap(plan: plan, from: old.id, to: new.id)
      // After a no it takes a while, and two new times.
      let isAnswered = changes.contains {
        $0.kind == kind && $0.isGone != true
          && (now.timeIntervalSince($0.date) < 112 * Self.day || $0.date >= since)
      }
      // One that hurts is swapped until it no longer does.
      let isPain = pains.contains {
        $0.at > since - 7 * Self.day && $0.effect(on: Lift(old)) != .none
      }
      guard !isAnswered, !isPain,
        Swap.others(
          for: old, in: library.filter { aim.allows($0) }, onlyOtherEquipment: false, at: usual
        )
        .contains(where: { $0.id == to })
      else { continue }
      let settled = settled(aim)
      let week = plans.indices.map { settled.session($0, in: byID, now: now) }
      var next = week
      guard let index = week[plan].entries.firstIndex(where: { $0.lift.id == old.id }) else {
        continue
      }
      next[plan].entries[index].lift = Lift(new)
      guard Fit(minutes: Fit.usual, areas: aim.areas).isFine(next, after: week) else { continue }
      return kind
    }
    return nil
  }
  /// Changes the program when the figures ask for it. The change has the ID of the session, so it is
  /// one also when both devices ended it.
  private mutating func decide(after workout: Workout, now: Date, in library: [Exercise]) {
    guard !workout.isEasy else { return }
    let ids = Set(workouts.suffix(10).flatMap { $0.entries.map(\.lift.id) })
    if Coach.needsEasyWeek(ids.map(free), now: now) {
      changes.append(
        Change(
          id: workout.id, date: now, kind: .easyWeek(until: now + 7 * Self.day), answer: .yes))
      return
    }
    dropQuestions()
    // The plan is made for where there is most to train with, and a journey does not change it.
    let usual = biggest
    if let kind = repeatedSwap(in: workout.plan, at: usual, now: now, library) {
      changes.append(
        Change(
          id: workout.id, date: now, kind: kind, goal: aim.goal, isRepeated: true,
          place: choices.count > 1 ? spot.id : nil))
      return
    }
    // One at a time, so it can be seen what helped.
    let recent = changes.contains {
      if case .swap = $0.kind {
        return $0.answer == .waiting || now.timeIntervalSince($0.date) < 30 * Self.day
      }
      return false
    }
    guard !recent else { return }
    // What has been asked about before stays out: a swap may be undone, and each needs its own place.
    let used = Set(
      ((aim.fitted == nil ? [] : Program.plans(for: aim)) + plans).flatMap { $0.parts.map(\.id) }
        + changes.filter { $0.isGone != true }.flatMap { change -> [String] in
          if case .swap(_, let from, let to) = change.kind { [from, to] } else { [] }
        })
    for part in parts(of: workout.plan)
    // The heavy and the fast ones stay: strength is best at what was trained.
    where part.way == nil && aim.always?.contains(part.id) != true
      && Coach.standsStill(free(of: part.id))
      // A gym that somebody has left says nothing about now.
      && free(of: part.id).last.map({ now.timeIntervalSince($0.date) <= 21 * Self.day }) == true
    {
      let kept = changes.contains {
        if case .swap(workout.plan, part.id, _) = $0.kind {
          return now.timeIntervalSince($0.date) < 112 * Self.day
        }
        return false
      }
      guard !kept, let old = library.first(where: { $0.id == part.id }),
        // The same movement on the same equipment is no change.
        let new = Swap.others(
          for: old, in: library.filter { aim.allows($0) }, without: used, onlyOtherEquipment: false,
          at: usual
        )
        .map(\.exercise).first(where: { $0.family != old.family || $0.load != old.load })
      else { continue }
      changes.append(
        Change(
          id: workout.id, date: now, kind: .swap(plan: workout.plan, from: old.id, to: new.id),
          goal: aim.goal))
      return
    }
  }

  mutating func correct(
    workout id: UUID, entry: Int, set key: String, version: String,
    value: Double, unit: WeightUnit, reps: Int, left: Int?, now: Date
  ) -> Bool {
    guard value.isFinite, value >= 0, reps > 0, (0...4).contains(left ?? 0) else { return false }
    guard var edited = active?.id == id ? active : workouts.first(where: { $0.id == id }),
      edited.entries.indices.contains(entry),
      let index = edited.entries[entry].done.firstIndex(where: { $0.key == key }),
      edited.entries[entry].done[index].version == version,
      edited.entries[entry].done[index].alternatives == nil
    else { return false }
    edited.entries[entry].done[index].revise(
      kg: unit.kilograms(value), reps: reps, left: left, value: value, unit: unit)
    edited.changed = now
    if active?.id == id {
      active = edited
    } else if let index = workouts.firstIndex(where: { $0.id == id }) {
      workouts[index] = edited
      dropQuestions()
    }
    return true
  }

  mutating func resolve(workout id: UUID, entry: Int, key: String, choice: String, now: Date)
    -> Bool
  {
    guard let index = workouts.firstIndex(where: { $0.id == id }),
      workouts[index].entries.indices.contains(entry),
      let at = workouts[index].entries[entry].done.firstIndex(where: { $0.key == key }),
      let alternatives = workouts[index].entries[entry].done[at].alternatives,
      var chosen = alternatives.first(where: { $0.version == choice })
    else { return false }
    chosen.alternatives = alternatives
    chosen.revise(
      kg: chosen.kg, reps: chosen.reps, left: chosen.left,
      value: chosen.enteredWeight ?? (chosen.unit ?? .kg).value(chosen.kg),
      unit: chosen.unit ?? .kg)
    if chosen.isRemoved == true {
      workouts[index].entries[entry].done.remove(at: at)
      workouts[index].entries[entry].removed =
        (workouts[index].entries[entry].removed ?? []) + [chosen]
    } else {
      workouts[index].entries[entry].done[at] = chosen
    }
    workouts[index].changed = now
    return true
  }

  /// Takes the last set of the session back. That can open an exercise that was done when the
  /// heaviest here was said.
  mutating func undoSet(at now: Date) {
    active?.undo(at: now)
    keepHeaviest()
  }
  /// Takes sets out of a session, or all of it. One without a set left is not kept. What was taken
  /// away is remembered, so the other device takes it away too and an old copy does not bring it back.
  mutating func remove(_ keys: Set<String>? = nil, from id: UUID, at now: Date) {
    if var session = active, session.id == id {
      session.remove(keys ?? Set(session.entries.flatMap(\.done).map(\.key)), at: now)
      active = session
      keepHeaviest()
      return
    }
    guard let index = workouts.firstIndex(where: { $0.id == id }) else { return }
    let all = Set(workouts[index].entries.flatMap(\.done).map(\.key))
    workouts[index].remove(keys ?? all, at: now)
    if workouts[index].hasSets {
      workouts[index].tidy()
    } else {
      // A warm-up alone is no session.
      workouts[index].remove(all, at: now)
      remember(workouts[index].undone)
      closedWorkouts = Array(Set((closedWorkouts ?? []) + [id]))
        .sorted { $0.uuidString < $1.uuidString }
      workouts.remove(at: index)
    }
    dropQuestions()
  }
  /// Takes back what was taken away since the session was as `old`.
  mutating func bringBack(_ old: Workout, at now: Date) {
    let now = max(now, old.changed)
    let mine = workouts.first { $0.id == old.id } ?? (active?.id == old.id ? active : nil)
    let gone = Dictionary(((undone ?? []) + (mine?.undone ?? [])).map { ($0.key, $0) }) {
      $0.merged(with: $1)
    }
    var back = old
    for index in back.entries.indices {
      back.entries[index].done = back.entries[index].done.map { set in
        gone[set.key].map(set.back) ?? set
      }
    }
    if active?.id == old.id {
      // It can have gone on since, so only the sets are taken from the old one.
      back.changed = .distantPast
      active?.merge(back)
      active?.changed = now
      return
    }
    back.changed = now
    // Undo can come hours later, and the session is no longer for that.
    back.ended =
      back.ended ?? mine?.ended ?? back.entries.flatMap(\.done).map(\.at).max() ?? now
    if let index = workouts.firstIndex(where: { $0.id == old.id }) {
      workouts[index].merge(back)
    } else {
      back.tidy()
      workouts.append(back)
      sortWorkouts()
    }
  }

  /// Deletes what is from before a date: sessions, the goal, pain and places. How sessions are done
  /// is a setting, and stays. So do the names of the sessions that are over, which are only numbers,
  /// so that one of them does not begin again.
  mutating func clear(at date: Date) {
    cleared = date
    workouts = workouts.compactMap { $0.after(date) }
    changes.removeAll { $0.date <= date }
    pains.removeAll { $0.at <= date }
    for index in pains.indices {
      pains[index].earlier?.removeAll { $0.began <= date }
      pains[index].since = pains[index].since.map { max($0, date) }
    }
    // One that goes on where nothing was heard of this keeps what was done since.
    active = active?.after(date)
    otherSessions = otherSessions?.compactMap { $0.after(date) }
    undone?.removeAll { $0.at <= date }
    if chosen.map({ $0.since <= date }) == true { chosen = nil }
    // One from before can have been changed since on a device that had not heard of this.
    places?.removeAll { $0.made ?? .distantPast <= date }
    if chose ?? .distantPast <= date { (here, chose, seen) = (nil, nil, nil) }
    if origin.map({ $0.since <= date }) == true { origin = nil }
    if picked.map({ $0.at <= date }) == true { picked = nil }
  }
  /// Two that began together stand in the same order on both devices.
  private mutating func sortWorkouts() {
    workouts.sort { ($0.began, $0.id.uuidString) < ($1.began, $1.id.uuidString) }
  }
  /// Joins independent sets and retains concurrent revisions for a later choice.
  mutating func merge(_ other: Log) {
    var other = other
    if let date = [cleared, other.cleared].compactMap(\.self).max() {
      if cleared != date { clear(at: date) }
      if other.cleared != date { other.clear(at: date) }
    }
    let (mine, theirs) = (followed, other.followed)
    for workout in other.workouts {
      if let at = workouts.firstIndex(where: { $0.id == workout.id }) {
        workouts[at].merge(workout)
      } else {
        workouts.append(workout)
      }
    }
    sortWorkouts()
    for change in other.changes {
      if let at = changes.firstIndex(where: { $0.id == change.id }) {
        // An answer from a person counts more than that the question went away.
        let mine = changes[at]
        if change.date < mine.date {
          (changes[at].date, changes[at].kind) = (change.date, change.kind)
          (changes[at].isRepeated, changes[at].place) = (change.isRepeated, change.place)
        }
        if mine.answer == .waiting || mine.isGone == true && change.answer != .waiting
          || change.answer == .no && change.isGone != true
        {
          (changes[at].answer, changes[at].isGone) = (change.answer, change.isGone)
        }
      } else {
        changes.append(change)
      }
    }
    changes.sort { $0.date < $1.date }
    if chosen != nil || other.chosen != nil {
      chosen = mine
      if let theirs, mine.map({ theirs.since > $0.since }) ?? true { chosen = theirs }
    }
    // The other device can have an older app.
    other.updatePlaces()
    for spot in other.places ?? [] {
      if let at = places?.firstIndex(where: { $0.id == spot.id }) {
        places?[at].merge(spot)
      } else {
        places = (places ?? []) + [spot]
      }
    }
    origin = [origin, other.origin].compactMap(\.self)
      .min { ($0.since, $0.place.uuidString) < ($1.since, $1.place.uuidString) }
    if let theirs = other.chose, theirs > chose ?? .distantPast {
      (here, chose) = (other.here, theirs)
    }
    if let theirs = other.picked, theirs.at > picked?.at ?? .distantPast { picked = theirs }
    if let theirs = other.options, theirs.since > options?.since ?? .distantPast {
      options = theirs
    }
    forgetPositions()
    // What pain had left out on one of them, also when the other took back another pain.
    var left: Set<String> = []
    if let mine = active, let theirs = other.active, mine.id == theirs.id {
      let lifts = (mine.entries + theirs.entries).map(\.lift)
      for (log, session) in [(self, mine), (other, theirs)] {
        left.formUnion(
          lifts.filter { lift in
            log.effect(on: lift, at: session.changed) == .out
              && !session.entries.contains { $0.lift.id == lift.id && !$0.isDone }
          }.map(\.id))
      }
    }
    let limited = [active, other.active].compactMap { $0?.entries }.joined()
      .filter { $0.start.most != nil }
    for pain in other.pains {
      let mine = pains.firstIndex { $0.part == pain.part && $0.isLeft == pain.isLeft }
      if let mine {
        pains[mine] = pains[mine].merged(with: pain)
      } else {
        pains.append(pain)
      }
    }
    pains.sort {
      ($0.at, "\($0.part) \($0.isLeft as Any)") < ($1.at, "\($1.part) \($1.isLeft as Any)")
    }
    let closedIDs = Array(
      Set(
        (closedWorkouts ?? []) + (other.closedWorkouts ?? [])
          + [closed, other.closed].compactMap { $0 })
    ).sorted { $0.uuidString < $1.uuidString }
    closedWorkouts = closedIDs.isEmpty ? nil : closedIDs
    if active == nil, let theirs = other.active,
      !(closedWorkouts ?? []).contains(theirs.id),
      !workouts.contains(where: { $0.id == theirs.id })
    {
      active = theirs
    }
    var waiting: [UUID: Workout] = [:]
    for incoming in (otherSessions ?? []) + (other.otherSessions ?? [])
      + [other.active].compactMap({ $0 })
    {
      if let index = workouts.firstIndex(where: { $0.id == incoming.id }) {
        workouts[index].merge(incoming)
      } else if active?.id == incoming.id {
        active?.merge(incoming)
      } else if !(closedWorkouts ?? []).contains(incoming.id) {
        if var saved = waiting[incoming.id] {
          saved.merge(incoming)
          waiting[incoming.id] = saved
        } else {
          waiting[incoming.id] = incoming
        }
      } else {
        keep(closed: incoming)
      }
    }
    // One was started on each. The one with the most sets goes on, on both, and the other waits. One
    // that was forgotten does not take over.
    if let mine = active, let id = other.active?.id, let theirs = waiting[id],
      theirs.isAhead(of: mine)
    {
      waiting[id] = nil
      if let at = workouts.firstIndex(where: { $0.id == mine.id }) {
        workouts[at].merge(mine)
      } else if (closedWorkouts ?? []).contains(mine.id) {
        keep(closed: mine)
      } else {
        waiting[mine.id] = mine
      }
      active = theirs
    }
    let retained = waiting.values.sorted { $0.id.uuidString < $1.id.uuidString }
    otherSessions = retained.isEmpty ? nil : retained
    if let current = active {
      if let index = workouts.firstIndex(where: { $0.id == current.id }) {
        workouts[index].merge(current)
        active = nil
      } else if closedWorkouts?.contains(current.id) == true {
        keep(closed: current)
        active = nil
      }
    }
    // It was chosen on one device while the other went on with the session.
    if let options, let mine = active, options.since > mine.options?.since ?? .distantPast {
      active?.follow(options, at: mine.changed)
    }
    keepHeaviest()
    keepLimits(limited)
    if var workout = active {
      let changed = workout.changed
      func isOut(_ lift: Lift) -> Bool {
        left.contains(lift.id) && effect(on: lift, at: changed) == .out
      }
      if workout.entries.contains(where: { !$0.isDone && isOut($0.lift) }) {
        workout.leaveOut(at: changed, keeping: true, isOut)
        carry { $0 = workout }
      }
    }
    remember(other.undone ?? [])
    for index in workouts.indices.reversed() {
      let keys = Set(workouts[index].entries.flatMap(\.done).map(\.key))
      let gone = (undone ?? []).filter { keys.contains($0.key) }
      if !gone.isEmpty {
        var copy = workouts[index]
        copy.entries[0].removed = gone
        workouts[index].merge(copy)
      }
      guard !workouts[index].hasSets else { continue }
      remember(workouts[index].undone)
      closedWorkouts = Array(Set((closedWorkouts ?? []) + [workouts[index].id]))
        .sorted { $0.uuidString < $1.uuidString }
      workouts.remove(at: index)
    }
  }
  /// What was said to be the heaviest where it is done, also of what was chosen without knowing.
  private mutating func keepHeaviest() {
    guard var workout = active else { return }
    for index in workout.entries.indices where !workout.entries[index].isDone {
      let lift = workout.entries[index].lift
      let there = lift.place.flatMap { id in spots.first { $0.id == id } } ?? spot
      workout.entries[index].lift.top = there.tops?[lift.stock]
    }
    active = workout
  }
  /// A limit taken back on one device stays while a pain it had not heard of still asks for it.
  private mutating func keepLimits(_ limited: [Workout.Entry]) {
    guard var current = active else { return }
    var known: [Int: Workout.Entry] = [:]
    for (index, entry) in current.entries.enumerated()
    where !entry.isDone && entry.start.most == nil
      && effect(on: entry.lift, at: current.changed) == .lighter
    {
      if entry.currentWorking.isEmpty {
        let light = start(entry.lift, now: current.changed)
        if (light.kg, light.reps) < (entry.start.kg, entry.start.reps) {
          current.entries[index].start = light
          current.entries[index].start.warmups = min(entry.start.warmups, light.warmups)
        }
      }
      let theirs =
        limited.filter { $0.isSame(as: entry) && $0.lift.machine?.id == entry.lift.machine?.id }
        .min { ($0.start.most ?? 0) < ($1.start.most ?? 0) }
      guard let theirs else { continue }
      // The merge leaves these be when the limits are the same.
      current.entries[index].sets = max(entry.working.count, 1, min(entry.sets, theirs.sets))
      current.entries[index].start.reps = min(current.entries[index].start.reps, theirs.start.reps)
      var other = current.entries[index]
      (other.start.most, other.start.reps) = (theirs.start.most, theirs.start.reps)
      other.sets = theirs.sets
      other.painChanged = entry.painChanged ?? current.changed
      known[index] = other
    }
    // The limit is taken in as from the other device, by the same rules.
    if !known.isEmpty {
      var other = current
      for (index, entry) in known { other.entries[index] = entry }
      current.merge(other)
    }
    active = current
  }
  /// The session was ended on a device that had none of its sets, so it was not kept there.
  private mutating func keep(closed session: Workout) {
    guard session.hasSets else { return remember(session.undone) }
    var workout = session
    workout.ended = workout.entries.flatMap(\.done).map(\.at).max()
    workout.tidy()
    workouts.append(workout)
    sortWorkouts()
  }
  private mutating func remember(_ sets: [Done]) {
    let all = Dictionary(((undone ?? []) + sets).map { ($0.key, $0) }) { $0.merged(with: $1) }
    undone = all.isEmpty ? nil : all.values.sorted { $0.key < $1.key }
  }
}

/// The straight line that fits some values best.
nonisolated struct Fitted {
  /// A day, and how sure it is.
  var slope: Double, error: Double
  private var x: Double, y: Double
  /// Few values can lie on a line by chance, so their usual noise counts as four more.
  init?(_ days: [Double], _ values: [Double], noise: Double = 0) {
    let count = Double(days.count)
    let (x, y) = (days.reduce(0, +) / count, values.reduce(0, +) / count)
    let down = days.reduce(0) { $0 + ($1 - x) * ($1 - x) }
    guard down > 0 else { return nil }
    let slope = zip(days, values).reduce(0) { $0 + ($1.0 - x) * ($1.1 - y) } / down
    let left = zip(days, values).reduce(0) { sum, one in
      let off = one.1 - y - (one.0 - x) * slope
      return sum + off * off
    }
    (self.x, self.y, self.slope) = (x, y, slope)
    error = ((left + 4 * noise * noise) / (count + 2) / down).squareRoot()
  }
  func at(_ day: Double) -> Double { y + slope * (day - x) }
}

/// How the strength in one exercise went.
nonisolated struct Climb: Sendable {
  var times: [Exposure]
  /// Where the line begins, and how far up it goes to the last time, in kilos lifted once, or
  /// repetitions without a weight.
  var from: Double, rise: Double
  /// How much of the strength at the start was gained or lost.
  var share: Double
  /// Whether it is more than chance, at twice its error.
  var isClear: Bool
  /// In whole kilos or repetitions, and nothing when it is not clear.
  var gain: Int { isClear ? Int(rise.rounded()) : 0 }
  /// The ends of the line as they are shown, so that the gain is the difference between them.
  var ends: (from: Int, to: Int) { (Int(from.rounded()), Int(from.rounded()) + gain) }
  var text: String {
    guard gain != 0 else { return "About the same" }
    let unit = times.contains { $0.body > 0 } ? abs(gain) == 1 ? "rep" : "reps" : "kg"
    return "\(gain > 0 ? "+" : "\u{2212}")\(abs(gain)) \(unit)"
  }
}

nonisolated extension Collection where Element == Exposure {
  /// The same times with strength measured in one way. When what was left is unknown for one of them,
  /// all are measured by the repetitions done. Otherwise no answer would look like less strength.
  var comparable: [Exposure] {
    let isFromRepsDone = contains { $0.isFromRepsDone || $0.isLeftUnknown }
    return map {
      var copy = $0
      copy.isFromRepsDone = isFromRepsDone
      return copy
    }
  }
}

nonisolated extension [Exposure] {
  /// The times without the first careful ones. While every set has 4 or more left, the strength is only
  /// the least it can be, and the climb from there is not somebody getting stronger.
  var withoutCareful: [Exposure] {
    Array(drop { $0.sets.allSatisfy { ($0.left ?? 0) >= 4 } })
  }
  /// How strength went, as the straight line that fits all the times best, so that one bad day does not
  /// decide it. Five times over four weeks are the least, our own judgement.
  var climb: Climb? {
    let times = withoutCareful
    guard times.count >= 5, let first = times.first, let last = times.last,
      last.date.timeIntervalSince(first.date) >= 28 * Log.day
    else { return nil }
    let days = times.map { $0.date.timeIntervalSince(first.date) / Log.day }
    let values = times.map(\.best)
    // Repetitions without a weight are from 30 that stand for the body, as in `best`.
    let body = last.body > 0 ? 30.0 : 0
    let usual = 0.04 * (values.reduce(0, +) / Double(values.count) + body)
    let long = days[days.count - 1]
    guard let line = Fitted(days, values, noise: usual), line.at(0) + body > 0 else { return nil }
    return Climb(
      times: times, from: line.at(0), rise: line.slope * long,
      share: line.slope * long / (line.at(0) + body), isClear: abs(line.slope) >= 2 * line.error)
  }
  /// How long it was from the first to the last: days under two weeks, and then weeks.
  var span: String? {
    guard count > 1, let first, let last else { return nil }
    let days = Swift.max(1, Int((last.date.timeIntervalSince(first.date) / Log.day).rounded()))
    let weeks = Int((Double(days) / 7).rounded())
    return days == 1 ? "1 day" : days < 14 ? "\(days) days" : "\(weeks) weeks"
  }
  /// What a chart goes from and to. The room around it keeps one kilo from looking like twenty.
  var room: ClosedRange<Double> {
    let all = map(\.best)
    return ((all.min() ?? 0) * 0.97 - 1)...((all.max() ?? 0) * 1.03 + 1)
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
/// What the main button is for. A tap just after it changed was for the one that was there.
nonisolated struct MainButton: Equatable, Sendable {
  let session: UUID?
  let isOver, isResting, isStretch: Bool
}

nonisolated extension Log {
  func mainButton(at now: Date) -> MainButton {
    MainButton(
      session: active?.id, isOver: active?.isOver == true,
      isResting: active?.restFrom != nil && active?.restUntil.map { $0 > now } == true,
      isStretch: active?.current.lift.way == .stretch)
  }
}

nonisolated extension Log {
  /// The energy the sessions took in a day of the last four weeks, over that at rest. Lifting is
  /// 3.5 times rest (10.1016/j.jshs.2023.10.010).
  func energy(kg: Double, at now: Date) -> Double {
    let from = now - 28 * Self.day
    let seconds = workouts.filter { $0.began > from && $0.began <= now }.reduce(0) {
      $0 + $1.seconds
    }
    return seconds / 3600 * 2.5 * kg / 28
  }
  /// Hard sets for a group of muscles. A set where they only help counts half.
  func sets(of group: Set<String>, from: Date = .distantPast, to: Date = .distantFuture) -> Double {
    worked.reduce(0) { sum, set in
      guard set.1.at >= from, set.1.at < to else { return sum }
      return sum + set.0.share(of: group)
    }
  }
  /// The exercise a group is trained with most, which is the one worth following.
  func mainLift(of group: Set<String>) -> Lift? {
    mostDone { !group.isDisjoint(with: $0.main) }
  }
  /// The same for a part. An exercise the muscle only helps in counts when no other was done.
  func mainLift(of part: MusclePart, in byID: [String: Exercise]) -> Lift? {
    let fits = { (lift: Lift) in byID[lift.id].map(part.has) == true }
    return mostDone { $0.main.contains(part.muscle) && fits($0) } ?? mostDone(fits)
  }
  private func mostDone(_ isCounted: (Lift) -> Bool) -> Lift? {
    let lifts = worked.map(\.0).filter { $0.isHard && isCounted($0) }
    let counts = Dictionary(grouping: lifts, by: \.id)
    return counts.values.max { ($0.count, $1[0].id) < ($1.count, $0[0].id) }?.first
  }
  private var worked: [(Lift, Done)] {
    (workouts + [active].compactMap(\.self)).flatMap { workout in
      workout.entries.flatMap { entry in entry.working.map { (entry.lift, $0) } }
    }
  }
  /// From 0 to 1. Our own judgement: ten sets empty a muscle, and most of it is back after
  /// three days.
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
  /// How rested a muscle is when it can be trained hard again.
  static let isRested = 0.8
  /// The one thing to say about a group. Pain comes before rest, and rest before whether the sets are done.
  func state(
    of group: Set<String>, goal: Int, at now: Date, _ calendar: Calendar = .current
  ) -> MuscleState {
    if pains.contains(where: { $0.counts(at: now) && group.contains($0.part) }) { return .pain }
    let rested = rested(at: now)
    if group.contains(where: { rested[$0, default: 1] < Self.isRested }) { return .resting }
    let done = sets(of: group, from: Self.week(to: now, calendar))
    return done >= Double(max(1, goal)) ? .done : .ready
  }
}
