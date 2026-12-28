import ActivityKit
import HealthKit
import os
import WidgetKit

@MainActor final class Surfaces {
  struct Input: Hashable {
    var log: Log
    var hidden: Set<Shown>
    var food: Diary?
    var preserveFood: Bool

    static var current: Self { forLog(Store.shared.log) }

    static func forLog(_ log: Log) -> Self {
      let food: Diary?
      let preserveFood: Bool
      if Shown.food.isOn {
        let kitchen = Kitchen.shared
        food = kitchen.isOpen && kitchen.problem == nil ? kitchen.diary.apart : nil
        preserveFood = !kitchen.isOpen && kitchen.problem == nil
      } else {
        food = nil
        preserveFood = false
      }
      return Self(log: log, hidden: Shown.off, food: food, preserveFood: preserveFood)
    }
  }

  static let shared = Surfaces()
  private let logger = Logger(subsystem: "party.lmfaole.progress", category: "outside")
  private let health = HKHealthStore()
  private var mirroredSession: HKWorkoutSession?
  private var pending: Input?
  private var worker: Task<Void, Never>?

  private init() {
    #if DEBUG
      guard !Pair.isPretending else { return }
    #endif
    health.workoutSessionMirroringStartHandler = { [weak self] session in
      Task { @MainActor in
        self?.mirroredSession = session
      }
    }
  }

  func update(_ input: Input) {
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

  private func publish(_ input: Input) async {
    let log = input.log
    let now = Date.now
    let active = log.active
    let current = active.flatMap { $0.isOver ? nil : $0 }
    let plans = log.plans
    let name: String?
    if let active {
      name = active.name
    } else if !log.isNew, !plans.isEmpty, plans.indices.contains(log.nextPlan) {
      name = plans[log.nextPlan].name
    } else {
      name = nil
    }
    let training = name.map { name in
      WidgetData.Training(
        name: name,
        exercise: current?.current.lift.name,
        set: current.map { $0.current.lift.text(kg: $0.target.kg, reps: $0.target.reps) }
      )
    }
    let calendar = Calendar.current
    let today = calendar.startOfDay(for: now)
    let trained = Set(log.workouts.map { calendar.startOfDay(for: $0.began) })
    let diary = input.hidden.contains(.food) ? nil : input.food
    let previous = input.preserveFood ? try? WidgetData.read() : nil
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
      while calendar.isDate(date, inSameDayAs: now) {
        let plate = diary.usual(at: date, 1).first
        let name = plate.map { diary.dish($0)?.name ?? $0.name }
        if suggestions.isEmpty || suggestions.last?.name != name {
          suggestions.append(.init(date: date, name: name))
        }
        guard let next = calendar.date(byAdding: .minute, value: 30, to: date), next > date
        else { break }
        date = next
      }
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
      restedAt: restedAt, places: places)
    do {
      try data.write()
      WidgetCenter.shared.reloadAllTimelines()
    } catch {
      logger.error("Could not write the widget snapshot: \(error.localizedDescription)")
      do {
        try WidgetData.remove()
      } catch {
        logger.fault("Could not remove the stale widget snapshot: \(error.localizedDescription)")
      }
      WidgetCenter.shared.reloadAllTimelines()
    }
    let state = current.map { workout in
      WorkoutActivity.ContentState(
        exercise: workout.current.lift.name,
        set: workout.current.lift.text(kg: workout.target.kg, reps: workout.target.reps),
        restFrom: workout.restFrom,
        restUntil: workout.restUntil)
    }
    await Self.activity(workoutID: current?.id, state: state)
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
    let content = ActivityContent(state: state, staleDate: .now.addingTimeInterval(120))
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
        Logger(subsystem: "party.lmfaole.progress", category: "outside")
          .error("Could not start the Live Activity: \(error.localizedDescription)")
      }
    }
  }
}
