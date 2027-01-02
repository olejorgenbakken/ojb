#if OWN
  import Foundation

  /// What is answered about a pain after it is told, only in builds for the owner. It stays in the file
  /// with the pain. Each answer has its time, so that two devices that have not met lose none of them.
  nonisolated struct PainAnswers: Codable, Hashable, Sendable {
    /// What has been said of an exercise. Nothing is said of one that is not here.
    struct Said: Codable, Hashable, Sendable {
      enum How: String, Codable, Sendable {
        /// Undone, so nothing is said of it.
        case nothing
        case hurts, kept
        /// It hurt in one set, and is lighter.
        case once
        /// A whole session of it did not hurt.
        case fine
      }
      var how: How, at: Date
      /// When it was first said, when Undo has said it again.
      var from: Date?
      /// What was said before an answer after a set, for Undo of it.
      var was: How?, wasFirst: Date?
      var first: Date { from ?? at }
    }
    /// How it is since last time.
    struct Since: Codable, Hashable, Sendable {
      enum How: String, Codable, CaseIterable, Sendable { case better, same, worse }
      var how: How, at: Date
      var isUndone: Bool?
    }
    /// If one of the warning signs is true, never which.
    struct Warning: Codable, Hashable, Sendable {
      var isTrue: Bool?
      /// It is to be asked once more, since the pain got worse.
      var isAgain: Bool?
      /// Undo of something else than a yes, which takes back none from the other device.
      var keepsYes: Bool?
      var at: Date
    }

    var lifts: [String: Said] = [:]
    var all: [Since] = []
    var warning: Warning?

    var since: [Since] { all.filter { $0.isUndone != true } }
    var isWarned: Bool { warning?.isTrue == true }
    /// After Worse everything is out, until it is said again what hurts.
    var isWorse: Bool {
      guard let last = since.last(where: { $0.how == .worse }) else { return false }
      return !lifts.values.contains { [.hurts, .kept].contains($0.how) && $0.first > last.at }
    }

    func merged(with other: Self) -> Self {
      var new = self
      new.lifts.merge(other.lifts) { $1.at > $0.at ? $1 : $0 }
      for one in other.all {
        if let index = new.all.firstIndex(where: { $0.at == one.at }) {
          if one.isUndone == true { new.all[index].isUndone = true }
        } else {
          new.all.append(one)
        }
      }
      new.all.sort { $0.at < $1.at }
      if let theirs = other.warning {
        if let mine = warning {
          let (old, late) = theirs.at > mine.at ? (mine, theirs) : (theirs, mine)
          // That it is to be asked again takes back no yes.
          new.warning =
            (late.isAgain == true || late.keepsYes == true) && old.isTrue == true ? old : late
        } else {
          new.warning = theirs
        }
      }
      return new
    }
    /// The signs are asked again, unless one is true.
    mutating func warnAgain(at now: Date) {
      if !isWarned { warning = Warning(isAgain: true, at: now) }
    }
    /// As it was in `old`, said now, so that the other device takes it over too. Only what was changed
    /// from there to `after` goes back, and not what came from the other device since.
    func undone(to old: Self, after: Self, at now: Date) -> Self {
      var new = self
      for (id, said) in after.lifts where old.lifts[id] != said && lifts[id] == said {
        let before = old.lifts[id]
        new.lifts[id] = Said(how: before?.how ?? .nothing, at: now, from: before?.first)
      }
      for index in new.all.indices
      where !old.all.contains(where: { $0.at == new.all[index].at })
        && after.all.contains(where: { $0.at == new.all[index].at })
      {
        new.all[index].isUndone = true
      }
      if after.warning != old.warning, warning == after.warning {
        new.warning = Warning(
          isTrue: old.warning?.isTrue, isAgain: old.warning?.isAgain,
          keepsYes: after.warning?.isTrue == true ? nil : true, at: now)
      }
      return new
    }
  }

  nonisolated extension Pain {
    /// What the answers make of what the pain does to an exercise.
    func answered(_ effect: Effect, on lift: Lift) -> Effect {
      guard let answers, effect != .none else { return effect }
      if answers.isWarned || answers.isWorse || level == .strong { return .out }
      return switch answers.lifts[lift.id]?.how {
      case .hurts: .out
      case .kept, .once: .lighter
      // It is told anew after that.
      case .fine where answers.lifts[lift.id]!.first < lastTold: effect
      case .fine: .none
      case .nothing, nil: effect
      }
    }
    /// A session of it did not hurt, and nothing worse was told since.
    func isFine(_ lift: Lift) -> Bool {
      guard let answers, let said = answers.lifts[lift.id], uses(lift) else { return false }
      return said.how == .fine && said.first > lastTold && !answers.isWarned && !answers.isWorse
    }
    /// It was left out at the end, and not done after that was decided.
    func wasLeftOut(_ lift: Lift, after last: Date?) -> Bool {
      guard let answers, effect(on: lift) == .out else { return false }
      let decided = [
        lastTold, answers.lifts[lift.id]?.first, answers.since.last?.at, answers.warning?.at,
      ].compactMap(\.self).max()!
      return last.map { $0 < decided } ?? true
    }
    /// Same or Worse two weeks after it began or was better, or Worse two times since then.
    func advice(at now: Date) -> Advice? {
      guard counts(at: now), let answers else { return nil }
      let better = answers.since.last { $0.how == .better }?.at ?? began
      if answers.since.count(where: { $0.how == .worse && $0.at > better }) > 1 { return .worse }
      let isNoBetter = answers.since.last.map { $0.how != .better } ?? false
      return isNoBetter && now.timeIntervalSince(better) >= 14 * 86_400 ? .long : nil
    }
    enum Advice { case long, worse }
  }

  nonisolated extension Log {
    /// The share of the weight from before the pain, for each time an exercise that was left out is
    /// back. One that was only lighter begins at the second. The numbers are a judgement, and no study was found behind them.
    static let steps = [0.8, 0.9, 1]

    /// The pain to ask about: the day after a session that used the place, and after a week.
    func painToAsk(at now: Date, _ calendar: Calendar = .current) -> Pain? {
      pains.first { pain in
        guard pain.counts(at: now), let answers = pain.answers, answers.warning?.isTrue != true
        else { return false }
        let last = max(pain.lastTold, answers.since.last?.at ?? .distantPast)
        if now.timeIntervalSince(last) >= Pain.lasts { return true }
        return workouts.contains { workout in
          workout.entries.contains { entry in
            pain.uses(entry.lift)
              && entry.working.contains {
                $0.at > last && !calendar.isDate($0.at, inSameDayAs: now) && $0.at < now
              }
          }
        }
      }
    }
    /// What uses the place in the session that is on and in the plans, each once.
    func lifts(using pain: Pain, in library: [String: Exercise]) -> [Lift] {
      var seen: Set<String> = []
      let planned = plans.indices.flatMap { plan in
        parts(of: plan).compactMap { part in
          fitted(part.id, in: plan, library).flatMap { library[$0] }.map { spot.lift($0, part.way) }
        }
      }
      return ((active?.entries.map(\.lift) ?? []) + planned).filter {
        pain.uses($0) && seen.insert($0.id).inserted
      }
    }
    /// The exercise that was just done, when it is lighter for a pain and nothing is said of it today:
    /// after the first set, and after the next one when that hurt.
    var liftToAsk: Lift? {
      guard let active, !active.isOver,
        let entry = active.entries.max(by: {
          $0.done.last?.at ?? .distantPast < $1.done.last?.at ?? .distantPast
        }),
        let last = entry.done.last, !last.isWarmup, let first = entry.working.first,
        entry.lift.way != .stretch,
        let pain = pains(lightening: entry.lift, at: last.at).first
      else { return nil }
      guard let said = pain.answers?.lifts[entry.lift.id], said.how != .nothing,
        said.first >= first.at
      else {
        return entry.working.count == 1 ? entry.lift : nil
      }
      return said.how == .once && entry.working.count(where: { $0.at > said.at }) == 1
        ? entry.lift : nil
    }
    private func pains(lightening lift: Lift, at now: Date) -> [Pain] {
      pains.filter { $0.answers != nil && $0.counts(at: now) && $0.effect(on: lift) == .lighter }
    }
    /// An answer to `liftToAsk`.
    mutating func answer(_ lift: Lift, didHurt: Bool, at now: Date) {
      let asked = pains(lightening: lift, at: now)
      let start = active?.entries.first { $0.lift == lift && !$0.working.isEmpty }?.working.first?
        .at
      let isAgain = asked.contains {
        guard let said = $0.answers?.lifts[lift.id], let start else { return false }
        return said.how == .once && said.first >= start
      }
      for pain in asked {
        guard let at = pains.firstIndex(of: pain) else { continue }
        // One that hurt in a set today is not yet fine.
        let was = pains[at].answers?.lifts[lift.id]
        pains[at].answers?.lifts[lift.id] = .init(
          how: didHurt ? isAgain ? .hurts : .once : isAgain ? .kept : .fine, at: now,
          was: was?.how, wasFirst: was?.first)
        pains[at].at = now
      }
      guard didHurt else { return }
      if isAgain {
        carry { $0.leaveOut(at: now) { $0.id == lift.id } }
      } else {
        active?.lightenMore(lift, at: now)
      }
    }
    /// What hurts and what does not, told of the exercises that use the place.
    mutating func answer(_ pain: Pain, _ told: [String: PainAnswers.Said.How], at now: Date) {
      change(pain, at: now) { answers in
        for (id, how) in told { answers.lifts[id] = .init(how: how, at: now) }
      }
    }
    mutating func answer(_ pain: Pain, isWarned: Bool, at now: Date) {
      change(pain, at: now) { $0.warning = .init(isTrue: isWarned, at: now) }
    }
    mutating func answer(_ pain: Pain, _ since: PainAnswers.Since.How, at now: Date) {
      change(pain, at: now) {
        $0.all.append(.init(how: since, at: now))
        if since == .worse { $0.warnAgain(at: now) }
      }
    }
    private mutating func change(
      _ pain: Pain, at now: Date, _ change: (inout PainAnswers) -> Void
    ) {
      guard let at = pains.firstIndex(where: { $0.part == pain.part && $0.isLeft == pain.isLeft }),
        var answers = pains[at].answers
      else { return }
      change(&answers)
      (pains[at].answers, pains[at].at, pains[at].until) = (answers, now, nil)
      apply(pains[at], at: now)
    }
  }

  nonisolated extension Workout {
    /// What is left of it goes down from the last set, also when it is lighter from before.
    mutating func lightenMore(_ lift: Lift, at now: Date) {
      for index in entries.indices where entries[index].lift == lift && !entries[index].isDone {
        guard let last = entries[index].currentWorking.last else { continue }
        let isLightest = last.kg <= lift.lightest
        entries[index].start.most = min(last.kg, lift.lighter(last.kg * 0.9))
        entries[index].painChanged = now
        if isLightest {
          entries[index].sets = max(entries[index].working.count, 1, entries[index].sets - 1)
        }
      }
      if current.isDone { at = entries.firstIndex { !$0.isDone } ?? at }
      changed = now
      if isOver { skipRest(at: now) }
    }
  }
#endif
