import Foundation

/// One session, from the first set to the last. It is a value, so it can be saved after every
/// tap and sent between the phone and the watch.
nonisolated struct Workout: Codable, Identifiable, Hashable, Sendable {
  struct Entry: Codable, Hashable, Sendable {
    var lift: Lift, sets: Int, together: String?
    /// What the first set is, decided when the session starts.
    var start: Start
    var done: [Done] = []
    var replaced: String?
    var removed: [Done]?

    var working: [Done] { done.filter { !$0.isWarmup } }
    var currentWorking: [Done] {
      working.filter { !lift.separatesMachines || $0.machine?.id == lift.machine?.id }
    }
    var isDone: Bool { working.count >= sets }
  }
  struct Start: Codable, Hashable, Sendable {
    var kg: Double, reps: Int, isFirst: Bool, warmups: Int, gain: Double
    /// The weight was worked out from the same exercise done in another way.
    var isNewWay: Bool?
    var tooHeavy: Bool?
  }
  var id = UUID()
  var name: String, plan: Int, began: Date, changed: Date
  var ended: Date?
  var isEasy = false
  var entries: [Entry]
  /// The one being done.
  var at = 0
  var restUntil: Date?
  var restFrom: Date?
  var finishConflict: Bool?
  var acceptedFinish: [String]?

  var isOver: Bool { entries.allSatisfy(\.isDone) }
  var current: Entry { entries[at] }

  /// The set to do now, ready to be confirmed.
  var target: Target {
    let entry = current
    let lift = entry.lift
    let first = Target(
      kg: entry.start.kg, reps: entry.start.reps,
      reason: lift.way == .stretch
        ? .hold
        : entry.start.isFirst
          ? .first
          : lift.way == .fast
            ? .fast
            : entry.start.isNewWay == true
              ? .newWay : entry.start.gain > 0 ? .up(entry.start.gain) : .same)
    guard let last = entry.currentWorking.last else {
      let warmups = Coach.warmup(lift, to: entry.start.kg)
      let count = entry.done.count { !lift.separatesMachines || $0.machine?.id == lift.machine?.id }
      let done = count + warmups.count - entry.start.warmups
      return entry.start.warmups > count && warmups.indices.contains(done)
        ? warmups[done] : first
    }
    if isEasy, lift.isHard { return Target(kg: last.kg, reps: lift.reps.lowerBound, reason: .easy) }
    return Coach.next(lift, after: last, isFirst: entry.start.isFirst)
  }

  mutating func log(kg: Double, reps: Int, left: Int?, felt: Felt? = nil, at now: Date) {
    let warming = target.reason == .warmup
    var set = Done(kg: kg, reps: reps, left: left, at: now, isWarmup: warming, felt: felt)
    set.id = UUID()
    set.revision = UUID()
    set.machine = current.lift.machine
    set.unit = current.lift.unit
    set.enteredWeight = current.lift.unit.value(kg)
    entries[at].done.append(set)
    changed = now
    let lift = current.lift
    // The other in the pair is ready while this one rests.
    if !warming, let next = partner() {
      at = next
      rest(entries[next].working.count == current.working.count ? 20 : lift.rest, from: now)
      return
    }
    if current.isDone { moveOn() }
    if isOver {
      (restFrom, restUntil) = (nil, nil)
    } else {
      rest(warming ? 60 : lift.rest, from: now)
    }
  }
  private mutating func rest(_ seconds: TimeInterval, from now: Date) {
    (restFrom, restUntil) = (now, now + seconds)
  }
  private func partner() -> Int? {
    guard let letter = current.together else { return nil }
    return entries.indices.filter {
      $0 != at && entries[$0].together == letter && !entries[$0].isDone
    }
    .min { entries[$0].working.count < entries[$1].working.count }
  }
  private mutating func moveOn() {
    if let next = entries.indices.first(where: { !entries[$0].isDone }) { at = next }
  }

  mutating func skipRest(at now: Date) {
    (restFrom, restUntil, changed) = (nil, nil, now)
  }
  mutating func restMore(_ seconds: TimeInterval, at now: Date) {
    guard let until = restUntil else { return }
    restUntil = until + seconds
    changed = now
  }

  /// Takes the last set back, wherever in the session it was.
  mutating func undo(at now: Date) {
    guard
      let last = entries.indices.filter({ !entries[$0].done.isEmpty })
        .max(by: { entries[$0].done.last!.at < entries[$1].done.last!.at })
    else { return }
    var removed = entries[last].done.removeLast()
    removed.ancestors = Array(Set((removed.ancestors ?? []) + [removed.version]))
    removed.revision = UUID()
    removed.isRemoved = true
    entries[last].removed = (entries[last].removed ?? []) + [removed]
    at = last
    skipRest(at: now)
  }
  /// The equipment is taken, so the rest of the session comes first.
  mutating func later(at now: Date) {
    guard let next = entries.indices.first(where: { $0 > at && !entries[$0].isDone }) else {
      return
    }
    let entry = entries.remove(at: at)
    entries.append(entry)
    at = next - 1
    changed = now
  }
  /// Ends what is left of the exercises that are not to be done. The sets that are done stay.
  mutating func leaveOut(at now: Date, _ isOut: (Lift) -> Bool) {
    let doing = current.lift
    for index in entries.indices where isOut(entries[index].lift) && !entries[index].isDone {
      entries[index].sets = entries[index].working.count
    }
    entries.removeAll { $0.sets == 0 }
    at =
      entries.firstIndex { $0.lift == doing && !$0.isDone }
      ?? entries.firstIndex { !$0.isDone } ?? 0
    changed = now
    if isOver || current.lift != doing { skipRest(at: now) }
  }
  /// Sets that are done stay with the exercise they were done on.
  mutating func swap(to lift: Lift, start: Start, at now: Date) {
    let old = current
    var new = Entry(
      lift: lift, sets: max(1, old.sets - old.working.count), together: old.together, start: start)
    new.replaced = old.lift.id
    if old.done.isEmpty {
      entries[at] = new
    } else {
      entries[at].sets = old.working.count
      entries.insert(new, at: at + 1)
      at += 1
    }
    skipRest(at: now)
  }

  /// The exercises with more than last time, and how much. An easy session is meant to be less, so
  /// it is neither compared nor compared with.
  func gains(after log: Log) -> [(lift: Lift, gain: Gain)] {
    guard !isEasy else { return [] }
    return entries.filter(\.lift.isHard).compactMap { entry in
      let last = log.history(for: entry.lift, includeConflicts: false).last {
        $0.date < began && !$0.isEasy && $0.way == entry.lift.way
      }
      let sets = entry.currentWorking.filter { $0.alternatives == nil }
      return last.flatMap { Gain(from: $0.sets, to: sets) }.map { (entry.lift, $0) }
    }
  }

  /// About how long it takes: the sets, the rests, and finding the next equipment.
  var minutes: Int { Int((seconds / 60).rounded()) }
  var seconds: TimeInterval {
    let kept = entries.filter { $0.sets > 0 }
    return kept.reduce(0) { sum, entry in
      let isPaired = entry.together != nil && kept.count { $0.together == entry.together } > 1
      let rest = isPaired ? (20 + entry.lift.rest) / 2 : entry.lift.rest
      return sum + Double(entry.sets) * (entry.lift.work + rest) + Double(entry.start.warmups) * 85
        + 60
    }
  }

  mutating func merge(_ other: Workout) {
    precondition(id == other.id)
    let mine = self
    if other.changed > changed { self = other }
    for incoming in (other.changed > mine.changed ? mine : other).entries {
      if ended != nil, incoming.done.isEmpty, (incoming.removed ?? []).isEmpty { continue }
      guard
        let index = entries.firstIndex(where: {
          $0.lift.id == incoming.lift.id && $0.lift.way == incoming.lift.way
            && $0.replaced == incoming.replaced
        })
      else {
        if !incoming.done.isEmpty || !(incoming.removed ?? []).isEmpty { entries.append(incoming) }
        continue
      }
      let all =
        entries[index].done + (entries[index].removed ?? [])
        + incoming.done + (incoming.removed ?? [])
      var sets: [String: Done] = [:]
      for set in all {
        sets[set.key] = sets[set.key].map { $0.merged(with: set, body: incoming.lift.body) } ?? set
      }
      entries[index].done = sets.values.filter { $0.isRemoved != true || $0.alternatives != nil }
        .sorted { $0.at == $1.at ? $0.key < $1.key : $0.at < $1.at }
      let removed = sets.values.filter { $0.isRemoved == true && $0.alternatives == nil }
        .sorted { $0.key < $1.key }
      entries[index].removed = removed.isEmpty ? nil : removed
    }
    if (mine.ended == nil) != (other.ended == nil) {
      let finished = mine.ended == nil ? other : mine
      let live = mine.ended == nil ? mine : other
      let keys = Set(finished.entries.flatMap(\.done).map(\.key))
      let accepted = Set((mine.acceptedFinish ?? []) + (other.acceptedFinish ?? []))
      if live.entries.flatMap(\.done).contains(where: {
        !keys.contains($0.key) && !accepted.contains($0.key)
      }) {
        finishConflict = true
      }
    }
    ended = mine.ended ?? other.ended
    let accepted = Array(Set((mine.acceptedFinish ?? []) + (other.acceptedFinish ?? []))).sorted()
    acceptedFinish = accepted.isEmpty ? nil : accepted
    changed = max(mine.changed, other.changed)
    if !entries.indices.contains(at) { at = 0 }
  }
}

/// More than last time, by the one thing that says it best: weight, then sets, then repetitions.
nonisolated enum Gain: Equatable, Sendable {
  case kg(Double)
  case sets(Int)
  case reps(Int)

  /// Sets and repetitions are only compared at the heaviest weight, when it is the same.
  init?(from last: [Done], to now: [Done]) {
    guard let before = last.map(\.kg).max(), let top = now.map(\.kg).max(), top >= before - 0.05
    else {
      return nil
    }
    guard abs(top - before) <= 0.05 else {
      self = .kg(top - before)
      return
    }
    let (old, new) = (
      last.filter { abs($0.kg - top) <= 0.05 }, now.filter { abs($0.kg - top) <= 0.05 }
    )
    let reps = new.reduce(0) { $0 + $1.reps } - old.reduce(0) { $0 + $1.reps }
    guard reps > 0 else { return nil }
    self = new.count > old.count ? .sets(new.count - old.count) : .reps(reps)
  }
}
