import Foundation

#if os(watchOS)
import SwiftUI

struct TrainingRectangle: View {
  let training: WidgetData.Training?
  let fallback: String
  var variant = ""
  var body: some View {
    VStack(alignment: .leading) {
      if let training {
        if variant == "421A" {
          Text("Rest 1:24").font(.headline.monospacedDigit())
          Text(training.exercise ?? training.name)
        } else {
          Text(training.exercise ?? training.name)
          if let set = training.set {
            if variant == "421B" {
              HStack {
                Text(set).fontWeight(.medium)
                Text("1:24").font(.caption.monospacedDigit())
              }
            } else { Text(set) }
          }
          if variant == "666B" { Text("45 min") }
        }
      } else {
        Text("Training")
        Text(fallback)
      }
    }
  }
}
#endif

/// What a tap on a widget opens.
nonisolated enum WidgetLink: String {
  case session, training, food, recovery
  var url: URL { URL(string: "stabel://\(rawValue)")! }
  init?(_ url: URL) { self.init(rawValue: url.host() ?? "") }
}

nonisolated struct WidgetData: Codable, Sendable {
  struct Training: Codable, Sendable, Equatable {
    var name: String
    var exercise: String?
    var set: String?
    /// The picture of the exercise, when pictures are on.
    var picture: String?
  }
  struct Rest: Equatable {
    var muscle: String
    var until: Date
  }
  struct Day: Codable, Sendable {
    var date: Date
    var trained: Bool
    var foodLogged: Bool?
  }
  struct Place: Codable, Sendable {
    var latitude: Double
    var longitude: Double
  }
  struct Food: Codable, Sendable {
    struct Suggestion: Codable, Sendable {
      var date: Date
      var name: String?
    }

    var loggedToday: Bool
    var kcal: Double?
    var protein: Double?
    var carbs: Double?
    var fat: Double?
    var suggestions: [Suggestion]

    func suggestion(at date: Date) -> String? {
      suggestions.last { $0.date <= date }?.name
    }

    func isQuiet(at date: Date) -> Bool { !loggedToday && suggestion(at: date) == nil }
  }

  enum Relevance: Equatable {
    case active(Training), nearby(Training), food(String), night, recovery(Int), next(Training), empty
  }

  var updated: Date
  var timeZone: String
  var training: Training?
  var active: Bool
  var days: [Day]
  var foodHidden: Bool
  var food: Food?
  var recoveryHidden: Bool
  var restedAt: [Date]?
  /// Whose each of them is. Missing until the app has run after an update.
  var muscles: [String]?
  var places: [Place]

  static var example: Self {
    let now = Date.now
    let calendar = Calendar.current
    let today = calendar.startOfDay(for: now)
    let days = (0..<7).reversed().compactMap { offset in
      calendar.date(byAdding: .day, value: -offset, to: today).map {
        Day(date: $0, trained: offset == 1 || offset == 3, foodLogged: offset == 0 ? true : nil)
      }
    }
    return Self(
      updated: now, timeZone: calendar.timeZone.identifier,
      training: Training(name: "Today", exercise: "Bench press", set: "60 kg × 8"),
      active: true, days: days, foodHidden: false,
      food: Food(
        loggedToday: true, kcal: 600, protein: 30, carbs: 60, fat: 20,
        suggestions: [.init(date: now, name: "Lunch")]),
      recoveryHidden: false, restedAt: [now.addingTimeInterval(3600)], muscles: ["Chest"], places: [])
  }

  func relevance(at date: Date, nearby: Bool, calendar: Calendar = .current) -> Relevance {
    if active, let training { return .active(training) }
    if nearby, let training { return .nearby(training) }
    if !foodHidden, let suggestion = food?.suggestion(at: date) { return .food(suggestion) }
    if Self.isNight(at: date, calendar: calendar) { return .night }
    if !recoveryHidden, let restedAt { return .recovery(restedAt.count { $0 > date }) }
    if let training { return .next(training) }
    return .empty
  }

  static func isNight(at date: Date, calendar: Calendar = .current) -> Bool {
    calendar.component(.hour, from: date) < 6
  }

  static func morning(after date: Date, calendar: Calendar = .current) -> Date? {
    calendar.nextDate(
      after: date, matching: DateComponents(hour: 6, minute: 0), matchingPolicy: .nextTime)
  }

  /// When a night begins or ends.
  static func nights(after date: Date, before end: Date, calendar: Calendar = .current) -> [Date] {
    var found: [Date] = []
    for hour in [0, 6] {
      var last = date
      while let next = calendar.nextDate(
        after: last, matching: DateComponents(hour: hour, minute: 0), matchingPolicy: .nextTime),
        next < end
      {
        found.append(next)
        last = next
      }
    }
    return found.sorted()
  }

  /// What still holds on a later day, or in another time zone. Amounts and sets from the day it was
  /// saved are left out.
  func carried(to date: Date, calendar: Calendar = .current) -> Self? {
    guard updated <= date else { return nil }
    let isSameZone = timeZone == calendar.timeZone.identifier
    if isSameZone, calendar.isDate(updated, inSameDayAs: date) { return self }
    var before = calendar
    before.timeZone = TimeZone(identifier: timeZone) ?? calendar.timeZone
    func name(_ date: Date, in calendar: Calendar) -> DateComponents {
      calendar.dateComponents([.year, .month, .day], from: date)
    }
    let known = Dictionary(
      days.map { (name($0.date, in: before), $0) }, uniquingKeysWith: { first, _ in first })
    let today = calendar.startOfDay(for: date)
    var carried = self
    carried.days = (0..<7).reversed().compactMap { offset in
      calendar.date(byAdding: .day, value: -offset, to: today).map { day in
        let old = known[name(day, in: calendar)]
        return Day(date: day, trained: old?.trained ?? false, foodLogged: old?.foodLogged)
      }
    }
    if !calendar.isDate(updated, inSameDayAs: date) {
      // What the next session starts with still holds.
      if active {
        carried.training?.exercise = nil
        carried.training?.picture = nil
      }
      carried.active = false
      carried.training?.set = nil
      carried.food?.loggedToday = false
      carried.food?.kcal = nil
      carried.food?.protein = nil
      carried.food?.carbs = nil
      carried.food?.fat = nil
    }
    if !isSameZone { carried.food?.suggestions = [] }
    return carried
  }

  /// The muscles that are still resting, the one that is ready first at the top.
  func resting(at date: Date) -> [Rest] {
    zip(muscles ?? [], restedAt ?? []).map { Rest(muscle: $0, until: $1) }
      .filter { $0.until > date }.sorted { $0.until < $1.until }
  }

  func rested(from date: Date, by morning: Date) -> Int {
    (restedAt ?? []).count { $0 > date && $0 <= morning }
  }

  func retainingFood(
    at date: Date, showCalories: Bool, showNutrients: Bool, calendar: Calendar = .current
  ) -> Self? {
    guard !foodHidden, var retained = carried(to: date, calendar: calendar) else { return nil }
    if !showCalories { retained.food?.kcal = nil }
    if !showNutrients {
      retained.food?.protein = nil
      retained.food?.carbs = nil
      retained.food?.fat = nil
    }
    return retained
  }

  /// A week, so that nothing has to be read again while iPhone is locked.
  static func timeline(from date: Date, calendar: Calendar = .current) -> Date {
    calendar.date(byAdding: .day, value: 7, to: date) ?? date.addingTimeInterval(7 * 86_400)
  }

  func changes(after date: Date, before end: Date, including other: [Date] = []) -> [Date] {
    Set((restedAt ?? []) + (food?.suggestions.map(\.date) ?? []) + other)
      .filter { $0 > date && $0 < end }.sorted()
  }

  private static let group = "group.ojb.stabel"
  static var folder: URL {
    get throws {
      guard let container = FileManager.default.containerURL(
        forSecurityApplicationGroupIdentifier: group)
      else { throw CocoaError(.fileNoSuchFile) }
      return container.appending(path: "widget-data", directoryHint: .isDirectory)
    }
  }
  private static var file: URL { get throws { try folder.appending(path: "snapshot.json") } }
  static func read() throws -> Self {
    try JSONDecoder().decode(Self.self, from: Data(contentsOf: file))
  }
  static func remove() throws {
    let url = try file
    do {
      try FileManager.default.removeItem(at: url)
    } catch let error as CocoaError where error.code == .fileNoSuchFile {
      return
    }
  }
  func write() throws {
    let url = try Self.file
    var directory = url.deletingLastPathComponent()
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    var excluded = URLResourceValues()
    excluded.isExcludedFromBackup = true
    try directory.setResourceValues(excluded)
    try JSONEncoder().encode(self).write(to: url, options: [.atomic, .completeFileProtectionUnlessOpen])
  }
}

nonisolated extension WidgetData.Rest {
  /// Such as "Chest is" and "Shoulders are".
  var line: String { "\(muscle) \(muscle.hasSuffix("s") ? "are" : "is") resting" }

  /// The hour today, and otherwise the day, since it is an estimate.
  func ready(at date: Date, calendar: Calendar = .current, locale: Locale = .current) -> String {
    let day = calendar.startOfDay(for: date)
    if calendar.isDate(until, inSameDayAs: date) {
      let hour = calendar.dateInterval(of: .hour, for: until)
      let about = hour.map { $0.start == until ? until : $0.end } ?? until
      var style = Date.FormatStyle(date: .omitted, time: .shortened, locale: locale)
      (style.calendar, style.timeZone) = (calendar, calendar.timeZone)
      return "Ready about \(about.formatted(style))"
    }
    if let tomorrow = calendar.date(byAdding: .day, value: 1, to: day),
      calendar.isDate(until, inSameDayAs: tomorrow)
    {
      return "Ready tomorrow"
    }
    var style = Date.FormatStyle(locale: locale).weekday(.wide)
    (style.calendar, style.timeZone) = (calendar, calendar.timeZone)
    return "Ready \(until.formatted(style))"
  }
}
