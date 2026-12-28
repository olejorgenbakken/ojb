import SwiftUI
import WidgetKit

/// Training on the watch face. It says nothing about the day, so it has nothing to keep up to date.
@main struct Face: Widget {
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
