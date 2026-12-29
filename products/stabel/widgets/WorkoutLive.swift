import ActivityKit
import SwiftUI
import WidgetKit

struct WorkoutLive: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: WorkoutActivity.self) { context in
      VStack(alignment: .leading) {
        if context.isStale {
          Text("Training may be out of date. Open Stabel to update.")
        } else {
          Text(context.state.exercise).font(.headline)
          HStack {
            Text("Next set")
            Text(context.state.set).privacySensitive()
          }
          RestTime(state: context.state)
        }
      }
      .padding(14)
      .frame(maxWidth: .infinity, alignment: .leading)
      .widgetURL(WidgetLink.session.url)
    } dynamicIsland: { context in
      DynamicIsland {
        DynamicIslandExpandedRegion(.leading) {
          if context.isStale {
            Label("Out of date", systemImage: "exclamationmark.triangle")
          } else {
            Text(context.state.exercise)
          }
        }
        DynamicIslandExpandedRegion(.trailing) {
          if !context.isStale { RestTime(state: context.state) }
        }
        DynamicIslandExpandedRegion(.bottom) {
          if context.isStale {
            Text("Open Stabel to update.")
          } else {
            HStack {
              Text("Next set")
              Text(context.state.set).privacySensitive()
            }
          }
        }
      } compactLeading: {
        Mark(isStale: context.isStale)
      } compactTrailing: {
        if !context.isStale { RestTime(state: context.state) }
      } minimal: {
        if context.isStale {
          Mark(isStale: true)
        } else if let rest = context.state.rest {
          Text(timerInterval: rest, countsDown: true)
            .monospacedDigit().multilineTextAlignment(.center).minimumScaleFactor(0.5)
            .foregroundStyle(Color.brand).accessibilityLabel("Rest remaining")
        } else if let number = context.state.number {
          Text(number, format: .number).foregroundStyle(Color.brand)
            .accessibilityLabel("Set \(number)")
        } else {
          Mark(isStale: false)
        }
      }
      .keylineTint(.brand)
      .widgetURL(WidgetLink.session.url)
    }
  }
}

private struct Mark: View {
  var isStale: Bool

  var body: some View {
    if isStale {
      Image(systemName: "exclamationmark.triangle").accessibilityLabel("Training out of date")
    } else {
      Logo().fill(Color.brand).aspectRatio(1, contentMode: .fit).padding(2)
        .accessibilityElement().accessibilityLabel("Training")
    }
  }
}

extension WorkoutActivity.ContentState {
  fileprivate var rest: ClosedRange<Date>? {
    guard let restFrom, let restUntil, restFrom < restUntil else { return nil }
    return restFrom...restUntil
  }
}

private struct RestTime: View {
  var state: WorkoutActivity.ContentState
  @Environment(\.isDynamicIslandLimitedInWidth) private var isLimited

  var body: some View {
    if !isLimited, let rest = state.rest {
      Text(timerInterval: rest, countsDown: true)
        .monospacedDigit().accessibilityLabel("Rest remaining")
    }
  }
}
