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
        Image(systemName: context.isStale ? "exclamationmark.triangle" : "dumbbell")
          .accessibilityLabel(context.isStale ? "Training out of date" : "Training")
      } compactTrailing: {
        if !context.isStale { RestTime(state: context.state) }
      } minimal: {
        Image(systemName: context.isStale ? "exclamationmark.triangle" : "dumbbell")
          .accessibilityLabel(context.isStale ? "Training out of date" : "Training")
      }
    }
  }
}

private struct RestTime: View {
  var state: WorkoutActivity.ContentState
  @Environment(\.isDynamicIslandLimitedInWidth) private var isLimited

  var body: some View {
    if !isLimited, let from = state.restFrom, let until = state.restUntil, from < until {
      Text(timerInterval: from...until, countsDown: true)
        .monospacedDigit().accessibilityLabel("Rest remaining")
    }
  }
}
