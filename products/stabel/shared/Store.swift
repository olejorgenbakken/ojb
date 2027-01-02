import SwiftUI
import UserNotifications

#if os(watchOS)
  import WatchKit
  import WidgetKit
  import os
#endif

/// What has been trained, kept in a file on the device. Everything the pages show comes from here.
@Observable final class Store {
  static let shared = Store()
  private(set) var log = Log()
  /// Why something was not read or saved, for the page to say.
  var problem: String?
  private(set) var storageProblem: String?
  private(set) var lastSaveSucceeded = false
  /// The next set, as it is until something else is chosen.
  var kg = 0.0
  var reps = 0
  var left: Int?
  private var lastStep: ContinuousClock.Instant?
  /// When the main button last changed between Start, Done and Skip, also because of the other
  /// device. A tap within a second of it was for the one that was there before. A press outside the
  /// app meets the other device first, so only what was done here stops it, by `lastStep`.
  private var traded: ContinuousClock.Instant?
  var isJustTraded: Bool { traded.map { $0.duration(to: .now) < .seconds(1) } ?? false }
  /// What the watch has felt of the set that is being done.
  var felt: Felt?
  /// A stretch that is being held. It is not kept, since it is over in a minute.
  private(set) var hold: (from: Date, until: Date)?
  /// What the watch last told about a set.
  private var told: NextSet?
  /// The session that kept the watch awake when it last told.
  private var onWatch: UUID?
  private let files = LogFiles.own
  /// The log is there but cannot be opened now, such as before the device is unlocked the first time
  /// after a restart. Nothing is saved, sent or merged until it is read, and no session is taken as
  /// over.
  private(set) var isUnread = false
  private var reading: Task<Void, Never>?
  /// What was last said about training that has not reached the other device.
  private var unsynced: String?
  private var isUnsaved = false

  init() {
    defer {
      Pair.shared.onTrainingError = { [weak self] error in
        guard let self else { return }
        if error != nil || problem == unsynced { problem = error }
        unsynced = error
      }
      Pair.shared.hearTraining { [weak self] in self?.read() }
      Pair.shared.answer("latest") { [weak self] (log: Log) -> Bool? in
        self?.receive(log)
        return true
      }
      #if os(iOS)
        Pair.shared.hear("set") { [weak self] in self?.hear($0) }
        Pair.shared.hear("workout") { [weak self] (watch: OnWatch) in self?.onWatch = watch.session
        }
      #endif
      #if os(iOS)
        #if DEBUG
          if !isPretending, !isUnread { Pair.shared.sendTraining(log) }
        #else
          if !isUnread { Pair.shared.sendTraining(log) }
        #endif
      #endif
    }
    #if DEBUG
      guard !isPretending else { return }
    #endif
    isUnread = true
    load()
    guard isUnread else {
      mergeReceived()
      return
    }
    reading = Task { [weak self] in
      while self?.isUnread == true {
        try? await Task.sleep(for: .seconds(1))
        self?.read()
      }
    }
  }
  private func load() {
    do {
      let read = try files.read(at: .now)
      (log, isUnread) = (read.log, false)
      if problem == storageProblem { problem = nil }
      storageProblem = nil
      #if os(iOS)
        Journal.shared.note(log)
      #endif
      if let error = read.problem {
        problem =
          "Some training data could not be read and was deleted. \(error.localizedDescription)"
        storageProblem = problem
      }
      prepare()
    } catch {
      problem =
        "Training could not be read. Retrying. \(error.localizedDescription)"
      storageProblem = problem
    }
  }
  /// Tries again to read what could not be opened, and takes in what has come from the other device.
  func read() {
    #if DEBUG
      guard !isPretending else { return }
    #endif
    let wasUnread = isUnread
    if wasUnread { load() }
    guard !isUnread else { return }
    let hasMore = mergeReceived()
    let hasEnded = endForgotten()
    guard wasUnread || hasMore || hasEnded else { return }
    if wasUnread {
      Bell.set(for: log.active?.restUntil)
      Pair.shared.sendTraining(log)
    }
    #if os(iOS)
      Surfaces.shared.update(.forLog(log))
    #elseif os(watchOS)
      publishRecovery()
      publishTraining()
    #endif
  }
  /// What comes from the other device is merged first, since it may have gone on there.
  private func endForgotten() -> Bool {
    // Without the library it cannot be seen whether an exercise should be swapped.
    let library = Library.shared.all
    guard !library.isEmpty, log.endForgotten(at: .now, in: library) else { return false }
    hold = nil
    save()
    Bell.clear()
    Bell.set(for: nil)
    return true
  }
  /// Tries again to save what could not be saved, or to read what could not be read.
  func retry() {
    if isUnread { read() } else { save() }
  }
  func whenRead() async {
    if isUnread { await reading?.value }
  }
  private func save(sync: Bool = true) {
    lastSaveSucceeded = false
    #if DEBUG
      if isPretending { return }
    #endif
    guard !isUnread else {
      // What was changed is not on top of what is in the file.
      log = Log()
      problem = storageProblem
      return
    }
    do {
      try files.write(log)
      lastSaveSucceeded = true
      // That the file could not be read whole is not solved by saving, so it is still told.
      if isUnsaved, problem == storageProblem { problem = nil }
      (isUnsaved, storageProblem) = (false, nil)
      #if os(watchOS)
        publishRecovery()
        publishTraining()
      #endif
      if sync { Pair.shared.sendTraining(log) }
      #if os(iOS)
        Journal.shared.note(log)
      #endif
    } catch {
      problem = "The last change was not saved. \(error.localizedDescription)"
      (isUnsaved, storageProblem) = (true, problem)
      #if os(watchOS)
        publishRecovery()
        publishTraining()
      #endif
    }
  }
  #if os(watchOS)
    func publishTraining() {
      #if DEBUG
        guard !isPretending else { return }
      #endif
      guard !isUnread else { return }
      if storageProblem != nil {
        do {
          try WidgetData.remove()
        } catch {
          problem =
            "Training could not be removed from the watch face. \(error.localizedDescription)"
        }
        WidgetCenter.shared.reloadTimelines(ofKind: "watch-training")
        return
      }
      // The next workout needs the exercise library, which may not be loaded during a background wake.
      guard log.active != nil || !Library.shared.byID.isEmpty else { return }
      let now = Date.now
      let session = workout
      let training = session.map {
        let canShowSet = !$0.isOver && $0.entries.indices.contains($0.at)
        return WidgetData.Training(
          name: $0.name, exercise: canShowSet ? $0.current.lift.name : nil,
          set: canShowSet
            ? $0.text(
              kg: log.active == nil ? $0.target.kg : kg,
              reps: log.active == nil ? $0.target.reps : reps)
            : nil)
      }
      let data = WidgetData(
        updated: now, timeZone: TimeZone.current.identifier, training: training,
        active: log.active != nil, days: [], foodHidden: true, food: nil,
        recoveryHidden: true, restedAt: nil, places: [])
      do {
        try data.write()
      } catch {
        problem = "Training could not be updated on the watch face. \(error.localizedDescription)"
        do {
          try WidgetData.remove()
        } catch {
          problem =
            "Training could not be removed from the watch face. \(error.localizedDescription)"
        }
      }
      WidgetCenter.shared.reloadTimelines(ofKind: "watch-training")
    }

    func publishRecovery() {
      #if DEBUG
        guard !isPretending else { return }
      #endif
      guard !isUnread else { return }
      if storageProblem != nil {
        do {
          try WatchRecovery.remove()
        } catch {
          Logger(subsystem: "ojb.stabel", category: "watch-recovery")
            .error("Could not remove the recovery snapshot: \(error.localizedDescription)")
          problem =
            "Recovery could not be removed from the watch face. \(error.localizedDescription)"
        }
        WidgetCenter.shared.reloadTimelines(ofKind: "muscle-recovery")
        return
      }
      let hasSets = (log.workouts + [log.active].compactMap { $0 }).contains { workout in
        workout.entries.contains { !$0.working.isEmpty }
      }
      let now = Date.now
      let hidden = !Shown.recovery.isOn
      let times =
        !hidden && hasSets
        ? Muscle.trained.map { now.addingTimeInterval(Double($0.hours(log)) * 3600) }
        : nil
      do {
        try WatchRecovery(hidden: hidden, restedAt: times).write()
      } catch {
        Logger(subsystem: "ojb.stabel", category: "watch-recovery")
          .error("Could not write the recovery snapshot: \(error.localizedDescription)")
        problem = "Recovery could not be updated on the watch face. \(error.localizedDescription)"
        do {
          try WatchRecovery.remove()
        } catch {
          Logger(subsystem: "ojb.stabel", category: "watch-recovery")
            .error("Could not remove the recovery snapshot: \(error.localizedDescription)")
          problem =
            "Recovery could not be removed from the watch face. \(error.localizedDescription)"
        }
      }
      WidgetCenter.shared.reloadTimelines(ofKind: "muscle-recovery")
    }
  #endif
  private func receive(_ incoming: Log) {
    #if DEBUG
      guard !isPretending else { return }
    #endif
    guard !isUnread else { return }
    var merged = log
    merged.merge(incoming)
    merged.forget(at: .now)
    guard merged != log else { return }
    take(merged)
    save(sync: false)
    #if os(iOS)
      Surfaces.shared.update(.forLog(log))
    #endif
  }
  /// Whether anything new came.
  @discardableResult private func mergeReceived() -> Bool {
    var merged = log
    do {
      let damaged = try files.mergeReceived(at: .now, into: &merged, save: files.write)
      if let damaged {
        problem =
          "Some training from the other device could not be read and was not added. It is still on that device. \(damaged.localizedDescription)"
      }
    } catch {
      problem = "Training from the other device was not saved. \(error.localizedDescription)"
    }
    guard merged != log else { return false }
    take(merged)
    #if os(iOS)
      Journal.shared.note(log)
    #endif
    return true
  }
  private func take(_ merged: Log) {
    let previous = log.active
    let oldButton = log.mainButton(at: .now)
    // Everything was deleted on the iPhone, and so is what was kept aside here.
    if merged.cleared != log.cleared { try? files.removeUnread() }
    log = merged
    /// Whether the numbers that were chosen are still for what comes now.
    func isSameSet() -> Bool {
      guard previous?.id == log.active?.id, previous?.at == log.active?.at else { return false }
      let (old, new) = (previous?.current, log.active?.current)
      guard old?.lift.id == new?.lift.id, old?.lift.way == new?.lift.way else { return false }
      guard old?.lift.machine?.id == new?.lift.machine?.id, old?.lift.unit == new?.lift.unit,
        old?.lift.weights == new?.lift.weights
      else { return false }
      return old?.done.map(\.key) == new?.done.map(\.key)
    }
    if !isSameSet() { prepare() }
    if log.active == nil { hold = nil }
    if oldButton != log.mainButton(at: .now) { traded = .now }
    let known = Set(previous?.entries.flatMap(\.done).map(\.key) ?? [])
    let session = log.active ?? log.workouts.first { $0.id == previous?.id }
    let isNews = session?.entries.flatMap(\.done).contains { !known.contains($0.key) } == true
    if isNews || previous != nil && previous?.id != log.active?.id { Bell.clear() }
    Bell.set(for: log.active?.restUntil)
  }

  func select(_ machine: Apparatus) {
    let old = log.active
    log.select(machine, Library.shared.byID, now: .now)
    if log.active != old {
      prepare()
      if hold == nil { Bell.set(for: log.active?.restUntil) }
    }
    save()
  }

  func correct(
    workout: UUID, entry: Int, set: Done, value: Double,
    unit: WeightUnit, reps: Int, left: Int?
  ) -> Bool {
    let oldTarget = log.active?.target
    let untouched = oldTarget.map { abs(kg - $0.kg) < 0.000_001 && self.reps == $0.reps } ?? false
    guard
      log.correct(
        workout: workout, entry: entry, set: set.key, version: set.version,
        value: value, unit: unit, reps: reps, left: left, now: .now)
    else {
      problem = "The set changed or a number is invalid. Reopen the set and try again."
      return false
    }
    if untouched, oldTarget != log.active?.target, let target = log.active?.target {
      (kg, self.reps) = (target.kg, target.reps)
    }
    save()
    return true
  }

  func resolve(workout: UUID, entry: Int, key: String, choice: String) {
    guard log.resolve(workout: workout, entry: entry, key: key, choice: choice, now: .now) else {
      problem = "The conflicting set changed. Reopen All sessions and choose its current version."
      return
    }
    save()
  }
  /// The session that is on, as it was before a set was removed, until something else is.
  private(set) var removed: Workout?
  #if os(iOS)
    func remove(_ sets: Set<String>? = nil, from workout: Workout) {
      removed = log.active?.id == workout.id ? workout : nil
      log.remove(sets, from: workout.id, at: .now)
      if log.active?.id == workout.id {
        prepare()
        // It names the exercise that comes now, which can be another one.
        Bell.set(for: log.active?.restUntil)
      }
      save()
    }
    func bringBack() {
      guard let workout = removed else { return }
      removed = nil
      log.bringBack(workout, at: .now)
      if log.active?.id == workout.id {
        prepare()
        Bell.set(for: log.active?.restUntil)
      }
      save()
    }
  #endif
  #if os(iOS)
    /// Takes back something from Log, or does it again.
    func undo(_ deed: Deed) {
      guard !isUnread else { return }
      let before = log
      var session: Workout?
      if case .pain(_, let told) = deed.turns.first, let pained, pained.pain.key == told.key {
        // What the pain took out of the session comes back with it.
        session = pained.first
      }
      log.undo(deed, session, at: .now)
      guard log != before else { return }
      if let made, !log.spots.contains(where: { $0.id == made.spot.id }) { log.choose(made.before) }
      (pained, removed, made) = (nil, nil, nil)
      if log.active != before.active {
        prepare()
        Bell.set(for: log.active?.restUntil)
      }
      save()
      Surfaces.shared.update(.forLog(log))
    }
    /// Whether a session is on, here or on the watch.
    var isTraining: Bool {
      log.active != nil || onWatch.map { !log.isOver($0) } == true
    }
    /// Deletes all training. The other device does the same when it hears of it.
    func reset() -> Bool {
      guard !isUnread, !isTraining else { return false }
      guard Journal.shared.forget(food: false) else {
        problem = Journal.shared.problem
        return false
      }
      let before = log
      Pair.shared.cancelTraining()
      log.clear(at: .now)
      save()
      #if DEBUG
        if isPretending { return true }
      #endif
      guard lastSaveSucceeded else {
        log = before
        // One of the two files may have been written.
        try? files.write(before)
        Journal.shared.remember(before)
        Pair.shared.sendTraining(before)
        return false
      }
      (pained, removed, made, short) = (nil, nil, nil, nil)
      for key in ["short", "askedNear"] { UserDefaults.standard.removeObject(forKey: key) }
      do {
        try files.removeUnread()
      } catch {
        // The rest is deleted, so it is told as done with this beside it.
        problem = "Some old files were not deleted. \(error.localizedDescription)"
      }
      return true
    }
  #endif
  private func prepare() {
    left = nil
    if hold != nil {
      hold = nil
      Bell.set(for: nil)
    }
    guard let workout = log.active, !workout.isOver else { return }
    let target = workout.target
    (kg, reps) = (target.kg, target.reps)
    // The numbers are the planned ones again, so nothing is taken as changed here.
    if let told {
      self.told = nil
      hear(told)
    }
  }
  /// The set to do now, with what was chosen or counted.
  var nextSet: NextSet? {
    log.active?.planned.map { NextSet(set: $0.set, kg: kg, reps: reps, felt: felt, left: left) }
  }
  /// The watch counts, so a set that is logged from the phone gets that number.
  private func hear(_ new: NextSet) {
    let old = told
    told = new
    guard let nextSet, let planned = log.active?.planned else { return }
    let next = nextSet.hearing(new, after: old?.set == nextSet.set ? old ?? planned : planned)
    guard next != nextSet else { return }
    #if os(iOS)
      let before = log.active?.shown(nextSet)
    #endif
    (kg, reps, felt, left) = (next.kg, next.reps, next.felt, next.left)
    #if os(iOS)
      // The app may be in the background, where nothing else tells of it.
      if log.active?.shown(self.nextSet) != before { Surfaces.shared.update(.current) }
    #endif
  }

  #if os(iOS)
    /// Sends a press to the watch when it is running the app. What is done there is seen here too.
    func press<Did: Codable & Sendable>(_ wish: Wish? = nil) async -> Pressed<Did> {
      guard !isUnread else { return .silent }
      let watch = await Pair.shared.watch()
      guard !Task.isCancelled else { return .away }
      switch watch {
      case .none: return .here
      case .away: return onWatch.map { !log.isOver($0) } == true ? .away : .silent
      case .near: break
      }
      let base = nextSet.map { mine in told.flatMap { $0.set == mine.set ? $0 : nil } }
      let press = Press(
        log: log.latest, set: nextSet, base: base ?? log.active?.planned, until: .now + 2,
        wish: wish)
      // An older app on the watch would not see the wish, and do whatever came next.
      let answer: Receipt<Did>? = await Pair.shared.ask(press, as: wish == nil ? "press" : "wish")
      guard let answer else { return .unsure }
      receive(answer.log)
      if let set = answer.set { hear(set) }
      return answer.did.map { .there($0) } ?? .here
    }
  #else
    /// `step` is done at once, with nothing in between, on the set that is the newest on both. It is
    /// not done when no session was going on here, also when the iPhone has one.
    func answerPresses<Did: Codable & Sendable>(with step: @escaping () -> Did) {
      let answer: (Press) -> Receipt<Did>? = { [self] press in
        read()
        guard !isUnread, .now < press.until else { return nil }
        let mine = log.active?.id
        receive(press.log)
        guard let mine, log.active?.id == mine else { return Receipt(log: log.latest) }
        // It was done here in the meantime, so the iPhone only needs to know.
        if let wish = press.wish, log.active?.allows(wish, at: .now) != true {
          return Receipt(log: log.latest, set: nextSet)
        }
        if let set = nextSet.map(press.applied) {
          (kg, reps, felt, left) = (set.kg, set.reps, set.felt, set.left)
        }
        let did = step()
        return Receipt(did: did, log: log.latest, set: nextSet)
      }
      for name in ["press", "wish"] { Pair.shared.answer(name, answer) }
    }
  #endif

  /// The session that is going on, or else the next one.
  var workout: Workout? { log.active ?? next }
  var next: Workout? {
    guard let whole else { return nil }
    return lessTime(for: whole).map { log.shortened(whole, to: $0) } ?? whole
  }
  /// The next session as it is planned.
  private var whole: Workout? {
    let library = Library.shared.byID
    guard !library.isEmpty, !isUnread else { return nil }
    if let plan = log.pickedPlan {
      let workout = log.session(plan, in: library, now: .now)
      if !workout.entries.isEmpty { return workout }
    }
    return log.next(in: library, now: .now)
  }
  func pick(_ plan: Int) {
    log.pick(plan, at: .now)
    save()
  }
  /// Less time for the next session, today only. It is kept, since a widget or a shortcut can start it
  /// after the app was closed.
  private nonisolated struct Short: Codable {
    /// Nothing when all of it was chosen.
    var minutes: Int?, plan: Int, day: Date, after: UUID?
  }
  private var short: Short? = UserDefaults.standard.data(forKey: "short").flatMap {
    try? JSONDecoder().decode(Short.self, from: $0)
  }
  /// The minutes that were chosen, when they still count. After a long pause the session is a short
  /// one until something else is chosen.
  private func lessTime(for whole: Workout) -> Int? {
    guard let short, short.plan == whole.plan, short.after == log.workouts.last?.id,
      Calendar.current.isDateInToday(short.day)
    else {
      #if os(iOS)
        // Only iPhone can choose the whole session again.
        return log.daysAway(at: .now) == nil
          ? nil : log.times(for: whole).min { abs($0 - 30) < abs($1 - 30) }
      #else
        return nil
      #endif
    }
    return short.minutes.flatMap { $0 < whole.minutes ? $0 : nil }
  }
  func shorten(_ whole: Workout, to minutes: Int?) {
    short = Short(
      minutes: minutes, plan: whole.plan, day: .now, after: log.workouts.last?.id)
    #if DEBUG
      if isPretending { return }
    #endif
    UserDefaults.standard.set(short.flatMap { try? JSONEncoder().encode($0) }, forKey: "short")
  }
  /// The time of the next session, and what a shorter one takes away.
  struct Time {
    var whole: Workout
    /// The shorter times it can be done in, and the one that was chosen.
    var less: [Int], chosen: Int?
    /// Exercises that are left out, and the sets fewer in those that stay.
    var out: [String] = [], sets = 0
  }
  var time: Time? {
    guard log.active == nil, let whole else { return nil }
    var time = Time(whole: whole, less: log.times(for: whole), chosen: lessTime(for: whole))
    guard let chosen = time.chosen else { return time }
    let kept = log.shortened(whole, to: chosen).entries
    for entry in whole.entries {
      if let same = kept.first(where: { $0.lift.id == entry.lift.id }) {
        time.sets += entry.sets - same.sets
      } else {
        time.out.append(entry.lift.name)
      }
    }
    return time
  }
  /// Every session in the round that can be done now, the next one first.
  var sessions: [Workout] {
    let library = Library.shared.byID
    guard !library.isEmpty, !isUnread else { return [] }
    let count = log.plans.count
    return (0..<count).map {
      log.session((log.nextPlan + $0) % count, in: library, now: .now)
    }.filter { !$0.entries.isEmpty }
  }
  var active: Workout? { log.active }
  /// The rest that is going on. One that is over is no rest.
  var rest: (from: Date, until: Date)? {
    guard let from = log.active?.restFrom, let until = log.active?.restUntil, until > .now else {
      return nil
    }
    return (from, until)
  }

  /// A tap can come just after the other device ended a session. A step is not a tap.
  func start(isTap: Bool = true) {
    lastSaveSucceeded = false
    guard log.active == nil, let next, !next.entries.isEmpty, !isTap || !isJustTraded else {
      return
    }
    log.keepPlan()
    log.active = next
    traded = .now
    (pained, made) = (nil, nil)
    prepare()
    save()
    Haptic.go.play()
  }
  nonisolated enum Step: Codable, Sendable, Equatable {
    case started, logged, restSkipped, holdStarted, finished, nothingToStart, ignored
    case failed(String)

    var wasSaved: Bool {
      switch self {
      case .started, .logged, .restSkipped, .finished: true
      case .holdStarted, .nothingToStart, .ignored, .failed: false
      }
    }

    var spoken: String {
      switch self {
      case .started: "Session started."
      case .logged: "Set logged."
      case .restSkipped: "Rest skipped."
      case .holdStarted: "Stretch started."
      case .finished: "Session finished."
      case .nothingToStart: "No session is available. Open Stabel to set one up."
      case .ignored: "Action ignored. Wait before pressing again."
      case .failed(let reason): reason
      }
    }
  }

  /// The caller confirms remote state first. This performs and checks the local action.
  @discardableResult func step() -> Step {
    if isUnread { read() }
    if isUnread { return .failed(storageProblem ?? "Training could not be read.") }
    if let lastStep, lastStep.duration(to: .now) < .seconds(1) { return .ignored }
    let previous = (log, kg, reps, left, felt, hold, told)
    let result: Step
    if let workout = active {
      if workout.isOver {
        end()
        result = .finished
      } else if rest != nil {
        skipRest(isTap: false)
        result = .restSkipped
      } else if workout.current.lift.way == .stretch, hold == nil {
        startHold(isTap: false)
        return .holdStarted
      } else {
        guard kg.isFinite, kg >= 0, reps > 0 else {
          let reason = "The weight or repetitions are invalid. Correct them in Training."
          problem = reason
          return .failed(reason)
        }
        let fixed =
          workout.target.reason == .warmup
          || [.fast, .stretch].contains(workout.current.lift.way)
        done(left: fixed ? 4 : Shown.repsLeft.isOn ? left : nil, isTap: false)
        result = .logged
      }
    } else {
      guard let next, !next.entries.isEmpty else { return .nothingToStart }
      start(isTap: false)
      result = .started
    }
    guard lastSaveSucceeded else {
      (log, kg, reps, left, felt, hold, told) = previous
      (traded, lastStep) = (nil, nil)
      Bell.set(
        for: hold?.until ?? active?.restUntil, saying: hold == nil ? "Rest is over" : "Hold is over"
      )
      let reason = storageProblem ?? "The action was not saved. Open Training and try again."
      problem = reason
      return .failed(reason)
    }
    lastStep = .now
    return result
  }
  /// How many sets there were after one was logged outside the app. Undo stands until something is
  /// done after it.
  private var outside: (session: UUID, sets: Int)?
  var isLoggedOutside: Bool {
    guard let outside, let active = log.active else { return false }
    return active.id == outside.session
      && active.entries.reduce(0) { $0 + $1.done.count } == outside.sets
  }
  func noteLoggedOutside() {
    outside = log.active.map { ($0.id, $0.entries.reduce(0) { $0 + $1.done.count }) }
  }
  func resume(_ id: UUID) {
    guard log.active == nil, let pending = log.otherSessions?.first(where: { $0.id == id }) else {
      problem =
        "A session is already running or is no longer available. Finish it, then reopen All sessions."
      return
    }
    log.otherSessions?.removeAll { $0.id == id }
    log.active = pending
    // It goes on now, so it is not taken as forgotten.
    log.active?.changed = .now
    traded = .now
    prepare()
    save()
  }
  /// A tap can be too soon after the last. A hold that is over and a step are not taps.
  func done(left: Int?, isTap: Bool = true) {
    guard !isTap || !isJustTraded else { return }
    (traded, lastStep) = (.now, .now)
    // A hold that ran out has just said so itself.
    if hold.map({ $0.until > .now }) ?? true { Bell.clear() }
    #if OWN
      if pained?.isFromSet == true { pained = nil }
    #endif
    change { $0.log(kg: kg, reps: reps, left: left, felt: felt, at: .now) }
    felt = nil
    Bell.set(for: log.active?.restUntil)
  }
  func undo() {
    outside = nil
    change { $0.undo(at: .now) }
    Bell.set(for: nil)
  }
  /// Ends the rest and nothing else. A second tap has no rest to end.
  func skipRest(isTap: Bool = true) {
    guard log.active?.restUntil != nil, !isTap || !isJustTraded else { return }
    (traded, lastStep) = (.now, .now)
    change(keeps: true) { $0.skipRest(at: .now) }
    Bell.set(for: nil)
    // The hands are busy when it is time for the other side, so it begins by itself.
    if let workout = log.active, !workout.isOver, workout.current.lift.way == .stretch,
      !workout.current.working.isEmpty
    {
      startHold(isTap: false)
    }
  }
  func startHold(isTap: Bool = true) {
    guard !isTap || !isJustTraded else { return }
    let now = Date.now
    hold = (now, now + Double(max(1, reps)))
    (traded, lastStep) = (.now, .now)
    Bell.set(for: hold?.until, saying: "Hold is over")
  }
  /// The best plan for a goal. The one that is followed stays as it was when it is good enough.
  func fitted(_ choice: Aim) -> Aim {
    isOptimized(choice) ? log.aim : log.fitted(choice, in: Library.shared.byID, now: .now)
  }
  private func isOptimized(_ choice: Aim) -> Bool {
    log.isFitted(choice, in: Library.shared.byID, now: .now)
  }
  /// What a goal comes to. It is worked out away from the screen, since it can take a second.
  func proposal(for choice: Aim) async -> Proposal {
    await Self.proposal(for: choice, log, Library.shared.byID)
  }
  @concurrent private nonisolated static func proposal(
    for choice: Aim, _ log: Log, _ library: [String: Exercise]
  ) async -> Proposal { log.proposal(for: choice, in: library, now: .now) }
  /// The next sessions follow the goal. One that is going on is finished as it began.
  func optimize(to aim: Aim) {
    log.follow(aim, at: .now)
    save()
  }
  func restMore() {
    change(keeps: true) { $0.restMore(30, at: .now) }
    Bell.set(for: log.active?.restUntil)
  }
  func later() {
    change { $0.later(at: .now) }
    Bell.set(for: log.active?.restUntil)
  }
  func go(to entry: Workout.Entry) {
    guard log.active?.current != entry else { return }
    change { $0.go(to: entry, at: .now) }
    Bell.set(for: log.active?.restUntil)
  }
  func leaveOut(_ entry: Workout.Entry) {
    change(keeps: log.active?.current.lift != entry.lift) { $0.leaveOut(entry, at: .now) }
    Bell.set(
      for: hold?.until ?? log.active?.restUntil,
      saying: hold == nil ? "Rest is over" : "Hold is over"
    )
  }
  func bringBack(_ entry: Workout.Entry, to place: Int) {
    change(keeps: log.active?.isOver == false) { $0.bringBack(entry, to: place, at: .now) }
  }
  /// The exercise that was swapped for the one that is on, when it can be done after all.
  var swappedOut: Exercise? {
    guard let workout = log.active, !workout.isOver, let id = workout.current.replaced,
      !workout.entries.contains(where: { $0.lift.id == id && $0.sets > 0 }),
      let exercise = Library.shared.byID[id], log.effect(on: Lift(exercise), at: .now) != .out
    else { return nil }
    return exercise
  }
  /// `isMissing` is when the old one cannot be done at this place, and not only this time.
  func swap(to exercise: Exercise, isMissing: Bool = false) {
    guard let old = log.active?.current.lift else { return }
    let library = Library.shared.byID
    if isMissing {
      log.lack(old.id, use: exercise.id, library, at: .now)
    } else {
      log.unlack(exercise.id, at: .now)
    }
    let lift = log.spot.lift(exercise, old.way)
    let start = log.start(lift, replacing: old, now: .now)
    change { $0.swap(to: lift, start: start, at: .now) }
    Bell.set(for: log.active?.restUntil)
  }
  /// The heaviest there is here of what the exercise is done with. Nothing takes it back.
  func cap(at top: Double?) {
    guard let lift = log.active?.current.lift else { return }
    log.cap(lift, at: top, Library.shared.byID, now: .now)
    prepare()
    if let top { kg = top }
    save()
  }
  func end() {
    pained = nil
    log.end(at: .now, in: Library.shared.all)
    save()
    Bell.clear()
    Bell.set(for: nil)
  }
  /// What was told last about pain, with what was there before it. Undo stands until something else is
  /// told, or another session starts or ends.
  struct Pained {
    var pain: Pain, old: Pain?, before: Workout?
    /// The session before it was told the first time, and when. Told again within ten minutes it is
    /// one row in Log, which takes back all of it.
    var first: Workout?, since: Date
    /// How many exercises it took out of the session, and whether it made some lighter.
    var out: Int, isLighter: Bool
    #if OWN
      /// The session before the pain was told, while it is still being answered.
      var whole: Workout?
      /// What an answer did.
      var note: (title: String?, text: String)?
      var isFromSet = false
    #endif
    var what: String {
      #if OWN
        if let note { return note.text }
      #endif
      return switch out {
      case 0: isLighter ? "Lighter today" : "\(pain.name), \(pain.level.name.lowercased())"
      case 1: "1 exercise left out"
      default: "\(out) exercises left out"
      }
    }
  }
  #if OWN
    var pained: Pained?
  #else
    private(set) var pained: Pained?
  #endif
  func hurts(_ part: String, isLeft: Bool?, _ level: Pain.Level) {
    let pain = Pain(part: part, isLeft: isLeft, level: level, at: .now)
    tell(pain) { $0.hurts(pain) }
    #if OWN
      // Reading it in the same line that changes it stops the app.
      let before = pained?.before
      pained?.whole = before
    #endif
  }
  func tell(_ pain: Pain, _ change: (inout Log) -> Void) {
    let before = log.active.flatMap { $0.isOver ? nil : $0 }
    let old = log.pains.first { $0.part == pain.part && $0.isLeft == pain.isLeft }
    let last = pained.flatMap {
      $0.pain.key == pain.key && $0.first?.id == before?.id && -$0.since.timeIntervalSinceNow < 600
        ? $0 : nil
    }
    change(&log)
    let (was, now) = (before?.entries ?? [], log.active?.entries ?? [])
    let left = Set(now.filter { !$0.isDone }.map(\.lift))
    pained = Pained(
      pain: log.pains.first { $0.part == pain.part && $0.isLeft == pain.isLeft } ?? pain,
      old: old, before: before, first: last?.first ?? before, since: last?.since ?? .now,
      out: was.count { !$0.isDone && !left.contains($0.lift) },
      isLighter: now.contains { entry in
        entry.start.most != nil
          && was.contains { $0.lift == entry.lift && $0.start.most == nil }
      })
    // The session is over when it left nothing to do.
    if log.active == nil { hold = nil }
    prepare()
    Bell.set(for: log.active?.restUntil)
    save()
  }
  func undoPain() {
    guard let last = pained else { return }
    pained = nil
    log.undo(last.pain, to: last.old, last.before, at: .now)
    prepare()
    Bell.set(for: log.active?.restUntil)
    save()
  }
  func healed(_ pain: Pain) {
    pained = nil
    var pain = pain
    (pain.isGone, pain.at) = (true, .now)
    log.hurts(pain)
    prepare()
    Bell.set(for: log.active?.restUntil)
    save()
  }
  func choose(_ spot: Spot) {
    made = nil
    log.choose(spot.id)
    save()
  }
  func save(_ spot: Spot) {
    log.save(spot, at: .now)
    save()
  }
  /// A new place, with a name no other place has. Training is there from now on.
  func added(_ spot: Spot) -> Spot {
    var spot = spot
    // The gym one began with is a place of its own when there are two.
    if spot.kind == .gym, let first = log.choices.first, first.id == Spot.gym.id {
      log.save(first, at: .now)
    }
    let names = Set(log.spots.map(\.name))
    let name = spot.name
    var number = 2
    while names.contains(spot.name) {
      spot.name = "\(name) \(number)"
      number += 1
    }
    log.save(spot, at: .now)
    choose(spot)
    return spot
  }
  /// What every exercise of the week is at a place, worked out away from the screen.
  func week(at spot: Spot, asIs: Bool = false) async -> [There] {
    await Self.week(at: spot, asIs: asIs, log, Library.shared.byID)
  }
  @concurrent private nonisolated static func week(
    at spot: Spot, asIs: Bool, _ log: Log, _ library: [String: Exercise]
  ) async -> [There] { log.week(at: spot, asIs: asIs, in: library, now: .now) }
  /// How many fewer exercises change with each of these there too. `now` is how many change without.
  func gains(of kits: [String], at spot: Spot, now: Int) async -> [String: Int] {
    var gains: [String: Int] = [:]
    for kit in kits where !Task.isCancelled {
      var more = spot
      more.has.insert(kit)
      gains[kit] = await now - week(at: more).count(where: \.isOther)
    }
    return gains
  }
  /// The place that was just made, which Plan tells about.
  private(set) var made: (spot: Spot, count: Int, before: UUID?)?
  /// One yes to a new place and to what the sessions become there.
  func use(_ spot: Spot, _ week: [There]) {
    let before = log.here
    let spot = added(spot)
    log.agree(to: week, at: spot, now: .now)
    made = (spot, week.count(where: \.isOther), before)
    save()
  }
  func agree(to week: [There], at spot: Spot) -> Spot {
    log.agree(to: week, at: spot, now: .now)
    save()
    return log.spots.first { $0.id == spot.id } ?? spot
  }
  func remove(_ spot: Spot) {
    log.remove(spot, at: .now)
    if made?.spot.id == spot.id { made = nil }
    save()
  }
  func arrive(at point: Spot.Point) {
    log.arrive(at: point)
    save()
  }
  /// What the next session needs that is not here, and what would do instead.
  var missing: [(from: Exercise, to: Exercise?)] {
    guard log.active == nil, let next else { return [] }
    return log.missing(from: next, in: Library.shared.byID, now: .now)
  }
  /// "More sets of" when nothing here does the same, so what the session has gets its sets.
  func name(
    of swap: (from: Exercise, to: Exercise?), among swaps: [(from: Exercise, to: Exercise?)]
  ) -> String {
    guard let to = swap.to else { return "Left out" }
    guard let next, log.addsSets(swap, among: swaps, in: next) else { return to.name }
    return "More sets of \(to.name)"
  }
  func question(about count: Int) -> String {
    "\(count) \(count == 1 ? "exercise has" : "exercises have") no equipment at \(log.spot.name)"
  }
  func agree(to swaps: [(from: Exercise, to: Exercise?)]) {
    guard let next else { return }
    log.agree(to: swaps, in: next.plan, at: .now)
    save()
  }
  /// The swap the app asks about.
  var question: Change? { log.changes.last { $0.answer == .waiting } }
  func answer(_ change: Change, _ answer: Change.Answer) {
    log.answer(change.id, answer, at: .now)
    save()
  }
  var options: Options {
    get { log.options ?? Options() }
    set {
      let old = log.active?.planned
      log.choose(newValue, at: .now)
      // A weight that was chosen stays, unless a warm-up came or went.
      if log.active?.planned != old { prepare() }
      save()
    }
  }
  /// `keeps` is for what does not touch the next set, so a weight that was chosen stays.
  private func change(keeps: Bool = false, _ body: (inout Workout) -> Void) {
    guard var workout = log.active else { return }
    body(&workout)
    log.active = workout
    if !keeps { prepare() }
    save()
  }
  /// What could be done in place of the exercise that is on now.
  func swaps(_ count: Int) -> [Match] {
    guard let workout = log.active, !workout.isOver,
      let exercise = Library.shared.byID[workout.current.lift.id]
    else { return [] }
    // The one it can go back to has its own row.
    let used = Set(workout.entries.map(\.lift.id) + [swappedOut?.id].compactMap(\.self))
    return Array(
      Swap.others(
        for: exercise, workout.current.lift.way,
        in: Library.shared.all.filter { log.aim.allows($0) }, without: used,
        at: log.spot
      )
      .filter { log.effect(on: Lift($0.exercise), at: .now) != .out }.prefix(count))
  }
  /// Opens the pages as if something had been done, from what the app was started with.
  func open() async {
    read()
    await Library.shared.load()
    // A forgotten session is ended with the library.
    read()
    #if DEBUG
      let start = UserDefaults.standard
      if start.bool(forKey: "new") {
        isPretending = true
        log = Log()
        start.removeObject(forKey: "welcomed")
      }
      if start.bool(forKey: "example") {
        pretend()
        if let goal = start.string(forKey: "aim").flatMap(Goal.init) {
          log.chosen = Aim(goal: goal, stretches: start.bool(forKey: "flexible"), since: .now)
        }
      }
      if let kind = start.string(forKey: "at").flatMap(Spot.Kind.init) {
        if kind != log.spot.kind { _ = added(.usual(kind)) }
        if start.bool(forKey: "agree") { agree(to: missing) }
      }
      if let sets = start.string(forKey: "sets").flatMap(Int.init) {
        self.start()
        for _ in 0..<sets where log.active?.isOver == false {
          done(left: 2, isTap: false)
        }
        if !start.bool(forKey: "rest") { skipRest(isTap: false) }
        (traded, lastStep) = (nil, nil)
      }
      if start.bool(forKey: "hurt") { hurts("deltoids", isLeft: true, .moderate) }
    #endif
    #if os(watchOS)
      if !isUnread { Pair.shared.sendTraining(log) }
      publishTraining()
    #endif
  }
  /// The weight an exercise would start at.
  func opening(_ exercise: Exercise) -> Double {
    let old = log.active?.current.lift
    return log.start(log.spot.lift(exercise, old?.way), replacing: old, now: .now).kg
  }

  #if DEBUG
    private var isPretending = Pair.isPretending
    /// Shows training that never happened. It is never saved.
    func pretend() {
      isPretending = true
      log = .example(
        in: Library.shared.byID, until: .now, form: Vital.nights(until: .now).form)
      // A question comes after 16 weeks, and the example is shorter.
      if let plan = log.plans.firstIndex(where: { plan in
        plan.parts.contains { $0.id == "machine-pec-fly" }
      }) {
        log.changes.append(
          Change(
            date: .now, kind: .swap(plan: plan, from: "machine-pec-fly", to: "dumbbell-chest-fly")))
      }
    }
  #endif
}

/// Says that the rest is over when the app is not open. It is the only thing the app says by itself.
private enum Bell {
  private static let id = "rest"
  /// The last one that was asked for. One before it may still be waiting for an answer.
  private static var asking: Task<Void, Never>?
  /// Takes away what was said, since the next set is done and it is about the rest before it.
  static func clear() {
    UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: [id])
  }
  static func set(for date: Date?, saying title: String = "Rest is over") {
    let center = UNUserNotificationCenter.current()
    center.removePendingNotificationRequests(withIdentifiers: [id])
    asking?.cancel()
    guard let date, date > .now, !UserDefaults.standard.bool(forKey: "quiet") else { return }
    // A queued snapshot can reach this before Store.shared finishes initializing.
    asking = Task { @MainActor in
      let isRest = Store.shared.active?.restUntil == date
      // The hands are busy during a stretch, so the question waits for a rest.
      if !isRest {
        guard await center.notificationSettings().authorizationStatus != .notDetermined
        else { return }
      }
      guard (try? await center.requestAuthorization(options: [.alert, .sound])) == true,
        !Task.isCancelled, date > .now,
        Store.shared.active?.restUntil == date || Store.shared.hold?.until == date
      else { return }
      let content = UNMutableNotificationContent()
      content.title = title
      content.body = Store.shared.active?.current.lift.name ?? ""
      content.sound = .default
      content.interruptionLevel = .timeSensitive
      let wait = max(1, date.timeIntervalSinceNow)
      try? await center.add(
        UNNotificationRequest(
          identifier: id, content: content,
          trigger: UNTimeIntervalNotificationTrigger(timeInterval: wait, repeats: false)))
    }
  }
}

/// The groups of muscles the pages show, and what the log says about each.
struct Muscle: Identifiable {
  var id: String { name }
  let name: String, parts: Set<String>
  /// Those the plans train come first, and then the ones that mostly help.
  static let all =
    trained + [
      Muscle(name: "Forearms", parts: ["forearm"]),
      Muscle(name: "Traps", parts: ["trapezius"]),
      Muscle(name: "Lower back", parts: ["lower-back"]),
      Muscle(name: "Obliques", parts: ["obliques"]),
      Muscle(name: "Inner thighs", parts: ["adductors"]),
    ]
  static let trained = Area.allCases.map { area in
    Muscle(name: area.name, parts: area == .calves ? ["calves", "tibialis"] : [area.rawValue])
  }
  static let legs: Set<String> = ["Quads", "Hamstrings", "Glutes", "Calves", "Inner thighs"]
  /// What it is shown as.
  static func group(_ part: String) -> String {
    all.first { $0.parts.contains(part) }?.name ?? "Traps"
  }
  var isBehind: Bool { !parts.isDisjoint(with: Lift.behind) }
  static func title(_ part: String) -> String {
    switch part {
    case "gluteal": "Glutes"
    case "deltoids": "Shoulders"
    case "quadriceps": "Quads"
    case "hamstring": "Hamstrings"
    case "trapezius": "Traps"
    case "tibialis": "Shins"
    case "forearm": "Forearms"
    case "upper-back": "Back"
    case "adductors": "Inner thighs"
    default: part.prefix(1).uppercased() + part.dropFirst().replacing("-", with: " ")
    }
  }
  /// The least rested muscle decides for the group.
  func rested(_ log: Log) -> Double {
    let rested = log.rested(at: .now)
    return parts.map { rested[$0, default: 1] }.min() ?? 1
  }
  /// Until it can be trained hard again. Rest comes back at the same pace it is counted with.
  func hours(_ log: Log) -> Int {
    let ready = rested(log)
    return ready >= Log.isRested
      ? 0 : Int((36 * Foundation.log((1 - ready) / (1 - Log.isRested))).rounded(.up))
  }
  func sets(_ log: Log) -> Double { log.sets(of: parts, from: Log.week(to: .now)) }
  /// What the program gives it in a week, and a little less is still enough.
  func goal(_ log: Log) -> ClosedRange<Int> {
    let planned = log.planned(parts, in: Library.shared.byID)
    return Int(planned * 0.8)...max(1, Int(planned))
  }
  func state(_ log: Log) -> MuscleState {
    log.state(of: parts, goal: goal(log).lowerBound, at: .now)
  }
  /// The state in as little room as there is under a picture.
  func short(_ log: Log) -> String {
    switch state(log) {
    case .ready: "\(Int(sets(log))) of \(max(1, goal(log).lowerBound))"
    case .done: "Done"
    case .resting: "\(hours(log)) h"
    case .pain: "Hurts"
    }
  }
  /// The same for VoiceOver.
  func long(_ log: Log) -> String {
    switch state(log) {
    case .ready: "ready, \(Int(sets(log))) of \(max(1, goal(log).lowerBound)) sets"
    case .done: "done"
    case .resting: "resting, \(hours(log)) \(hours(log) == 1 ? "hour" : "hours") left"
    case .pain: "hurts"
    }
  }
  /// How much of most of the planned sets it has had in the last seven days, from none to all.
  /// The plan gives little or nothing for what mostly helps, so four sets are the least that fill it.
  func filled(_ log: Log) -> Double {
    let isTrained = Self.trained.contains { $0.name == name }
    return min(1, sets(log) / Double(max(isTrained ? 1 : 4, goal(log).lowerBound)))
  }
}

extension Workout {
  /// What it trains, as the body shows it.
  var colours: [String: Color] {
    var colours: [String: Color] = [:]
    for part in entries.flatMap(\.lift.helps) {
      colours[part] = .brand.mix(with: .gray, by: 0.6)
    }
    for part in entries.flatMap(\.lift.main) { colours[part] = .brand }
    return colours
  }
  /// The groups it trains, the first exercise first.
  var groups: [String] {
    var seen: Set<String> = []
    return entries.map { Muscle.group($0.lift.main[0]) }.filter { seen.insert($0).inserted }
  }
  /// Only the exercises that were done.
  var trained: Workout {
    var trained = self
    trained.entries.removeAll(where: \.working.isEmpty)
    return trained
  }
  /// Until all it trains can be trained hard again. The muscle that takes longest decides.
  func hours(_ log: Log) -> Int { leastRested(log)?.hours ?? 0 }
  /// That muscle and its hours.
  func leastRested(_ log: Log) -> (name: String, hours: Int)? {
    // A stretch does not need rest.
    let parts = Set(entries.filter { $0.lift.way != .stretch }.flatMap(\.lift.main))
    return Muscle.all.filter { !parts.isDisjoint(with: $0.parts) }
      .map { (name: $0.name, hours: $0.hours(log)) }.max { $0.hours < $1.hours }
  }
  var seenFromBehind: Bool { ["Back", "Traps", "Lower back"].contains(groups.first) }
}

extension Lift {
  static let behind: Set<String> = [
    "upper-back", "trapezius", "lower-back", "gluteal", "hamstring", "calves", "triceps", "neck",
  ]
  /// Shoulders are seen from both sides, so what else works decides.
  var seenFromBehind: Bool {
    guard main[0] == "deltoids" else { return Self.behind.contains(main[0]) }
    let telling = (main + helps).first { $0 != "deltoids" } ?? ""
    return telling != "triceps" && Self.behind.contains(telling)
  }
  /// Without a movement there is only the body to look at.
  var hasStage: Bool { move != nil || Shown.body.isOn }
  /// The movement when there is one, or else the muscles it trains.
  func stage(kg: Double? = nil) -> Stage {
    let place = Store.shared.log.spot
    if let move { return Stage(Move.named(move), kg: kg, in: place) }
    return Stage(
      Dictionary(
        main.map { ($0, Color.brand) } + helps.map { ($0, Color.brand.mix(with: .gray, by: 0.5)) },
        uniquingKeysWith: { first, _ in first }),
      turn: seenFromBehind ? 2.75 : 0.35, in: place)
  }
  var group: String { Muscle.group(main[0]) }
}

extension Lift {
  /// Nothing that can be made heavier, so only the repetitions are chosen.
  var isPlain: Bool { heaviest == 0 }
  /// One step up or down among the weights there are.
  func next(_ kg: Double, _ way: Double) -> Double {
    if let weights { return weights.round(kg + way * step) }
    return max(load == "body" ? 0 : step, kg + way * step)
  }
}

extension Spot {
  /// The time of day there. Where the place is not known, the time zone says enough.
  func daylight(at date: Date, dark: Bool) -> Daylight {
    Daylight(at: date, point, dark: dark)
  }
}
extension Daylight {
  init(at date: Date, _ point: Spot.Point?, dark: Bool) {
    #if DEBUG
      let set = UserDefaults.standard
      if let sun = set.string(forKey: "sun").flatMap(Double.init) {
        self.init(sun: sun, isRising: set.bool(forKey: "morning"), isDark: dark)
        return
      }
    #endif
    let zone = Double(TimeZone.current.secondsFromGMT(for: date)) / 240
    let point = point ?? Spot.Point(latitude: 45, longitude: zone)
    let sun = Sun.height(at: date, point)
    self.init(
      sun: sun, isRising: Sun.height(at: date + 60, point) > sun, isDark: dark)
  }
}

extension Spot.Kind {
  var name: String { rawValue.capitalized }
  var symbol: String {
    switch self {
    case .home: "house.fill"
    case .hotel: "suitcase.rolling.fill"
    case .gym: "dumbbell.fill"
    }
  }
}

extension Pain {
  static func hasSides(_ part: String) -> Bool { !["abs", "lower-back", "neck"].contains(part) }
  /// As the body colours it.
  var key: String { isLeft.map { ($0 ? "left " : "right ") + part } ?? part }
  var name: String {
    isLeft.map { ($0 ? "Left " : "Right ") + word }
      ?? word.prefix(1).uppercased() + word.dropFirst()
  }
  private var word: String {
    [
      "deltoids": "shoulder", "gluteal": "glute", "calves": "calf", "knees": "knee",
      "quadriceps": "thigh", "forearm": "forearm", "tibialis": "shin",
    ][part] ?? part.replacing("-", with: " ")
  }
  var mark: Mark {
    if !Shown.body.isOn { return .muscle(word.prefix(1).uppercased() + word.dropFirst()) }
    return .muscle(part == "knees" ? "Knees" : Muscle.group(part))
  }
}
extension Pain.Level {
  var name: String { ["Mild", "Moderate", "Strong"][rawValue] }
}
extension Log {
  /// What still hurts.
  var hurting: [Pain] { pains.filter { $0.counts(at: .now) } }
}

struct EquipmentPage: View {
  var lift: Lift
  @Environment(\.dismiss) private var dismiss
  private let store = Store.shared
  var body: some View {
    List {
      Section {
        ForEach(store.log.spot.machinery.filter { $0.exercise == lift.id }) { machine in
          #if os(iOS)
          if drawing == "648A" || drawing == "648B" {
            HStack(spacing:14) {
              KitPicture(kit:"cable").frame(width:44,height:44)
              VStack(alignment:.leading) {
                Text(machine.name)
                if drawing == "648B" { Text(machine.range).font(.caption).foregroundStyle(.secondary) }
              }
              Spacer()
              if drawing == "648A" { Text(machine.unit.rawValue).foregroundStyle(.secondary) }
              if store.log.spot.selectedMachines?[lift.id] == machine.id { Image(systemName:"checkmark") }
            }.swipeActions {
              if drawing == "648B" { RemoveButton {} }
              Button("Edit",systemImage:"pencil") {}
            }
          } else {
            original(machine)
          }
          #else
          original(machine)
          #endif
        }
        NavigationLink("Add equipment") { EquipmentForm(lift: lift) { store.select($0) } }
      } header: {
        #if os(iOS)
        if drawing == "648A" || drawing == "648B" {
          Head(store.log.spot.kind.symbol,store.log.spot.name)
        } else { Text(store.log.spot.name).foregroundStyle(.secondary) }
        #else
        Text(store.log.spot.name).foregroundStyle(.secondary)
        #endif
      }
    }.navigationTitle("Equipment")
  }
  private func original(_ machine:Apparatus) -> some View {
          Button {
            store.select(machine)
            dismiss()
          } label: {
            LabeledContent {
              Text(machine.unit.rawValue).foregroundStyle(.secondary)
            } label: {
              Text(machine.name)
            }
          }
          #if os(iOS)
            .contextMenu {
              NavigationLink("Edit equipment") {
                EquipmentForm(lift: lift, machine: machine) { store.select($0) }
              }
            }
          #endif
  }
}

struct EquipmentForm: View {
  var lift: Lift
  var machine: Apparatus?
  var button = "Use equipment"
  var save: (Apparatus) -> Void
  @Environment(\.dismiss) private var dismiss
  @State private var name = ""
  @State private var unit = WeightUnit.kg
  @State private var from = 0.0
  @State private var to = 0.0
  @State private var step = 0.0
  @State private var links = false
  @State private var loaded = false
  var body: some View {
    Form {
      TextField("Name", text: $name)
      Picker("Unit", selection: $unit) {
        ForEach(WeightUnit.allCases, id: \.self) { Text($0.rawValue).tag($0) }
      }
      Section {
        number("Lightest", value: $from)
        number("Heaviest", value: $to)
        number("Step", value: $step)
      } header: {
        Text("Numbers printed on the equipment").foregroundStyle(.secondary)
      }
      if lift.separatesMachines {
        Section {
          Toggle("Include older sets without equipment", isOn: $links)
        } footer: {
          Text(
            "Off keeps them separate. It can be changed later."
          ).foregroundStyle(.secondary)
        }
      }
      Button(button) {
        var selected =
          machine
          ?? Apparatus(
            name: name, exercise: lift.id, unit: unit,
            weights: Weights(from: from, to: to, step: step), changed: .now)
        selected.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        selected.unit = unit
        selected.weights = Weights(from: from, to: to, step: step)
        selected.linksOldSets = links
        save(selected)
        dismiss()
      }.disabled(
        name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
          || !from.isFinite || !to.isFinite || !step.isFinite || from < 0 || to < from || step <= 0)
    }.navigationTitle(machine == nil ? "Add equipment" : "Edit equipment")
      .onAppear {
        guard !loaded else { return }
        loaded = true
        name = machine?.name ?? lift.name
        unit = machine?.unit ?? lift.unit
        from = machine?.weights.from ?? lift.unit.value(lift.lightest)
        to = machine?.weights.to ?? lift.unit.value(lift.heaviest)
        step = machine?.weights.step ?? lift.unit.value(lift.step)
        links = machine?.linksOldSets ?? false
      }
  }
  private func number(_ title: String, value: Binding<Double>) -> some View {
    TextField(title, value: value, format: .number)
      #if os(iOS)
        .keyboardType(.decimalPad)
      #endif
  }
}

extension Target {
  func why(for lift: Lift) -> (symbol: String, text: String, isUp: Bool)? {
    if lift.isCapped(self) { return ("arrow.up.right", "Heaviest here, so more reps", true) }
    guard var result = why else { return nil }
    switch reason {
    case .up(let kg): result.text = "+\(lift.weight(kg))"
    case .down(let kg): result.text = "−\(lift.weight(kg))"
    case .moreReps: result.text = "More reps"
    default: break
    }
    return result
  }
  /// Why it is this set, as a symbol and as few words as it takes.
  var why: (symbol: String, text: String, isUp: Bool)? {
    switch reason {
    case .first: ("1.circle", "First time", false)
    case .up(let kg): ("arrow.up.right", "+\(kg.formatted()) kg", true)
    case .moreReps: ("arrow.up.right", "+1 rep", true)
    case .same: nil
    case .down(let kg): ("arrow.down.right", "−\(kg.formatted()) kg", false)
    case .easy: ("leaf.fill", "Easy", false)
    case .away: ("arrow.counterclockwise", "After a break", false)
    case .warmup: ("flame", "Warm-up", false)
    case .newWay: ("target", "New goal", false)
    case .fast: ("bolt.fill", "Lift fast", false)
    case .hold: ("figure.flexibility", "Hold still", false)
    }
  }
}

extension Lift {
  /// A set in as few words as it takes.
  func text(kg: Double, reps: Int) -> String {
    if way == .stretch { return "\(reps) s" }
    return kg == 0 ? "\(reps) reps" : "\(weight(kg)) × \(reps)"
  }
  /// A set to do. What is done on one side at a time says that the repetitions are for each.
  func asked(kg: Double, reps: Int) -> String {
    [text(kg: kg, reps: reps), each].compactMap(\.self).joined(separator: " ")
  }
  /// Not "each side" for an arm or a leg, since that is what the plates on a bar are called.
  var each: String? {
    guard isOneSided == true, way != .stretch, let main = main.first else { return nil }
    let name = name.lowercased()
    if name.contains("arm and leg") { return "each side" }
    // The legs do most of the work, and one arm holds the weight.
    if ["single-arm", "snatch", "clean"].contains(where: { name.contains($0) }) {
      return "each arm"
    }
    return switch main {
    case "quadriceps", "hamstring", "gluteal", "adductors", "calves", "tibialis": "each leg"
    case "abs", "obliques", "lower-back", "neck": "each side"
    default: "each arm"
    }
  }
  func weight(_ kg: Double) -> String {
    "\(unit.value(kg).formatted(.number.precision(.fractionLength(0...2)))) \(unit.rawValue)"
  }
  /// What was done last time, all sets in one line. Nothing the first time.
  func last(_ log: Log) -> String? {
    guard isHard, let sets = log.history(for: self).last(where: { $0.way == way })?.sets else {
      return nil
    }
    return Self.text(sets)
  }
  /// What goes on each side of the bar, as the figure has it. Nothing when it is not known what the
  /// bar weighs, or when the plates do not add up to the weight.
  func plates(_ kg: Double) -> String? {
    guard load == "barbell", machine == nil, let bar = weights?.from, kg > bar else { return nil }
    let each = Plate.each(side: kg, bar: bar).map(\.kg)
    guard abs(each.reduce(0, +) * 2 + bar - kg) < 0.01 else { return nil }
    let sizes = Set(each).sorted(by: >)
    return sizes.map { size in
      let count = each.count { $0 == size }
      return count == 1 ? size.formatted() : "\(count) × \(size.formatted())"
    }.joined(separator: " + ") + " each side"
  }
  static func text(_ sets: [Done]) -> String {
    guard !sets.isEmpty else { return "No sets" }
    if sets.contains(where: { ($0.unit ?? .kg) != .kg || $0.machine != nil }) {
      return sets.map(\.text).joined(separator: ", ")
    }
    let reps = sets.map(\.reps)
    let (low, high) = (sets.map(\.kg).min() ?? 0, sets.map(\.kg).max() ?? 0)
    let kg = high == 0 ? "" : " at \(high.formatted()) kg"
    if low != high { return "\(sets.count) sets, up to \(high.formatted()) kg" }
    if Set(reps).count == 1 { return "\(sets.count) × \(reps[0])\(kg)" }
    return reps.map(String.init).joined(separator: ", ") + (kg.isEmpty ? " reps" : kg)
  }
}
extension Done {
  var weightText: String {
    let unit = unit ?? .kg
    let weight = (enteredWeight ?? unit.value(kg)).formatted(
      .number.precision(.fractionLength(0...2)))
    return "\(weight) \(unit.rawValue)"
  }
  /// Empty when it was not answered.
  var leftText: String {
    Shown.repsLeft.isOn ? left.map { $0 > 3 ? "4+ left" : "\($0) left" } ?? "" : ""
  }
  var text: String { "\(weightText) × \(reps)" + (leftText.isEmpty ? "" : ", \(leftText)") }
}
extension Gain {
  func text(for lift: Lift) -> String {
    if case .kg(let kg) = self { return "+\(lift.weight(kg))" }
    return text
  }
  var text: String {
    switch self {
    case .kg(let more): "+\(more.formatted()) kg"
    case .sets(let more): more == 1 ? "+1 set" : "+\(more) sets"
    case .reps(let more): more == 1 ? "+1 rep" : "+\(more) reps"
    }
  }
}
extension Workout {
  /// A stretch takes one side at a time.
  static func side(_ set: Int) -> String { set.isMultiple(of: 2) ? "Left side" : "Right side" }
  var side: String { Self.side(current.working.count) }
  func text(kg: Double, reps: Int) -> String {
    current.lift.way == .stretch ? side : current.lift.asked(kg: kg, reps: reps)
  }
  /// Minutes until the last set, since a session can be put away much later.
  var took: Int {
    let last = entries.flatMap(\.working).map(\.at).max() ?? began
    return max(1, Int(last.timeIntervalSince(began) / 60))
  }
  var length: String {
    sets == 0 ? "\(took) min" : "\(sets == 1 ? "1 set" : "\(sets) sets") in \(took) min"
  }
}
extension Workout.Entry {
  /// All sets in one line.
  func text(weights: Bool) -> String {
    if lift.way == .stretch { return "\(working.count) × \(working.map(\.reps).max() ?? 0) s" }
    if weights { return Lift.text(working) }
    return working.count == 1 ? "1 set" : "\(working.count) sets"
  }
}
extension Match.Why {
  var symbol: String {
    switch self {
    case .easierOnBack: "figure.stand"
    case .longer: "arrow.up.and.down"
    case .sameMovement: "arrow.triangle.2.circlepath"
    case .sameMuscles: "equal"
    case .easier: "arrow.down.right"
    }
  }
  var text: String {
    switch self {
    case .easierOnBack: "Easier on the back"
    case .longer: "Muscle more stretched"
    case .sameMovement: "Same movement"
    case .sameMuscles: "Same muscles"
    case .easier: "Easier"
    }
  }
}
extension Goal {
  var name: String { self == .size ? "Muscle" : Muscle.title(rawValue) }
  var symbol: String {
    switch self {
    case .size: "figure.strengthtraining.traditional"
    case .strength: "scalemass.fill"
    case .power: "bolt.fill"
    }
  }
}

extension View {
  /// The set counts by itself when it has been held long enough.
  func holdEnds(_ until: Date) -> some View { modifier(HoldEnds(until: until)) }
  /// Goes on by itself when the rest is over, and says so to the hand.
  func restEnds(_ until: Date) -> some View { modifier(RestEnds(until: until)) }
}
/// How long is left of a stretch, or how long it is to be.
struct HoldTime: View {
  private let store = Store.shared
  var body: some View {
    Group {
      if let hold = store.hold, hold.until > .now {
        Text(timerInterval: hold.from...hold.until, countsDown: true).holdEnds(hold.until)
      } else {
        Text(Duration.seconds(store.reps), format: .time(pattern: .minuteSecond))
      }
    }.monospacedDigit().multilineTextAlignment(.center)
  }
}
private struct HoldEnds: ViewModifier {
  var until: Date
  func body(content: Content) -> some View {
    content.task(id: until) {
      try? await Task.sleep(for: .seconds(max(0, until.timeIntervalSinceNow)))
      guard !Task.isCancelled, Store.shared.hold?.until == until else { return }
      #if os(watchOS)
        Haptic.done.play()
      #endif
      withAnimation { Store.shared.done(left: 4, isTap: false) }
    }
  }
}
private struct RestEnds: ViewModifier {
  var until: Date
  /// The rest that was said to be nearly over. The page and the bar under it both count.
  private static var told: Date?
  func body(content: Content) -> some View {
    content.task(id: until) {
      let soon = until.addingTimeInterval(-10)
      // In a rest shorter than 20 seconds it would come right after the set.
      if soon > .now, let rest = Store.shared.rest, soon.timeIntervalSince(rest.from) >= 10 {
        try? await Task.sleep(for: .seconds(soon.timeIntervalSinceNow))
        guard !Task.isCancelled, Store.shared.active?.restUntil == until else { return }
        if Self.told != until, Self.isNow(soon) { Haptic.soon.play() }
        Self.told = until
      }
      try? await Task.sleep(for: .seconds(max(0, until.timeIntervalSinceNow)))
      guard !Task.isCancelled, Store.shared.active?.restUntil == until else { return }
      if Self.isNow(until) { Haptic.go.play() }
      withAnimation { Store.shared.skipRest(isTap: false) }
    }
  }
  /// The app may have slept past the moment, and then it is no longer news.
  private static func isNow(_ date: Date) -> Bool { Date.now.timeIntervalSince(date) < 2 }
}
/// What the app says to the hand. Each feeling has one meaning, and what it says is also on the screen.
enum Haptic {
  /// A rest is nearly over.
  case soon
  /// Begin: a session has started, or a rest is over.
  case go
  /// A set is logged, or a food is found.
  case done

  func play() {
    guard Shown.haptics.isOn else { return }
    #if os(watchOS)
      let type: WKHapticType =
        switch self {
        case .soon: .click
        case .go: .start
        case .done: .success
        }
      WKInterfaceDevice.current().play(type)
    #else
      switch self {
      case .soon: UIImpactFeedbackGenerator(style: .light).impactOccurred(intensity: 0.5)
      case .go: UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
      case .done: UINotificationFeedbackGenerator().notificationOccurred(.success)
      }
    #endif
  }
}
extension View {
  /// `sensoryFeedback`, unless haptics are off.
  func haptic<T: Equatable>(
    _ feedback: SensoryFeedback, trigger: T, when: @escaping (T, T) -> Bool = { _, _ in true }
  ) -> some View {
    sensoryFeedback(feedback, trigger: trigger) { Shown.haptics.isOn && when($0, $1) }
  }
}

extension Area {
  var name: String { Muscle.title(rawValue) }
}
extension Change {
  /// The reason, and what a yes to a swap made by hand does.
  func asks(in log: Log) -> String {
    guard isRepeated == true else { return why }
    let place = log.choices.first { $0.id == self.place }?.name
    return "\(why). \(place.map { "Swap at \($0) every time?" } ?? "Change the plan?")"
  }
  var why: String {
    switch kind {
    case .swap: isRepeated == true ? "Swapped twice in a row" : "No clear gain in 16 weeks"
    case .easyWeek: "Weaker in most exercises"
    case .plan: "Chosen by hand"
    }
  }
}

/// The colour of the scene, for a page or a card that has the exercise at its top.
struct SceneColour: View {
  @Environment(\.colorScheme) private var scheme
  var body: some View {
    let seen = Store.shared.log.spot.daylight(at: .now, dark: scheme == .dark).look.seen
    Color(red: Double(seen.x), green: Double(seen.y), blue: Double(seen.z))
  }
}
extension Color { static let grey = Color.primary.opacity(0.7) }
extension EnvironmentValues { @Entry var grey = 0.7 }
extension View {
  /// Grey text has to be read on the colour of the scene.
  func onScene() -> some View {
    foregroundStyle(.primary, .primary.opacity(0.8)).environment(\.grey, 0.8)
  }
  /// Used instead of SwiftUI's own for `.secondary`, which is too pale to read in light mode. Set
  /// here and not for the whole window: the bars would keep the colours of the wrong mode.
  func foregroundStyle(_ style: HierarchicalShapeStyle) -> some View {
    modifier(Grey(style: style))
  }
}
private struct Grey: ViewModifier {
  @Environment(\.grey) private var grey
  let style: HierarchicalShapeStyle
  func body(content: Content) -> some View {
    content.foregroundStyle(AnyShapeStyle(style)).foregroundStyle(.primary, .primary.opacity(grey))
  }
}
extension Text {
  /// The same for text, which otherwise takes SwiftUI's own.
  func foregroundStyle(_ style: HierarchicalShapeStyle) -> some View {
    modifier(Grey(style: style))
  }
}
