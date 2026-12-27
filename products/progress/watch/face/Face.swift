import SwiftUI
import WidgetKit

/// Training on the watch face. It says nothing about the day, so it has nothing to keep up to date.
@main struct Face: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "today", provider: Today()) { _ in
      Shortcut().containerBackground(.clear, for: .widget)
        .widgetURL(URL(string: "training:today"))
    }
    .configurationDisplayName("Today's session")
    .description("Opens the session for today.")
    .supportedFamilies([.accessoryCircular, .accessoryCorner, .accessoryInline])
  }
}
private struct Shortcut: View {
  @Environment(\.widgetFamily) private var family
  var body: some View {
    switch family {
    case .accessoryInline: Label("Training", systemImage: "dumbbell.fill")
    case .accessoryCorner: icon.font(.title2).widgetLabel("Training")
    default:
      ZStack {
        AccessoryWidgetBackground()
        icon.font(.title2)
      }
    }
  }
  private var icon: some View {
    Image(systemName: "dumbbell.fill").widgetAccentable().accessibilityLabel("Training")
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
