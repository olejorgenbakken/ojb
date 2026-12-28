import SwiftUI
import WidgetKit
import os

@main struct Face: WidgetBundle {
  var body: some Widget {
    TrainingShortcut()
    WorkoutWidget()
    RecoveryWidget()
  }
}

private struct TrainingShortcut: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "today", provider: Today()) { _ in
      Shortcut().containerBackground(.clear, for: .widget)
        .widgetURL(URL(string: "training:today"))
    }
    .configurationDisplayName("Stabel")
    .description("Opens Stabel.")
    .supportedFamilies([.accessoryCircular, .accessoryCorner, .accessoryInline, .accessoryRectangular])
  }
}
private struct Shortcut: View {
  @Environment(\.widgetFamily) private var family
  var body: some View {
    switch family {
    case .accessoryInline: Text("Stabel")
    case .accessoryRectangular:
      HStack {
        mark.frame(width: 28, height: 28)
        Text("Stabel")
      }.accessibilityElement(children: .ignore).accessibilityLabel("Stabel")
    case .accessoryCorner: mark.padding(6).widgetLabel("Stabel")
    default:
      ZStack {
        AccessoryWidgetBackground()
        mark.padding(11)
      }
    }
  }
  private var mark: some View {
    Logo().fill(Color.brand).widgetAccentable().accessibilityElement().accessibilityLabel("Stabel")
  }
}
nonisolated private struct Today: TimelineProvider {
  struct Entry: TimelineEntry { let date: Date }
  func placeholder(in context: Context) -> Entry { Entry(date: .now) }
  func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
    completion(Entry(date: .now))
  }
  func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
    completion(Timeline(entries: [Entry(date: .now)], policy: .never))
  }
}

private struct WorkoutWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "watch-training", provider: WorkoutTimeline()) { entry in
      WorkoutFace(entry: entry)
        .privacySensitive()
        .containerBackground(.clear, for: .widget)
        .widgetURL(URL(string: "training:today"))
    }
    .configurationDisplayName("Training")
    .description("The next session or current set.")
    .supportedFamilies([.accessoryCircular, .accessoryCorner, .accessoryInline, .accessoryRectangular])
  }
}

private struct WorkoutFace: View {
  let entry: WorkoutTimeline.Entry
  @Environment(\.widgetFamily) private var family

  private var training: WidgetData.Training? { entry.data?.training }
  private var text: String {
    guard let data = entry.data else { return "Training read failed" }
    guard let training = data.training else { return "Open Stabel to plan training" }
    return [training.set, training.exercise ?? training.name].compactMap { $0 }
      .joined(separator: " ")
  }

  var body: some View {
    switch family {
    case .accessoryCorner:
      Image(systemName: "dumbbell").widgetLabel { Text(text) }
    case .accessoryInline:
      Text(training?.set ?? training?.name ?? text)
        .accessibilityLabel("Training, \(text)")
    case .accessoryRectangular:
      VStack(alignment: .leading) {
        if let training {
          Text(training.exercise ?? training.name)
          if let set = training.set { Text(set) }
        } else {
          Text("Training")
          Text(entry.data == nil ? "Read failed" : "Open Stabel to plan training")
        }
      }
    default:
      ZStack {
        AccessoryWidgetBackground()
        VStack {
          Image(systemName: "dumbbell")
          Text(training?.set ?? training?.name ?? (entry.data == nil ? "Read failed" : "Training"))
            .lineLimit(1).minimumScaleFactor(0.5)
        }
      }
      .accessibilityElement(children: .ignore)
      .accessibilityLabel("Training, \(text)")
    }
  }
}

nonisolated private struct WorkoutTimeline: TimelineProvider {
  struct Entry: TimelineEntry {
    let date: Date
    let data: WidgetData?
  }
  private let logger = Logger(subsystem: "ojb.stabel", category: "watch-training")

  func placeholder(in context: Context) -> Entry { Entry(date: .now, data: .example) }

  func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
    completion(context.isPreview ? placeholder(in: context) : entry())
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
    let current = entry()
    let calendar = Calendar.current
    let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: current.date))
    let later = tomorrow.map { Entry(date: $0, data: current.data?.carried(to: $0)) }
    completion(Timeline(entries: [current] + [later].compactMap { $0 }, policy: .never))
  }

  private func entry() -> Entry {
    do {
      let now = Date.now
      return Entry(date: now, data: try WidgetData.read().carried(to: now))
    } catch {
      logger.error("Could not read the training snapshot: \(error.localizedDescription)")
      return Entry(date: .now, data: nil)
    }
  }
}

private struct RecoveryWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "muscle-recovery", provider: RecoveryTimeline()) { entry in
      RecoveryFace(entry: entry)
        .privacySensitive()
        .containerBackground(.clear, for: .widget)
        .widgetURL(URL(string: "training://recovery"))
    }
    .configurationDisplayName("Recovery")
    .description("Muscle recovery estimated from logged sets.")
    .supportedFamilies([.accessoryCircular, .accessoryCorner, .accessoryInline, .accessoryRectangular])
  }
}

private struct RecoveryFace: View {
  let entry: RecoveryTimeline.Entry
  @Environment(\.widgetFamily) private var family

  private var text: String {
    guard let data = entry.data else { return "Recovery read failed" }
    guard let count = data.recovering(at: entry.date) else { return "No training logged" }
    return count == 0 ? "Muscles rested" : "\(count) recovering"
  }

  var body: some View {
    // What is turned off is not named.
    if entry.data?.hidden == true { Shortcut() } else { recovery }
  }
  @ViewBuilder private var recovery: some View {
    switch family {
    case .accessoryCorner:
      Image(systemName: "figure")
        .widgetLabel { Text(text) }
    case .accessoryInline:
      Label(text, systemImage: "figure")
    case .accessoryRectangular:
      VStack(alignment: .leading) {
        Label("Recovery", systemImage: "figure")
        Text(text)
      }
    default:
      ZStack {
        AccessoryWidgetBackground()
        VStack {
          Image(systemName: "figure")
          if entry.data == nil {
            Text("Read failed").minimumScaleFactor(0.5)
          } else if let count = entry.data?.recovering(at: entry.date) {
            Text(count, format: .number)
          } else {
            Text("No training").minimumScaleFactor(0.5)
          }
        }
      }
      .accessibilityElement(children: .ignore)
      .accessibilityLabel("Recovery, \(text)")
    }
  }
}

nonisolated private struct RecoveryTimeline: TimelineProvider {
  struct Entry: TimelineEntry {
    let date: Date
    let data: WatchRecovery?
  }
  private let logger = Logger(subsystem: "ojb.stabel", category: "watch-recovery")

  func placeholder(in context: Context) -> Entry {
    Entry(date: .now, data: WatchRecovery(hidden: false, restedAt: [.now.addingTimeInterval(3600)]))
  }

  func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
    completion(context.isPreview ? placeholder(in: context) : entry())
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
    let current = entry()
    let changes = (current.data?.changes(after: current.date) ?? []).map {
      Entry(date: $0, data: current.data)
    }
    completion(Timeline(entries: [current] + changes, policy: .never))
  }

  private func entry() -> Entry {
    do {
      return Entry(date: .now, data: try WatchRecovery.read())
    } catch {
      logger.error("Could not read the recovery snapshot: \(error.localizedDescription)")
      return Entry(date: .now, data: nil)
    }
  }
}
