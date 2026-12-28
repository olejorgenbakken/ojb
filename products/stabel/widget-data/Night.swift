import Foundation

#if canImport(SwiftUI)
  import SwiftUI
#endif

/// What a widget reads from the shared copy, and whether iPhone was locked.
nonisolated struct WidgetCopy: Sendable {
  var data: WidgetData?
  var isLocked = false

  static func read() throws -> Self {
    do {
      return Self(data: try WidgetData.read())
    } catch let error as CocoaError where error.code == .fileReadNoPermission {
      return Self(isLocked: true)
    }
  }

  /// The night has its own content, so a locked iPhone is left alone until morning.
  func nextRead(after date: Date, calendar: Calendar = .current) -> Date {
    guard isLocked else { return WidgetData.timeline(from: date, calendar: calendar) }
    if WidgetData.isNight(at: date, calendar: calendar),
      let morning = WidgetData.morning(after: date, calendar: calendar)
    {
      return morning
    }
    return date.addingTimeInterval(30 * 60)
  }
}

nonisolated extension WidgetData {
  /// How the muscles will be in the morning. Nil when recovery is hidden or nothing is trained.
  func recoveryTonight(at date: Date, calendar: Calendar = .current) -> String? {
    guard !recoveryHidden, let restedAt,
      let morning = Self.morning(after: date, calendar: calendar)
    else { return nil }
    let recovering = restedAt.count { $0 > date }
    guard recovering > 0 else { return "All muscles are rested." }
    let ready = rested(from: date, by: morning)
    guard ready > 0 else {
      return "\(recovering) \(recovering == 1 ? "muscle is" : "muscles are") recovering."
    }
    if ready == recovering { return "All muscles will be rested by morning." }
    return "\(ready) more \(ready == 1 ? "muscle" : "muscles") rested by morning."
  }

  func mealInTheMorning(after date: Date, calendar: Calendar = .current) -> String? {
    guard let morning = Self.morning(after: date, calendar: calendar) else { return nil }
    let noon = morning.addingTimeInterval(6 * 3600)
    return food?.suggestions.first { $0.name != nil && $0.date > date && $0.date < noon }?.name
  }
}

#if canImport(SwiftUI)
/// The heading of a widget. Only the icon has the colour of the area.
struct AreaLabel: View {
  var title: String, symbol: String, colour: Color
  init(_ title: String, _ symbol: String, _ colour: Color) {
    (self.title, self.symbol, self.colour) = (title, symbol, colour)
  }
  var body: some View {
    Label {
      Text(title)
    } icon: {
      Image(systemName: symbol).foregroundStyle(colour)
    }.font(.headline)
  }
}

/// Shown from midnight to six.
struct NightView: View {
  var line: String
  var detail: String?

  var body: some View {
    ViewThatFits(in: .vertical) {
      VStack(alignment: .leading) {
        Label("Good night", systemImage: "moon.stars").font(.headline)
        text
      }
      VStack(alignment: .leading) { text }
      Text(line).minimumScaleFactor(0.4)
    }
  }

  @ViewBuilder private var text: some View {
    Text(line)
    if let detail { Text(detail).font(.caption).foregroundStyle(.secondary) }
  }
}
#endif
