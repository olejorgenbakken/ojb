import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

struct WorkoutLive: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: WorkoutActivity.self) { context in
      Group {
        if context.isOld {
          Text("Training may be out of date. Open Stabel to update.")
        } else {
          // Beside each other when there is room, since the Lock Screen cuts what is too tall.
          ViewThatFits(in: .horizontal) {
            HStack(spacing: 14) {
              NowSet(context: context)
              Spacer(minLength: 0)
              NextButton(context: context)
            }
            VStack(alignment: .leading) {
              NowSet(context: context)
              NextButton(context: context)
            }
          }
        }
      }
      .padding(14)
      .frame(maxWidth: .infinity, alignment: .leading)
      .widgetURL(WidgetLink.session.url)
    } dynamicIsland: { context in
      DynamicIsland {
        DynamicIslandExpandedRegion(.leading) {
          if context.isOld {
            Label("Out of date", systemImage: "exclamationmark.triangle")
          } else {
            Text(context.state.exercise)
          }
        }
        DynamicIslandExpandedRegion(.trailing) { RestTime(rest: context.rest) }
        DynamicIslandExpandedRegion(.bottom) {
          if context.isOld {
            Text("Open Stabel to update.")
          } else {
            HStack {
              Text("Next set")
              Text(context.state.set).privacySensitive()
              Spacer(minLength: 8)
              NextButton(context: context)
            }
          }
        }
      } compactLeading: {
        Mark(isOld: context.isOld)
      } compactTrailing: {
        RestTime(rest: context.rest)
      } minimal: {
        if context.isOld {
          Mark(isOld: true)
        } else if let rest = context.rest {
          Text(timerInterval: rest, countsDown: true)
            .monospacedDigit().multilineTextAlignment(.center).minimumScaleFactor(0.5)
            .foregroundStyle(Color.brand).accessibilityLabel("Rest remaining")
        } else if let number = context.state.number {
          Text(number, format: .number).foregroundStyle(Color.brand)
            .accessibilityLabel("Set \(number)")
        } else {
          Mark(isOld: false)
        }
      }
      .keylineTint(.brand)
      .widgetURL(WidgetLink.session.url)
    }
  }
}

nonisolated extension ActivityViewContext<WorkoutActivity> {
  /// It is stale when the rest is over too, and what it says is then still right.
  fileprivate var isOld: Bool { isStale && state.restUntil == nil }
  /// The rest that is going on.
  fileprivate var rest: ClosedRange<Date>? {
    guard !isStale, let from = state.restFrom, let until = state.restUntil, from < until else {
      return nil
    }
    return from...until
  }
}

private struct NowSet: View {
  var context: ActivityViewContext<WorkoutActivity>

  var body: some View {
    VStack(alignment: .leading) {
      Text(context.state.exercise).font(.headline)
      HStack {
        Text("Next set")
        Text(context.state.set).privacySensitive()
      }
      RestTime(rest: context.rest)
    }
  }
}

/// The one thing to do now. It names the set it is for, so an old one does nothing.
private struct NextButton: View {
  var context: ActivityViewContext<WorkoutActivity>

  var body: some View {
    if let key = context.state.key {
      let skips = context.rest != nil
      Button(intent: SetAction(key: key, skips: skips)) {
        Label(skips ? "Skip rest" : "Done", systemImage: skips ? "forward.fill" : "checkmark")
          .fontWeight(.medium).foregroundStyle(Color.onBrand)
      }
      .buttonStyle(.borderedProminent).tint(.brand).fixedSize()
    }
  }
}

private struct Mark: View {
  var isOld: Bool

  var body: some View {
    if isOld {
      Image(systemName: "exclamationmark.triangle").accessibilityLabel("Training out of date")
    } else {
      Logo().fill(Color.brand).aspectRatio(1, contentMode: .fit).padding(2)
        .accessibilityElement().accessibilityLabel("Training")
    }
  }
}

private struct RestTime: View {
  var rest: ClosedRange<Date>?
  @Environment(\.isDynamicIslandLimitedInWidth) private var isLimited

  var body: some View {
    if !isLimited, let rest {
      Text(timerInterval: rest, countsDown: true)
        .monospacedDigit().accessibilityLabel("Rest remaining")
    }
  }
}
