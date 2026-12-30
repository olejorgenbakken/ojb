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
  /// What can stand in for one smaller exercise when something else comes first.
  var others: [Workout.Entry] = []
  /// Exercises that are asked for by name, which are neither cut nor exchanged.
  var kept: Set<String> = []
  /// Something was left out, so a muscle can have less than growth needs, or nothing.
  var isPicky = false

  static let usual = 60
  static let lengths = 30...90
  /// The most of one exercise in a session that sets are added to.
  static let sets = 5
  /// The most of a heavy one that takes over the sets of another.
  static let heavy = 4

  /// Under four sets a week, no growth can be counted on. Over eighteen, more gives little.
  static let least = 4.0
  private static let most = 18.0
  /// From thirty sets a week it takes over twelve more to see any difference.
  private static let full = 30.0
  /// What moves sets from one muscle to another leaves both here or above, where each set does most.
  private static let steady = 5.0
  /// The time there is, in seconds. Minutes are shown rounded, so what is shown as enough is enough.
  private var limit: Double { Double(minutes * 60) + 29 }
  private static let muscles = Area.allCases.map { (area: $0, group: Set([$0.rawValue])) }
  private func weight(_ area: Area) -> Double { areas.contains(area) ? 3 : 1 }

  /// The same without anything that comes first.
  private var plain: Self {
    var new = self
    (new.areas, new.others) = (Aim.usual, [])
    return new
  }
  /// The week that is best for the goal, how far it is over the time, and what it is worth.
  /// Nothing when a muscle would get too little, or what comes first less than in the usual week.
  func best(_ week: [Workout], usual: [Workout]?) -> (week: [Workout], over: Double, worth: Double)?
  {
    guard isPicky || volumes(week).allSatisfy({ $0 >= Self.least }) else { return nil }
    // The usual week as it would be cut or filled without anything else coming first.
    let known = plain.closest(usual ?? week)
    let floor = firsts(volumes(known))
    let isEnough = { (week: [Workout]) in zip(floor, firsts(volumes(week))).allSatisfy(<=) }
    var cut = closest(week)
    if longest(cut) > limit {
      // What comes first is kept back when cutting, and must not make the sessions longer.
      let other = plain.closest(week)
      if longest(other) < longest(cut) { cut = other }
    }
    var week = traded(cut, floor: floor)
    if usual == nil, !isEnough(week) { week = traded(known, floor: floor) }
    guard isEnough(week) else { return nil }
    let over = week.reduce(0) { max($0, $1.seconds - limit) }
    let now = volumes(week)
    // Taking from what was not asked about has a price, so no more is changed than it takes.
    let lost = zip(Self.muscles, zip(volumes(usual ?? week), now)).reduce(0) {
      $0 + (areas.contains($1.0.area) ? 0 : max(0, $1.1.0 - $1.1.1))
    }
    return (week, over, worth(now) + held(week) - lost / 10)
  }

  /// One session in less time, for today only. What is stretched goes first, and what is worth least
  /// for each minute after that. `wasOut` is what was left out the last time, so it is only left out
  /// whole again when nothing else can go.
  func shortened(_ whole: Workout, wasOut: (Workout.Entry) -> Bool) -> Workout {
    let limit = Double(minutes * 60)
    func choices(_ workout: Workout) -> [Workout] {
      let open = workout.entries.indices.filter {
        workout.entries[$0].sets > 0 && workout.entries[$0].lift.id != Program.balance
      }
      func without(_ all: [Int]) -> [Workout] {
        all.map {
          var new = workout
          new.entries[$0].sets = 0
          return new
        }
      }
      let stretches = open.filter { workout.entries[$0].lift.way == .stretch }
      if !stretches.isEmpty {
        let long = stretches.filter { workout.entries[$0].sets > 2 }
        guard long.isEmpty else {
          return long.map {
            var new = workout
            new.entries[$0].sets = max(2, new.entries[$0].sets - 2)
            return new
          }
        }
        let others = stretches.filter { !wasOut(workout.entries[$0]) }
        return without(others.isEmpty ? stretches : others)
      }
      let loose = open.filter { $0 > 0 && workout.entries[$0].lift.way == nil }
      let less =
        rounds(workout, keeps: Program.balance)
        + without(loose.filter { !wasOut(workout.entries[$0]) })
      return less.isEmpty ? without(loose) : less
    }
    var now = whole
    while let best = best(
      of: [now], where: { $0.seconds > limit }, choices, isAllowed: { _, _ in true },
      by: { $0.worth / $0.time < $1.worth / $1.time }, over: limit)
    {
      now = best.workout.rewarmed
    }
    // A whole exercise may have saved more than was needed, and then some of it comes back.
    let isCut = now != whole
    while let best = best(
      of: [now], where: { _ in isCut },
      { workout in
        additions(workout).filter { new in
          zip(new.entries, whole.entries).allSatisfy { $0.sets <= $1.sets }
        }
      }, isAllowed: { _, _ in true }, by: { $0.worth / $0.time > $1.worth / $1.time }, limit: limit)
    {
      now = best.workout
    }
    now.entries.removeAll { $0.sets == 0 }
    return now
  }
  /// Whether a week with another exercise in it is as good: no muscle falls under what growth needs,
  /// and what comes first gets no less.
  func isFine(_ new: [Workout], after old: [Workout]) -> Bool {
    zip(Self.muscles, zip(volumes(old), volumes(new))).allSatisfy { muscle, sets in
      sets.1 >= min(Self.least, sets.0)
        && (sets.1 >= sets.0 || !areas.contains(muscle.area))
    }
  }

  /// The shortest there is when nothing fits. Cutting for less time can leave out so much of one
  /// session that another has no room to be cut, and is then longer than when more time was asked for.
  private func closest(_ week: [Workout]) -> [Workout] {
    var best = sized(week)
    for more in stride(from: minutes + 5, through: Self.usual, by: 5)
    where longest(best) > limit && longest(best) > Double(more * 60) {
      var longer = self
      longer.minutes = more
      let other = longer.sized(week)
      if longest(other) < longest(best) { best = other }
    }
    return best
  }
  private func longest(_ week: [Workout]) -> Double { week.map(\.seconds).max() ?? 0 }
  /// The sessions with sets taken away or added, where none means that an exercise is left out.
  private func sized(_ week: [Workout]) -> [Workout] {
    var week = week
    let isOver = week.map { $0.seconds > limit }
    let whole = week.map { $0.entries.map(\.sets) }
    func cut(_ choices: (Workout) -> [Workout]) -> Choice? {
      best(
        of: week, where: { $0.seconds > limit }, choices,
        isAllowed: { old, new in
          zip(old, new).allSatisfy { $1 >= min(Self.least, $0) }
        }, by: { $0.worth / $0.time < $1.worth / $1.time }, over: limit)
    }
    // When a muscle would get too little, one exercise can go for a round more of another.
    let exchanged = { (workout: Workout) in
      cuts(workout).flatMap(additions).filter { $0.seconds < workout.seconds }
    }
    while let best = cut(cuts) ?? cut(exchanged) { week[best.session] = best.workout }
    // One fast set goes when nothing else can.
    for index in week.indices where week[index].seconds > limit {
      for at in week[index].entries.indices where week[index].entries[at].lift.way == .fast {
        week[index].entries[at].sets = min(week[index].entries[at].sets, 4)
      }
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
  /// Moves sets within each session to what comes first. One round pays for one, or two short ones
  /// for a long one, and one smaller exercise in the week can be exchanged.
  private func traded(_ week: [Workout], floor: [Double]) -> [Workout] {
    guard areas != Aim.usual else { return week }
    var week = week
    let ids = week.map { $0.entries.map(\.lift.id) }
    while true {
      let old = volumes(week)
      let now = worth(old)
      var best: (session: Int, workout: Workout, gain: Double)?
      for (index, workout) in week.enumerated() {
        let (before, direct) = (volumes([workout]), mains(workout))
        let limit = max(workout.seconds, limit)
        let one = rounds(workout, isTrade: true)
        let less = one + one.flatMap { rounds($0, isTrade: true) }
        let isSame = zip(week, ids).allSatisfy { $0.entries.map(\.lift.id) == $1 }
        for choices in less.map(additions) + (isSame ? [exchanges(workout)] : []) {
          for choice in choices where choice.seconds <= limit {
            let after = volumes([choice])
            let new = old.indices.map { old[$0] - before[$0] + after[$0] }
            let isFine =
              zip(old, new).allSatisfy { $1 >= min(Self.steady, $0) }
              // What does not come first gets above the most only by helping.
              && zip(zip(old, new), zip(direct, mains(choice))).allSatisfy {
                $0.1 <= max(Self.most, $0.0) || $1.1 <= $1.0
              }
              && zip(firsts(old), firsts(new)).allSatisfy { $1 <= max(Self.most, $0) }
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
  /// The sets for each muscle, and last what the shoulders get by themselves. Two of those are as
  /// little as four of the others, since every press counts as half for them, and more are not asked
  /// for (10.2478/hukin-2020-0033).
  private func volumes(_ week: [Workout]) -> [Double] {
    let entries = week.flatMap(\.entries)
    let direct = entries.reduce(0) { $0 + ($1.lift.main.contains("deltoids") ? $1.sets : 0) }
    return Self.muscles.map { muscle in
      entries.reduce(0) { $0 + Double($1.sets) * $1.lift.share(of: muscle.group) }
    } + [min(Self.least, Double(direct) * 2)]
  }
  /// The sets for each muscle that do not only help it.
  private func mains(_ workout: Workout) -> [Double] {
    Self.muscles.map { muscle in
      workout.entries.reduce(0) {
        $1.lift.share(of: muscle.group) == 1 ? $0 + Double($1.sets) : $0
      }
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
  /// is never left out, even if warming up makes it slow. What the goal is about stays: the fast
  /// sets, and three heavy ones (the ACSM position stand of 2026 says two or three).
  private func cuts(_ workout: Workout) -> [Workout] {
    let without = workout.entries.indices.compactMap { index -> Workout? in
      let entry = workout.entries[index]
      guard index > 0, entry.lift.way == nil, entry.sets > 0, !kept.contains(entry.lift.id)
      else { return nil }
      var new = workout
      new.entries[index].sets = 0
      return new.grown
    }
    return rounds(workout) + without
  }
  /// What is trained heavy, fast or held is never given away for something else.
  private func rounds(_ workout: Workout, isTrade: Bool = false, keeps id: String? = nil)
    -> [Workout]
  {
    units(workout).compactMap { unit in
      if unit.contains(where: { workout.entries[$0].lift.id == id }) { return nil }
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
      guard
        unit.allSatisfy({
          workout.entries[$0].lift.way == nil && workout.entries[$0].sets < Self.sets
        })
      else { return nil }
      var new = workout
      for index in unit { new.entries[index].sets += 1 }
      return new
    }
  }
  /// One smaller exercise for one that trains what comes first. What is done in turn stays small, so
  /// nobody has to hold two big stations.
  private func exchanges(_ workout: Workout) -> [Workout] {
    let ids = Set(workout.entries.filter { $0.sets > 0 }.map(\.lift.id))
    return workout.entries.indices.flatMap { index -> [Workout] in
      let old = workout.entries[index]
      guard index > 0, old.sets > 0, old.lift.way == nil, !old.lift.isCompound,
        !kept.contains(old.lift.id)
      else { return [] }
      return others.compactMap { other in
        guard !ids.contains(other.lift.id), old.together == nil || !other.lift.isCompound else {
          return nil
        }
        var new = workout
        (new.entries[index].lift, new.entries[index].start) = (other.lift, other.start)
        return new.grown
      }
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

nonisolated extension Workout {
  /// Warmed up as it has to be when something before it was left out.
  var rewarmed: Self { warmed { Coach.warmup($0.lift, to: $0.start.kg).count } }
  /// Warmed up as it will be when the weights have grown, so the session still fits then.
  var grown: Self {
    warmed { entry in
      max(entry.start.warmups, Coach.warmup(entry.lift, to: min(100, entry.lift.heaviest)).count)
    }
  }
  private func warmed(_ count: (Entry) -> Int) -> Self {
    var new = self
    var warm: Set<String> = []
    for index in new.entries.indices where new.entries[index].sets > 0 {
      let entry = new.entries[index]
      let warmups = options?.warmsUp == false ? 0 : count(entry)
      new.entries[index].start.warmups =
        warm.isDisjoint(with: entry.lift.main) ? warmups : min(1, warmups)
      if entry.lift.way != .fast { warm.formUnion(entry.lift.main) }
    }
    return new
  }
}

nonisolated extension Log {
  /// A session in less time, for this time only. The plan stays as it is, and so do the weights.
  func shortened(_ workout: Workout, to minutes: Int) -> Workout {
    let last = workouts.last { $0.plan == workout.plan && $0.began >= aim.since }
    return Fit(minutes: minutes, areas: aim.areas).shortened(workout) { entry in
      guard let last else { return false }
      return !last.entries.contains {
        !$0.working.isEmpty && ($0.lift.id == entry.lift.id || $0.replaced == entry.lift.id)
      }
    }
  }
  /// The shorter times a session can be done in without losing what it is built around.
  func times(for workout: Workout) -> [Int] {
    stride(from: 20, to: workout.minutes, by: 10).filter {
      shortened(workout, to: $0).seconds <= Double($0 * 60)
    }
  }
  /// The goal with the week that does the most for it in the time there is. Nothing is changed
  /// before it is chosen.
  func fitted(_ aim: Aim, in library: [String: Exercise], now: Date) -> Aim {
    both(aim, in: library, now: now).aim
  }
  /// The goal with its week, and the same goal when nothing comes first.
  private func both(_ aim: Aim, in library: [String: Exercise], now: Date) -> (aim: Aim, plain: Aim)
  {
    let fit = Fit(
      minutes: aim.minutes ?? Fit.usual, areas: aim.areas,
      others: aim.areas == Aim.usual ? [] : others(for: aim, in: library, now: now),
      kept: aim.always ?? [], isPicky: aim.isPicky)
    let weeks = aim.isPicky ? picked(aim, in: library) : Program.weeks(for: aim)
    var made: [Int: [Plan: Workout]] = [:]
    var usual: [Workout]?
    var best: (plans: [Plan], over: Double, worth: Double)?
    for week in weeks {
      var new = aim
      new.fitted = week
      let whole = settled(new)
      let sessions = week.indices.map { at in
        if let session = made[at]?[week[at]] { return session }
        let session = whole.whole(at, in: library, now: now).grown
        made[at, default: [:]][week[at]] = session
        return session
      }
      guard let done = fit.best(sessions, usual: usual) else { continue }
      usual = usual ?? sessions
      // Another week has to be clearly better, or what is known stays.
      if let best, (done.over, -done.worth * 0.995) >= (best.over, -best.worth) { continue }
      best = (whole.plans(with: done.week, in: library), done.over, done.worth)
    }
    var new = aim
    new.fitted = best?.plans ?? weeks[0]
    guard aim.areas != Aim.usual else { return (new, new) }
    // What comes first never gets less for it, and nothing changes when it gets no more.
    var plain = aim
    plain.focus = nil
    plain = fitted(plain, in: library, now: now)
    let (more, known) = (settled(new), settled(plain))
    let gains = aim.areas.map {
      more.planned([$0.rawValue], in: library) - known.planned([$0.rawValue], in: library)
    }
    if (gains.min() ?? 0) < 0 || (gains.max() ?? 1) <= 0 { new.fitted = plain.fitted }
    return (new, plain)
  }
  /// What the plans use for some muscles, that can be done where they are.
  private func others(for aim: Aim, in library: [String: Exercise], now: Date)
    -> [Workout.Entry]
  {
    Program.known.compactMap { library[$0] }.filter { exercise in
      spot.offers(exercise) && aim.allows(exercise)
        && aim.areas.contains { exercise.main.contains($0.rawValue) }
    }.map {
      let lift = spot.lift($0)
      return Workout.Entry(lift: lift, sets: 0, together: nil, start: start(lift, now: now))
    }
  }
  /// The weeks with what is left out exchanged for what trains the same muscles, and with what is
  /// asked for by name. When nothing else trains a muscle, its exercise is only left out.
  private func picked(_ aim: Aim, in library: [String: Exercise]) -> [[Plan]] {
    let all = library.values.filter { aim.allows($0) }
    // The plan is made for where there is most to train with, as when it is changed later.
    let place = biggest
    return Program.weeks(for: aim).map { week in
      var week = week
      for at in week.indices {
        var used = Set(week[at].parts.map(\.id))
        week[at].parts = week[at].parts.compactMap { part in
          guard part.way != .stretch, let old = library[part.id], !aim.allows(old) else {
            return part
          }
          let found = Swap.others(
            for: old, part.way, in: Array(all), without: used, onlyOtherEquipment: false, at: place)
          // Something heavy or fast has to be the same movement. Otherwise the muscle is trained
          // alone, for size.
          var part = part
          let same = found.first {
            part.way == nil || $0.score >= Swap.poor && $0.exercise.movement == old.movement
          }
          if same == nil { part.way = nil }
          guard let new = (same ?? found.first { $0.exercise.joints == "isolation" })?.exercise
          else { return nil }
          used.insert(new.id)
          part.id = new.id
          return part
        }
        for letter in Set(week[at].parts.compactMap(\.together))
        where week[at].parts.count(where: { $0.together == letter }) == 1 {
          let index = week[at].parts.firstIndex { $0.together == letter }!
          week[at].parts[index].together = nil
        }
      }
      week.removeAll { $0.parts.allSatisfy { $0.way == .stretch } }
      for id in (aim.always ?? []).sorted() {
        guard let new = library[id], new.kind == .strength,
          !week.contains(where: { $0.parts.contains { $0.id == id } })
        else { continue }
        // It takes the place of what is most like it, and never of the first in a session.
        var best: (plan: Int, part: Int, score: Double)?
        for (plan, session) in week.enumerated() {
          for (index, part) in session.parts.enumerated() where index > 0 && part.way == nil {
            guard aim.always?.contains(part.id) != true, let old = library[part.id],
              !Set(old.main).isDisjoint(with: new.main.prefix(1))
            else { continue }
            let score = Swap.score(new, for: old)
            if score > best?.score ?? 0 { best = (plan, index, score) }
          }
        }
        if let best {
          week[best.plan].parts[best.part].id = id
        } else if let short = week.indices.min(by: { week[$0].parts.count < week[$1].parts.count })
        {
          // Nothing trains that muscle, so it is added before the stretches.
          let end = week[short].parts.firstIndex { $0.way == .stretch } ?? week[short].parts.count
          week[short].parts.insert(.init(id: id, sets: 3), at: end)
        }
      }
      return week
    }
  }
  /// The muscles that were chosen and get no more for it, since there is nothing to change.
  private func unmoved(_ aim: Aim, _ week: Outlook, _ usual: Outlook) -> [Area] {
    guard aim.areas != Aim.usual, aim.areas.count < Area.allCases.count else { return [] }
    return Area.allCases.filter {
      aim.areas.contains($0) && week.sets(of: [$0.rawValue]) <= usual.sets(of: [$0.rawValue])
    }
  }
  /// Everything there is to say of a goal before it is followed. It can take a second, so it is
  /// worked out once for each choice, and not where the page is drawn.
  func proposal(for choice: Aim, in library: [String: Exercise], now: Date) -> Proposal {
    let current = outlook(aim, in: library, now: now)
    let isSame = aim.asks(choice) && pending.isEmpty
    let isEven = choice.areas == Aim.usual || choice.areas.count == Area.allCases.count
    if isSame, isEven, current.minutes <= choice.minutes ?? Fit.usual {
      return Proposal(
        choice: choice, aim: aim, isFitted: true, new: current, now: current, changes: [],
        unmoved: [],
        untrained: Area.allCases.filter { current.sets(of: [$0.rawValue]) == 0 })
    }
    // What was left out at a place is asked about again with a new week, so it counts here.
    var asked = self
    asked.askAgain(at: now)
    let (made, plain) = asked.both(choice, in: library, now: now)
    let isFitted =
      isSame && (current.minutes <= choice.minutes ?? Fit.usual || made.plans == aim.plans)
    let next = isFitted ? aim : made
    let new = isFitted ? current : asked.outlook(next, in: library, now: now)
    return Proposal(
      choice: choice, aim: next, isFitted: isFitted, new: new, now: current,
      changes: isFitted ? [] : fittings(next, in: library, now: now),
      unmoved: isEven ? [] : unmoved(next, new, asked.outlook(plain, in: library, now: now)),
      untrained: Area.allCases.filter { new.sets(of: [$0.rawValue]) == 0 })
  }
  private func plans(with week: [Workout], in library: [String: Exercise]) -> [Plan] {
    zip(plans, week).map { plan, workout in
      var plan = plan
      // An exercise the library does not have is in no session.
      let ids = parts(of: workout.plan).map(\.id)
      let known = plan.parts.indices.filter {
        fitted(ids[$0], in: workout.plan, library).map { library[$0] != nil } == true
      }
      for (at, entry) in zip(known, workout.entries) {
        plan.parts[at].sets = entry.sets
        // It was exchanged for one that trains what comes first.
        if entry.lift.id != fitted(ids[at], in: workout.plan, library) {
          plan.parts[at].id = entry.lift.id
        }
      }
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
      || fitted(aim, in: library, now: now).plans == self.aim.plans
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
    let old = self.aim
    // What is followed is kept as it is, also when the usual plans change.
    new.fitted = aim.fitted ?? Program.plans(for: aim)
    let waiting = pending.map(\.id)
    chosen = new
    askAgain(at: now)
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
    askAgain(at: now)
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
