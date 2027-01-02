import Foundation

/// One session, from the first set to the last. It is a value, so it can be saved after every
/// tap and sent between the phone and the watch.
nonisolated struct Workout: Codable, Identifiable, Hashable, Sendable {
  struct Entry: Codable, Hashable, Sendable {
    var lift: Lift, sets: Int
    /// What the first set is, decided when the session starts.
    var start: Start
    var done: [Done] = []
    var replaced: String?
    var removed: [Done]?
    /// When it last followed a machine that was chosen or got other weights.
    var machineChanged: Date?
    /// When pain, or taking pain back, last changed how it starts.
    var painChanged: Date?

    func isSame(as other: Self) -> Bool {
      lift.id == other.lift.id && lift.way == other.lift.way && replaced == other.replaced
    }
    var working: [Done] { done.filter { !$0.isWarmup } }
    var currentWorking: [Done] {
      working.filter { !lift.separatesMachines || $0.machine?.id == lift.machine?.id }
    }
    var isDone: Bool { working.count >= sets }
    /// It is to be lighter, and there is nothing lighter, so there is less of it.
    var cannotBeLighter: Bool { start.most.map { $0 <= lift.lightest } ?? false }
  }
  struct Start: Codable, Hashable, Sendable {
    var kg: Double, reps: Int, isFirst: Bool, warmups: Int, gain: Double
    /// The weight was worked out from the same exercise done in another way.
    var isNewWay: Bool?
    var tooHeavy: Bool?
    /// Not more than this today. It is forgotten when the session is over.
    var most: Double?
    /// Lighter since it is long ago.
    var isAway: Bool?
    /// The first time on this cable, after another one.
    var isNewCable: Bool?
  }
  var id = UUID()
  var name: String, plan: Int, began: Date, changed: Date
  var ended: Date?
  var isEasy = false
  /// How it is done, when that was chosen.
  var options: Options?
  var entries: [Entry]
  /// The one being done.
  var at = 0
  var restUntil: Date?
  /// The set the last rest came after. It stands when that rest is skipped, and `restChanged` says
  /// when, so that another device does not bring it back.
  var restFrom: Date?
  var restChanged: Date?

  var isOver: Bool { entries.allSatisfy(\.isDone) }
  var current: Entry { entries[at] }
  /// Warm-up sets are off, and this is the first exercise in the session that would have had them.
  var isUnwarmed: Bool {
    func isHeavy(_ entry: Entry) -> Bool {
      !Coach.warmup(entry.lift, to: entry.start.kg).isEmpty
    }
    return options?.warmsUp == false && current.done.isEmpty && isHeavy(current)
      && !entries.contains { !$0.done.isEmpty && isHeavy($0) }
  }

  /// The set to do now, ready to be confirmed.
  var target: Target {
    let entry = current
    let lift = entry.lift
    var first = Target(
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
      // The heaviest here can have been said after this was worked out.
      if lift.top != nil, first.kg > lift.heaviest {
        first = Coach.fitted(first, to: lift, isEasy: entry.start.most != nil || isEasy)
        // It is no longer more than last time.
        if case .up = first.reason { first.reason = .same }
      }
      let warmups = Coach.warmup(lift, to: first.kg)
      let count = entry.done.count { !lift.separatesMachines || $0.machine?.id == lift.machine?.id }
      let done = count + warmups.count - entry.start.warmups
      return entry.start.warmups > count && warmups.indices.contains(done)
        ? warmups[done] : first
    }
    let next = target(after: last, in: entry)
    let isOther =
      if let old = last.machine, let machine = lift.machine {
        (old.unit, old.weights) != (machine.unit, machine.weights)
      } else {
        false
      }
    // The machine got other weights after the last set, or a heaviest here that is under it.
    guard isOther || lift.top != nil && next.kg > lift.heaviest else { return next }
    // The last set may not be there any more.
    var there = Coach.fitted(next, to: lift)
    guard there.kg != next.kg else { return next }
    let isLower = there.kg < next.kg
    there.reason = .same
    // It is to be light, so what is missing in weight is not made up for.
    if entry.start.most != nil || isEasy && lift.isHard {
      there.reps = isLower ? next.reps : lift.reps.lowerBound
      if isLower, next.reason == .easy { there.reason = .easy }
    }
    return there
  }
  private func target(after last: Done, in entry: Entry) -> Target {
    let lift = entry.lift
    if let limit = entry.start.most {
      let most = min(limit, last.kg)
      let next = Coach.next(lift, after: last)
      // A set over the limit was with nothing as light, so it is one of the weights there are.
      return next.kg <= most && last.kg <= most
        ? next
        : Target(
          kg: last.kg > limit ? min(lift.lighter(limit), last.kg) : most, reps: lift.reps.lowerBound,
          reason: .easy)
    }
    if isEasy, lift.isHard {
      let kg = last.kg > lift.heaviest ? lift.lighter(lift.heaviest) : last.kg
      return Target(kg: kg, reps: lift.reps.lowerBound, reason: .easy)
    }
    return Coach.next(
      lift, after: last, isFirst: entry.start.isFirst,
      isHalf: entry.start.isNewCable == true && entry.currentWorking.count == 1)
  }

  mutating func log(kg: Double, reps: Int, left: Int?, felt: Felt? = nil, at now: Date) {
    let warming = target.reason == .warmup
    var set = Done(kg: kg, reps: reps, left: left, at: now, isWarmup: warming, felt: felt)
    set.id = UUID()
    set.revision = UUID()
    (set.machine, set.place) = (current.lift.machine, current.lift.place)
    set.unit = current.lift.unit
    set.enteredWeight = current.lift.unit.value(kg)
    entries[at].done.append(set)
    changed = now
    let lift = current.lift
    if current.isDone { moveOn() }
    let until = isOver ? nil : now + (warming ? 60 : rest(after: lift))
    (restFrom, restUntil, restChanged) = (now, until, now)
  }
  private func rest(after lift: Lift) -> TimeInterval { (options ?? Options()).rest(after: lift) }
  private mutating func moveOn() {
    if let next = entries.indices.first(where: { !entries[$0].isDone }) { at = next }
  }

  mutating func skipRest(at now: Date) {
    (restUntil, restChanged, changed) = (nil, now, now)
  }
  mutating func restMore(_ seconds: TimeInterval, at now: Date) {
    guard let until = restUntil else { return }
    (restUntil, restChanged, changed) = (until + seconds, now, now)
  }

  /// Takes the last set back, wherever in the session it was.
  mutating func undo(at now: Date) {
    guard
      let last = entries.indices.filter({ !entries[$0].done.isEmpty })
        .max(by: { entries[$0].done.last!.at < entries[$1].done.last!.at })
    else { return }
    entries[last].removed =
      (entries[last].removed ?? []) + [entries[last].done.removeLast().gone]
    at = last
    skipRest(at: now)
  }
  /// Takes sets out, wherever they are. What is being done now stays, unless it is done.
  mutating func remove(_ keys: Set<String>, at now: Date) {
    for index in entries.indices {
      let gone = entries[index].done.filter { keys.contains($0.key) }.map(\.gone)
      guard !gone.isEmpty else { continue }
      entries[index].done.removeAll { keys.contains($0.key) }
      entries[index].removed = (entries[index].removed ?? []) + gone
    }
    if entries.indices.contains(at), current.isDone { moveOn() }
    changed = now
  }
  /// The equipment is taken, so the rest of the session comes first.
  mutating func later(at now: Date) {
    // A later one can be on while an earlier one is left.
    let left = entries.indices.filter { $0 != at && !entries[$0].isDone }
    guard let next = left.first(where: { $0 > at }) ?? left.first else { return }
    let entry = entries.remove(at: at)
    entries.append(entry)
    at = next > at ? next - 1 : next
    changed = now
  }
  /// The exercises with something left to do.
  var undoneCount: Int { entries.count { !$0.isDone } }
  /// Another exercise comes now. The first that is not done comes after it. A rest goes on, since
  /// the body needs it whatever comes next.
  mutating func go(to entry: Entry, at now: Date) {
    guard let index = index(of: entry), index != at, !entries[index].isDone else { return }
    at = index
    changed = now
  }
  /// Leaves one out of this session. The last one is not, since that is to end the session.
  mutating func leaveOut(_ entry: Entry, at now: Date) {
    guard let index = index(of: entry), !entries[index].isDone, undoneCount > 1 else { return }
    leaveOut(at: now) { $0 == entry.lift }
  }
  /// Takes one back that was left out, with as many sets as it had.
  mutating func bringBack(_ entry: Entry, to place: Int, at now: Date) {
    let wasOver = isOver
    if let index = index(of: entry) {
      entries[index].sets = max(entries[index].sets, entry.sets)
    } else {
      var entry = entry
      // What was undone in it is with the first exercise now.
      entry.removed = nil
      let index = min(place, entries.count)
      entries.insert(entry, at: index)
      if index <= at, entries.count > 1 { at += 1 }
    }
    changed = now
    if wasOver { moveOn() }
  }
  private func index(of entry: Entry) -> Int? {
    let same = entries.indices.filter {
      entries[$0].lift == entry.lift && entries[$0].replaced == entry.replaced
    }
    return same.first { !entries[$0].isDone } ?? same.first
  }
  /// Ends what is left of the exercises that are not to be done. The sets that are done stay, and
  /// with `keeping` so does every other exercise, as after a merge.
  mutating func leaveOut(at now: Date, keeping: Bool = false, _ isOut: (Lift) -> Bool) {
    let doing = current.lift
    for index in entries.indices where isOut(entries[index].lift) && !entries[index].isDone {
      entries[index].sets = entries[index].working.count
    }
    func isGone(_ entry: Entry) -> Bool {
      entry.sets == 0 && (!keeping || entry.done.isEmpty && isOut(entry.lift))
    }
    let removed = entries.filter(isGone).flatMap { $0.removed ?? [] }
    entries.removeAll(where: isGone)
    if !removed.isEmpty, !entries.isEmpty {
      entries[0].removed = (entries[0].removed ?? []) + removed
    }
    at =
      entries.firstIndex { $0.lift == doing && !$0.isDone }
      ?? entries.firstIndex { !$0.isDone } ?? 0
    changed = now
    if isOver { skipRest(at: now) }
  }
  /// The exercise goes on with what a machine has now. `start` is how it would start with that.
  mutating func select(_ lift: Lift, start: Start, for index: Int, at now: Date) {
    let old = entries[index]
    (entries[index].lift, entries[index].start, changed) = (lift, start, now)
    entries[index].machineChanged = now
    // A limit from pain stands. Weights on another machine cannot be compared with it.
    if let was = old.lift.machine?.id, was != lift.machine?.id { return }
    guard let most = old.start.most else {
      // Before the first set, less weight in an easy session is not more repetitions either. The few
      // repetitions of a weight that was too heavy do not count.
      if isEasy, lift.isHard, old.currentWorking.isEmpty, start.kg < old.start.kg {
        entries[index].start.reps = min(start.reps, max(old.start.reps, lift.reps.lowerBound))
      }
      return
    }
    let last = old.currentWorking.last
    let limit = min(most, last?.kg ?? most, start.most ?? most)
    let light = lift.lighter(limit)
    entries[index].start.most = limit
    entries[index].start.reps = min(start.reps, old.start.reps)
    if start.kg > light {
      (entries[index].start.kg, entries[index].start.gain) = (light, 0)
    }
    // Only what is lost in changing between units is let through.
    guard light > limit + 0.000_001, !old.isDone else { return }
    // Nothing is light enough, and the last set was lighter than all there is.
    if last != nil {
      entries[index].sets = entries[index].working.count
      if at == index { moveOn() }
      if isOver { skipRest(at: now) }
    } else {
      (entries[index].start.kg, entries[index].start.reps) = (light, lift.reps.lowerBound)
      if !old.cannotBeLighter { entries[index].sets = max(1, old.sets - 1) }
    }
  }
  /// What is left of an exercise that hurts is lighter, once in a session. `start` is how it would
  /// start with the pain.
  mutating func lighten(_ lift: Lift, to start: Start, at now: Date) {
    // What is fast is not steered between sets, so only one that has not begun is changed.
    guard lift.isHard else {
      for index in entries.indices where entries[index].lift == lift && entries[index].done.isEmpty
      {
        let warmups = min(entries[index].start.warmups, start.warmups)
        entries[index].start = start
        entries[index].start.warmups = warmups
      }
      return
    }
    for index in entries.indices
    where entries[index].lift == lift && !entries[index].isDone && entries[index].start.most == nil
    {
      let old = entries[index].start
      if let last = entries[index].currentWorking.last {
        entries[index].start.most = min(last.kg, lift.lighter(last.kg * 0.9))
      } else {
        entries[index].start = start
        entries[index].start.warmups = min(old.warmups, start.warmups)
        if start.kg > old.kg {
          (entries[index].start.kg, entries[index].start.most) = (old.kg, old.kg)
        }
      }
      if entries[index].start.most != nil { entries[index].painChanged = now }
      if isOverLimit(entries[index]) {
        entries[index].sets = entries[index].working.count
      } else if entries[index].cannotBeLighter {
        entries[index].sets = max(1, entries[index].working.count, entries[index].sets - 1)
      }
    }
    if entries.indices.contains(at), current.isDone { moveOn() }
    if isOver { skipRest(at: now) }
  }
  /// A set is done, and nothing there is now is as light as the limit from pain.
  private func isOverLimit(_ entry: Entry) -> Bool {
    guard !entry.currentWorking.isEmpty, let most = entry.start.most else { return false }
    // Only what is lost in changing between units is let through.
    return entry.lift.lighter(most) > most + 0.000_001
  }
  /// The exercises, sets and weights as they were. What was done since stays, and so does another
  /// exercise that was chosen since.
  mutating func restore(_ old: Workout, at now: Date) {
    for (place, entry) in old.entries.enumerated() {
      let mine = entries.firstIndex {
        $0.lift.id == entry.lift.id && $0.lift.way == entry.lift.way
          && $0.replaced == entry.replaced
      }
      if let mine {
        entries[mine].sets = max(entries[mine].sets, entry.sets)
        if entries[mine].start.most != entry.start.most { entries[mine].painChanged = now }
        entries[mine].start = entry.start
      } else if !entries.contains(where: { $0.replaced == entry.lift.id }) {
        var entry = entry
        (entry.removed, entry.painChanged) = (nil, now)
        entries.insert(entry, at: min(place, entries.count))
        if place <= at, entries.count > 1 { at += 1 }
      }
    }
    if let index = index(of: old.current), !entries[index].isDone { at = index }
    if current.isDone { moveOn() }
    changed = now
  }
  /// Sets that are done stay with the exercise they were done on.
  mutating func swap(to lift: Lift, start: Start, at now: Date) {
    let old = current
    var new = Entry(
      lift: lift, sets: max(1, old.sets - old.working.count), start: start)
    new.replaced = old.lift.id
    if old.done.isEmpty {
      new.removed = old.removed
      entries[at] = new
    } else {
      entries[at].sets = old.working.count
      entries.insert(new, at: at + 1)
      at += 1
    }
    changed = now
  }

  /// The exercises with more than last time, and how much. An easy session is meant to be less, so
  /// it is neither compared nor compared with.
  func gains(after log: Log) -> [(lift: Lift, gain: Gain)] {
    guard !isEasy else { return [] }
    return entries.filter(\.lift.isHard).compactMap { entry in
      let last = log.strong(for: entry.lift).last {
        $0.date < began && !$0.isEasy && $0.way == entry.lift.way
      }
      let sets = entry.currentWorking.filter { $0.alternatives == nil }
      return last.flatMap { Gain(from: $0.sets, to: sets) }.map { (entry.lift, $0) }
    }
  }

  /// About how long it takes: the sets, the rests, and finding the next equipment.
  var minutes: Int { Int((seconds / 60).rounded()) }
  /// The same for what is left.
  var minutesLeft: Int {
    var left = self
    for index in left.entries.indices {
      let entry = entries[index]
      left.entries[index].sets = max(0, entry.sets - entry.working.count)
      left.entries[index].start.warmups =
        entry.working.isEmpty
        ? max(0, entry.start.warmups - entry.done.count) : 0
    }
    return left.minutes
  }
  var seconds: TimeInterval {
    entries.filter { $0.sets > 0 }.reduce(0) { sum, entry in
      sum + Double(entry.sets) * (entry.lift.work + rest(after: entry.lift))
        + Double(entry.start.warmups) * 85 + 60
    }
  }

  var hasSets: Bool { entries.contains { !$0.working.isEmpty } }
  var undone: [Done] { entries.flatMap { $0.removed ?? [] } }

  /// Stretches are not counted as sets.
  var sets: Int { entries.filter { $0.lift.way != .stretch }.reduce(0) { $0 + $1.working.count } }
  /// When it was over, if nobody ended it: twelve hours after something was last done in it.
  func forgotten(at now: Date) -> Date? {
    let last = entries.flatMap(\.done).map(\.at).max() ?? began
    return now.timeIntervalSince(max(last, changed)) >= 12 * 3600 ? last : nil
  }
  private var lastDone: Date { entries.flatMap(\.working).map(\.at).max() ?? began }
  /// Whether this is the one to go on with, of two that were started apart. It is the one with the
  /// most sets, unless nothing was done in it for three hours before the last in the other. The time
  /// is not read from the clock, so both devices choose the same.
  func isAhead(of other: Workout) -> Bool {
    let (mine, theirs) = (lastDone, other.lastDone)
    guard abs(mine.timeIntervalSince(theirs)) <= 3 * 3600 else { return mine > theirs }
    return (sets, mine, id.uuidString) > (other.sets, theirs, other.id.uuidString)
  }

  /// The order and the place in the session are from the one that was changed last. Every set from
  /// both is in it, once. The rest is the one after the newest set, as it was last changed: what
  /// ended a rest on a device that had not heard of that set was for an earlier one.
  mutating func merge(_ other: Workout) {
    precondition(id == other.id)
    func rank(_ workout: Workout) -> (Date, String, Int, Date) {
      (
        workout.changed, workout.entries.map(\.lift.id).joined(separator: " "), workout.at,
        workout.restUntil ?? .distantPast
      )
    }
    let (new, old) = rank(other) > rank(self) ? (other, self) : (self, other)
    let ends = [new.ended, old.ended].compactMap { $0 }
    func age(_ workout: Workout) -> (Date, Date, Date) {
      (
        workout.restFrom ?? .distantPast, workout.restChanged ?? .distantPast,
        workout.restUntil ?? .distantPast
      )
    }
    let rested = age(old) > age(new) ? old : new
    self = new
    // A changed machine and a limit from pain stand, also when the other device logged a set after
    // without knowing.
    var unaware: Set<Int> = [], limited: Set<Int> = []
    for index in entries.indices {
      let mine = entries[index]
      guard
        let other = old.entries.first(where: {
          $0.lift.id == mine.lift.id && $0.lift.way == mine.lift.way
            && $0.replaced == mine.replaced
        })
      else { continue }
      let isNewMachine =
        (other.machineChanged ?? .distantPast) > (mine.machineChanged ?? .distantPast)
      if isNewMachine {
        (entries[index].lift, entries[index].start) = (other.lift, other.start)
        entries[index].machineChanged = other.machineChanged
        entries[index].sets = min(mine.sets, other.sets)
        if !mine.working.isEmpty { unaware.insert(index) }
      }
      // The other device may not have heard that the pain was taken back.
      func tookBack(_ a: Entry, from b: Entry) -> Bool {
        a.start.most == nil && b.start.most != nil
          && (a.painChanged ?? .distantPast) > (b.painChanged ?? .distantPast)
      }
      if let taker = tookBack(mine, from: other) ? mine : tookBack(other, from: mine) ? other : nil {
        (entries[index].start.most, entries[index].painChanged) = (nil, taker.painChanged)
        if taker.lift == entries[index].lift {
          // Sets that were left out on the other device stay out, unless the pain took them.
          let stale = mine.start.most == nil ? other : mine
          // Pain takes one set from what cannot be lighter.
          let isByPain =
            isOverLimit(stale) || stale.cannotBeLighter && stale.sets >= taker.sets - 1
          entries[index].start = taker.start
          entries[index].sets = isByPain ? taker.sets : min(taker.sets, stale.sets)
        }
        continue
      }
      let (base, rest) = isNewMachine ? (other, mine) : (mine, other)
      if mine.start.most == nil, other.start.most == nil {
        entries[index].painChanged = [mine.painChanged, other.painChanged].compactMap { $0 }.max()
      }
      // Pain told without knowing of the machine is a limit there too, unless it was for another.
      guard base.start.most == nil || base.lift.machine?.id == rest.lift.machine?.id,
        let most = [mine.start.most, other.start.most].compactMap({ $0 }).min()
      else { continue }
      entries[index].start.most = most
      entries[index].painChanged = [mine.painChanged, other.painChanged].compactMap { $0 }.max()
      let isNews = mine.start.most != other.start.most
      // It hurts, so it is no more repetitions than either had, but not those of weights that were
      // set wrong before anybody knew of the pain.
      let isOld = mine.machineChanged != other.machineChanged && rest.start.most == nil
      if isNews {
        entries[index].start.reps =
          isOld ? base.start.reps : min(mine.start.reps, other.start.reps)
      }
      // Also when it is the lightest there is, so that there are not more repetitions with it.
      if base.start.kg > most + 0.000_001 {
        let light = min(base.start.kg, base.lift.lighter(most))
        (entries[index].start.kg, entries[index].start.gain) = (light, 0)
        entries[index].start.reps = min(entries[index].start.reps, base.lift.reps.lowerBound)
      }
      guard isNews else { continue }
      let (knew, not) =
        (mine.start.most ?? .infinity) < (other.start.most ?? .infinity)
        ? (mine, other) : (other, mine)
      // Only what pain took is gone, so sets that were brought back since stay.
      entries[index].sets = min(entries[index].sets, knew.sets)
      limited.insert(index)
      // Sets done without knowing of the pain.
      let known = Set(knew.working.map(\.key))
      if not.start.most == nil, not.working.contains(where: { !known.contains($0.key) }) {
        unaware.insert(index)
      }
    }
    // An older app leaves out the place.
    for index in entries.indices where entries[index].lift.place == nil {
      let entry = entries[index]
      entries[index].lift.place =
        old.entries.first {
          $0.lift.id == entry.lift.id && $0.lift.way == entry.lift.way
            && $0.replaced == entry.replaced
        }?.lift.place
    }
    var homes: [String: Int] = [:]
    for (index, entry) in entries.enumerated() {
      for set in entry.done { homes[set.key] = index }
    }
    for entry in old.entries {
      let more = entry.done.map(\.key).filter { homes[$0] == nil }
      if more.isEmpty { continue }
      let index = entries.firstIndex {
        $0.lift.id == entry.lift.id && $0.lift.way == entry.lift.way
          && $0.replaced == entry.replaced
      }
      if index == nil {
        // One with only a warm-up was left out or swapped, so it is kept with nothing left to do.
        var entry = entry
        if entry.working.isEmpty { entry.sets = 0 }
        entries.append(entry)
      }
      for key in more { homes[key] = index ?? entries.count - 1 }
    }
    // Pain can leave every exercise out. What was undone still needs one to be with, with nothing
    // left to do.
    if entries.isEmpty, var home = old.entries.first(where: { $0.removed != nil }) {
      home.sets = 0
      entries = [home]
    }
    var sets: [String: Done] = [:]
    for set in (new.entries + old.entries).flatMap({ $0.done + ($0.removed ?? []) }) {
      let body = entries[homes[set.key] ?? 0].lift.body
      sets[set.key] = sets[set.key]?.merged(with: set, body: body) ?? set
    }
    // What was undone has no place of its own, so it is with the first exercise.
    for index in entries.indices {
      let all = sets.values.filter { (homes[$0.key] ?? 0) == index }
      let isGone = { (set: Done) in set.isRemoved == true && set.alternatives == nil }
      let place = entries[index].lift.separatesMachines ? entries[index].lift.place : nil
      entries[index].done = all.filter { !isGone($0) }
        .sorted { ($0.at, $0.key) < ($1.at, $1.key) }
        .map {
          var set = $0
          set.place = set.place ?? place
          return set
        }
      let removed = all.filter(isGone).sorted { $0.key < $1.key }
      entries[index].removed = removed.isEmpty ? nil : removed
    }
    // A set is done and nothing is as light as the limit, so the rest is left out. A set over the
    // limit that was logged knowing of both the limit and the machine was the lightest there is, and
    // it goes on.
    for index in entries.indices
    where entries[index].machineChanged != nil || limited.contains(index) {
      let entry = entries[index]
      guard !entry.isDone, isOverLimit(entry), let most = entry.start.most,
        let last = entry.currentWorking.last,
        unaware.contains(index) || last.kg <= most + 0.000_001
          || last.machine?.weights != entry.lift.machine?.weights
      else { continue }
      entries[index].sets = entry.working.count
    }
    (restFrom, restUntil, restChanged) = (rested.restFrom, rested.restUntil, rested.restChanged)
    // The set was undone.
    if !entries.contains(where: { $0.done.contains { $0.at == restFrom } }) { restUntil = nil }
    if let end = ends.max() {
      ended = max(end, entries.flatMap(\.done).map(\.at).max() ?? end)
      tidy()
    } else if isOver {
      if restUntil != nil { (restUntil, restChanged) = (nil, changed) }
    } else if current.isDone {
      moveOn()
    }
  }
  /// Leaves out the exercises without a set. The sets that were undone are still known, so an older
  /// copy does not bring them back.
  mutating func tidy() {
    guard hasSets else { return }
    let removed = undone.sorted { $0.key < $1.key }
    entries.removeAll { $0.working.isEmpty }
    for index in entries.indices {
      (entries[index].removed, entries[index].start.most) = (nil, nil)
    }
    if !removed.isEmpty { entries[0].removed = removed }
    at = 0
    (restFrom, restUntil, restChanged) = (nil, nil, nil)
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
nonisolated extension Workout {
  /// What was done in it after a date, or nothing when it had been left by then.
  func after(_ date: Date) -> Workout? {
    if began > date { return self }
    guard changed > date, ended.map({ $0 > date }) ?? true else { return nil }
    var rest = self
    for index in rest.entries.indices {
      rest.entries[index].done.removeAll { $0.at <= date }
      rest.entries[index].removed?.removeAll { $0.at <= date }
    }
    return ended == nil || rest.hasSets ? rest : nil
  }
}
