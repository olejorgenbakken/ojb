import Foundation

nonisolated struct WidgetData: Codable, Sendable {
  struct Training: Codable, Sendable, Equatable {
    var name: String
    var exercise: String?
    var set: String?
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
  }

  enum Relevance: Equatable {
    case active(Training), nearby(Training), food(String), recovery(Int), next(Training), empty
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
      recoveryHidden: false, restedAt: [now.addingTimeInterval(3600)], places: [])
  }

  func relevance(at date: Date, nearby: Bool) -> Relevance {
    if active, let training { return .active(training) }
    if nearby, let training { return .nearby(training) }
    if !foodHidden, let suggestion = food?.suggestion(at: date) { return .food(suggestion) }
    if !recoveryHidden, let restedAt { return .recovery(restedAt.count { $0 > date }) }
    if let training { return .next(training) }
    return .empty
  }

  func isCurrent(at date: Date, calendar: Calendar = .current) -> Bool {
    timeZone == calendar.timeZone.identifier && updated <= date
      && calendar.isDate(updated, inSameDayAs: date)
  }

  func retainingFood(
    at date: Date, showCalories: Bool, showNutrients: Bool, calendar: Calendar = .current
  ) -> Self? {
    guard !foodHidden, isCurrent(at: date, calendar: calendar) else { return nil }
    var retained = self
    if !showCalories { retained.food?.kcal = nil }
    if !showNutrients {
      retained.food?.protein = nil
      retained.food?.carbs = nil
      retained.food?.fat = nil
    }
    return retained
  }

  func changes(after date: Date, before end: Date, including other: [Date] = []) -> [Date] {
    Set((restedAt ?? []) + (food?.suggestions.map(\.date) ?? []) + other)
      .filter { $0 > date && $0 < end }.sorted()
  }

  private static let group = "group.party.lmfaole.progress"
  private static var file: URL {
    get throws {
      guard let container = FileManager.default.containerURL(
        forSecurityApplicationGroupIdentifier: group)
      else { throw CocoaError(.fileNoSuchFile) }
      return container.appending(path: "widget-data", directoryHint: .isDirectory)
        .appending(path: "snapshot.json")
    }
  }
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
