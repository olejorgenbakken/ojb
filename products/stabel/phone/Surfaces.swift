import ActivityKit
import HealthKit
import UIKit
import WidgetKit
import os

@MainActor final class Surfaces {
  struct Input: Hashable {
    var log: Log
    /// The plan of the next session.
    var next: Int
    var hidden: Set<Shown>
    var food: Diary?
    var preserveFood: Bool
    /// The set to do now, with the weight and repetitions that were chosen.
    var set: NextSet?

    /// Nothing while the log cannot be read, so what is shown outside the app stays.
    static var current: Self? { Store.shared.isUnread ? nil : forLog(Store.shared.log) }

    static func forLog(_ log: Log) -> Self {
      let food: Diary?
      let preserveFood: Bool
      if Shown.food.isOn {
        let kitchen = Kitchen.shared
        food = kitchen.isOpen && !kitchen.isUnread ? kitchen.diary.apart : nil
        preserveFood = kitchen.isUnread || (!kitchen.isOpen && kitchen.problem == nil)
      } else {
        food = nil
        preserveFood = false
      }
      return Self(
        log: log, next: log.pickedPlan ?? log.nextPlan, hidden: Shown.off, food: food,
        preserveFood: preserveFood,
        set: log.active?.shown(Store.shared.nextSet))
    }
  }

  static let shared = Surfaces()
  private let logger = Logger(subsystem: "ojb.stabel", category: "outside")
  private let health = HKHealthStore()
  private var mirroredSession: HKWorkoutSession?
  private var pending: Input?
  private var worker: Task<Void, Never>?
  /// The widgets cannot read their copy while iPhone is locked, and would go empty.
  private var waitsForUnlock = false

  private init() {
    #if DEBUG
      guard !Pair.isPretending else { return }
    #endif
    health.workoutSessionMirroringStartHandler = { [weak self] session in
      Task { @MainActor in
        self?.mirroredSession = session
      }
    }
    Task { [weak self] in
      let unlocks = NotificationCenter.default.notifications(
        named: UIApplication.protectedDataDidBecomeAvailableNotification)
      for await _ in unlocks.map({ _ in () }) {
        guard let self, waitsForUnlock else { continue }
        update(.current)
      }
    }
  }

  func update(_ input: Input?) {
    guard let input else { return }
    #if DEBUG
      guard !UserDefaults.standard.bool(forKey: "example"),
        !UserDefaults.standard.bool(forKey: "new")
      else { return }
    #endif
    pending = input
    guard worker == nil else { return }
    worker = Task {
      while let next = pending {
        pending = nil
        await publish(next)
      }
      worker = nil
    }
  }

  func updateAndWait(_ input: Input) async {
    update(input)
    await worker?.value
  }

  private func reloadWidgets() {
    waitsForUnlock = !UIApplication.shared.isProtectedDataAvailable
    if !waitsForUnlock { WidgetCenter.shared.reloadAllTimelines() }
  }

  private func publish(_ input: Input) async {
    keepPictures(input)
    if input.preserveFood, !UIApplication.shared.isProtectedDataAvailable {
      waitsForUnlock = true
    } else {
      save(input)
    }
    let current = input.log.active.flatMap { $0.isOver ? nil : $0 }
    let state = current.map { workout in
      let rest = workout.restUntil.map { $0 > .now } ?? false
      return WorkoutActivity.ContentState(
        exercise: workout.current.lift.name,
        set: Self.text(input.set, in: workout),
        number: workout.current.working.count + 1,
        sets: workout.current.sets,
        restFrom: rest ? workout.restFrom : nil,
        restUntil: rest ? workout.restUntil : nil,
        key: workout.current.lift.way == .stretch ? nil : workout.planned?.set,
        picture: Self.picture(of: workout.current.lift))
    }
    await Self.activity(workoutID: current?.id, state: state)
  }

  /// What the next session starts with. Nothing until the library is read.
  private static func first(_ input: Input) -> Lift? {
    guard input.log.active == nil, let next = Store.shared.next, next.plan == input.next else {
      return nil
    }
    return next.entries.first?.lift
  }

  /// The one the app shows for it, when pictures are on. They are off until they are chosen.
  private static func picture(of lift: Lift) -> String? {
    guard UserDefaults.standard.bool(forKey: "pictures") else { return nil }
    let name = lift.move.map { "move-" + $0.lowercased().replacing(" ", with: "-") }
      ?? (Shown.body.isOn ? "muscle-\(lift.group)-go" : nil)
    return name.flatMap { Picture.url($0) == nil ? nil : $0 }
  }

  private func keepPictures(_ input: Input) {
    var names: [String?] = []
    if UserDefaults.standard.bool(forKey: "pictures") {
      let lift = input.log.active.flatMap { $0.isOver ? nil : $0.current.lift } ?? Self.first(input)
      names = [lift.flatMap(Self.picture), (try? WidgetData.read())?.training?.picture]
      if input.hidden.isDisjoint(with: [.body, .recovery]) {
        names += Muscle.trained.map { WidgetPicture.muscle($0.name) }
      }
    }
    var pictures: [String: URL] = [:]
    for name in names.compactMap({ $0 }) { pictures[name] = Picture.url(name) }
    do {
      // While iPhone is locked it is not known which one the widget has.
      try WidgetPicture.keep(
        pictures, removesOthers: UIApplication.shared.isProtectedDataAvailable)
    } catch {
      logger.error("Could not copy the pictures: \(error.localizedDescription)")
    }
  }

  private static func text(_ set: NextSet?, in workout: Workout) -> String {
    let target = workout.target
    return workout.current.lift.asked(kg: set?.kg ?? target.kg, reps: set?.reps ?? target.reps)
  }

  private func save(_ input: Input) {
    let log = input.log
    let now = Date.now
    let active = log.active
    let current = active.flatMap { $0.isOver ? nil : $0 }
    let plans = log.plans
    let name: String?
    if let active {
      name = active.name
    } else if !log.isNew, !plans.isEmpty, plans.indices.contains(input.next) {
      name = plans[input.next].name
    } else {
      name = nil
    }
    let last = try? WidgetData.read()
    let lift = current?.current.lift ?? Self.first(input)
    let training = name.map { name in
      // A start in the background does not read the library, so what is known of the same session stays.
      if active == nil, lift == nil, last?.active == false, last?.training?.name == name,
        let known = last?.training
      {
        return known
      }
      return WidgetData.Training(
        name: name, exercise: lift?.name,
        set: current.map { Self.text(input.set, in: $0) },
        picture: lift.flatMap(Self.picture))
    }
    let calendar = Calendar.current
    let today = calendar.startOfDay(for: now)
    let trained = Set(log.workouts.map { calendar.startOfDay(for: $0.began) })
    let diary = input.hidden.contains(.food) ? nil : input.food
    let previous = input.preserveFood ? last : nil
    let retained = previous?.retainingFood(
      at: now, showCalories: !input.hidden.contains(.calories),
      showNutrients: !input.hidden.contains(.nutrients), calendar: calendar)
    let days = (0..<7).reversed().compactMap { offset in
      calendar.date(byAdding: .day, value: -offset, to: today).map { day in
        WidgetData.Day(
          date: day, trained: trained.contains(day),
          foodLogged: diary.map { $0.eaten(on: day).isEmpty ? nil : true }
            ?? retained?.days.first { calendar.isDate($0.date, inSameDayAs: day) }?.foodLogged
            ?? nil)
      }
    }
    var food = diary.map { diary in
      let eaten = diary.eaten(on: now)
      let total = diary.total(on: now)
      var suggestions: [WidgetData.Food.Suggestion] = []
      var date = now
      let end = calendar.date(byAdding: .day, value: 2, to: today) ?? now
      while date < end {
        let plate = diary.usual(at: date, 1).first
        let name = plate.map { diary.dish($0)?.name ?? $0.name }
        if suggestions.isEmpty || suggestions.last?.name != name {
          suggestions.append(.init(date: date, name: name))
        }
        guard let next = calendar.date(byAdding: .minute, value: 30, to: date), next > date
        else { break }
        date = next
      }
      suggestions.append(.init(date: end, name: nil))
      let showCalories = !input.hidden.contains(.calories) && !eaten.isEmpty
      let showNutrients = !input.hidden.contains(.nutrients) && !eaten.isEmpty
      return WidgetData.Food(
        loggedToday: !eaten.isEmpty,
        kcal: showCalories ? total.kcal : nil,
        protein: showNutrients ? total.protein : nil,
        carbs: showNutrients ? total.carbs : nil,
        fat: showNutrients ? total.fat : nil,
        suggestions: suggestions)
    }
    if let previousFood = retained?.food {
      food = previousFood
    }
    let hasTraining =
      !log.workouts.isEmpty || active?.entries.contains { !$0.working.isEmpty } == true
    let recoveryHidden = input.hidden.contains(.recovery)
    let restedAt =
      recoveryHidden || !hasTraining
      ? nil : Muscle.trained.map { now.addingTimeInterval(Double($0.hours(log)) * 3600) }
    let places = log.spots.compactMap { spot in
      spot.point.map { WidgetData.Place(latitude: $0.latitude, longitude: $0.longitude) }
    }
    let data = WidgetData(
      updated: now, timeZone: calendar.timeZone.identifier, training: training,
      active: active != nil, days: days,
      foodHidden: input.hidden.contains(.food), food: food, recoveryHidden: recoveryHidden,
      restedAt: restedAt, muscles: restedAt == nil ? nil : Muscle.trained.map(\.name), places: places)
    do {
      try data.write()
      reloadWidgets()
    } catch {
      logger.error("Could not write the widget snapshot: \(error.localizedDescription)")
      do {
        try WidgetData.remove()
      } catch {
        logger.fault("Could not remove the stale widget snapshot: \(error.localizedDescription)")
      }
      reloadWidgets()
    }
  }

  @concurrent private nonisolated static func activity(
    workoutID: UUID?, state: WorkoutActivity.ContentState?
  ) async {
    guard let workoutID, let state else {
      for activity in Activity<WorkoutActivity>.activities {
        await activity.end(nil, dismissalPolicy: .immediate)
      }
      UserDefaults.standard.removeObject(forKey: "outsideActivity")
      return
    }
    let content = ActivityContent(state: state, staleDate: state.staleDate(at: .now))
    let matchingID = Activity<WorkoutActivity>.activities.first {
      $0.attributes.workoutID == workoutID
    }?.id
    for activity in Activity<WorkoutActivity>.activities where activity.id != matchingID {
      await activity.end(nil, dismissalPolicy: .immediate)
    }
    if let activity = Activity<WorkoutActivity>.activities.first(where: { $0.id == matchingID }) {
      await activity.update(content)
      UserDefaults.standard.set(workoutID.uuidString, forKey: "outsideActivity")
    } else if ActivityAuthorizationInfo().areActivitiesEnabled,
      UserDefaults.standard.string(forKey: "outsideActivity") != workoutID.uuidString
    {
      do {
        _ = try Activity.request(
          attributes: WorkoutActivity(workoutID: workoutID), content: content, pushType: nil)
        UserDefaults.standard.set(workoutID.uuidString, forKey: "outsideActivity")
      } catch {
        Logger(subsystem: "ojb.stabel", category: "outside")
          .error("Could not start the Live Activity: \(error.localizedDescription)")
      }
    }
  }
}
