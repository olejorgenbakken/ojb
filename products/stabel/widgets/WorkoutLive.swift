import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

struct WorkoutLive: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: WorkoutActivity.self) { context in
      Card(context: context).widgetURL(WidgetLink.session.url)
    } dynamicIsland: { context in
      DynamicIsland {
        DynamicIslandExpandedRegion(.leading) {
          if context.isOld {
            Label("Out of date", systemImage: "exclamationmark.triangle")
          } else {
            Text(context.state.exercise).lineLimit(2).minimumScaleFactor(0.7)
          }
        }
        DynamicIslandExpandedRegion(.trailing) {
          if let rest = context.rest {
            RestTime(rest: rest).font(.title2).fontWeight(.semibold)
              .multilineTextAlignment(.trailing)
          }
        }
        DynamicIslandExpandedRegion(.bottom) {
          if context.isOld {
            Text("Open Stabel to update.")
          } else {
            HStack {
              VStack(alignment: .leading) {
                Text(context.rest == nil ? context.state.set : "Next: \(context.state.set)")
                  .privacySensitive()
                if let place = context.state.place {
                  Text(place).foregroundStyle(.secondary)
                }
              }.lineLimit(1)
              Spacer(minLength: 8)
              NextButton(context: context)
            }
          }
        }
      } compactLeading: {
        Mark(isOld: context.isOld)
      } compactTrailing: {
        Trailing(context: context)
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
    .supplementalActivityFamilies([.small])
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

/// On the Lock Screen, and smaller on Apple Watch and in CarPlay.
private struct Card: View {
  var context: ActivityViewContext<WorkoutActivity>
  @Environment(\.activityFamily) private var family

  var body: some View {
    if family == .small {
      Small(context: context)
    } else {
      Group {
        if context.isOld {
          Text("Training may be out of date. Open Stabel to update.")
        } else {
          // Beside each other when there is room, since the Lock Screen cuts what is too tall.
          ViewThatFits(in: .horizontal) {
            if let shot = Shot(context.state.picture, 72) {
              HStack(spacing: 14) {
                shot
                NowSet(context: context)
                NextButton(context: context, isShort: true)
              }
            }
            HStack(spacing: 14) {
              NowSet(context: context)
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
    }
  }
}

/// The rest is the largest while it lasts, and else what to lift.
private struct NowSet: View {
  var context: ActivityViewContext<WorkoutActivity>
  @Environment(\.dynamicTypeSize) private var size

  var body: some View {
    let state = context.state
    VStack(alignment: .leading, spacing: 2) {
      if let rest = context.rest {
        RestTime(rest: rest).font(.largeTitle).fontWeight(.semibold)
        // The largest text needs the room.
        if !size.isAccessibilitySize {
          ProgressView(timerInterval: rest, countsDown: true) {
            EmptyView()
          } currentValueLabel: {
            EmptyView()
          }.tint(.brandText).accessibilityHidden(true)
        }
        Text("Next: \(state.set)").privacySensitive().lineLimit(1)
        Text([state.place, state.exercise].compactMap(\.self).joined(separator: ", "))
          .foregroundStyle(.secondary).lineLimit(1)
      } else {
        Text(state.set).font(.title).fontWeight(.semibold).lineLimit(1).minimumScaleFactor(0.6)
          .privacySensitive()
        Text(state.exercise).font(.headline).lineLimit(2)
        if let place = state.place { Text(place).foregroundStyle(.secondary) }
      }
    }
    // A long name does not push the button or the picture away.
    .frame(minWidth: 130, idealWidth: 150, maxWidth: .infinity, alignment: .leading)
  }
}

/// It has no button, since a tap opens Stabel there.
private struct Small: View {
  var context: ActivityViewContext<WorkoutActivity>

  var body: some View {
    let state = context.state
    HStack(spacing: 8) {
      if context.isOld {
        Text("Training may be out of date.")
      } else {
        if let shot = Shot(state.picture, 44) { shot }
        VStack(alignment: .leading, spacing: 0) {
          Text(state.exercise).font(.headline).lineLimit(1)
          Text(state.set).lineLimit(1).privacySensitive()
          if let rest = context.rest {
            RestTime(rest: rest).font(.title2).fontWeight(.semibold)
          } else if let place = state.place {
            Text(place).foregroundStyle(.secondary).lineLimit(1)
          }
        }.minimumScaleFactor(0.7)
      }
      Spacer(minLength: 0)
    }
    .padding(8)
  }
}

/// The one thing to do now. It names the set it is for, so an old one does nothing.
private struct NextButton: View {
  var context: ActivityViewContext<WorkoutActivity>
  /// Only the icon, beside a picture.
  var isShort = false

  var body: some View {
    if let key = context.state.key {
      let skips = context.rest != nil
      let label = Label(
        skips ? "Skip rest" : "Done", systemImage: skips ? "forward.fill" : "checkmark"
      ).fontWeight(.medium).foregroundStyle(Color.onBrand)
      Button(intent: SetAction(key: key, skips: skips)) {
        if isShort { label.labelStyle(.iconOnly).frame(width: 28, height: 32) } else { label }
      }
      .buttonStyle(.borderedProminent).buttonBorderShape(isShort ? .circle : .automatic)
      .tint(.brand).fixedSize()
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
  var rest: ClosedRange<Date>

  var body: some View {
    Text(timerInterval: rest, countsDown: true)
      .monospacedDigit().lineLimit(1).minimumScaleFactor(0.6).accessibilityLabel("Rest remaining")
  }
}

/// Beside the camera: the rest, or else the set. A ring says it where there is no room for the time.
private struct Trailing: View {
  var context: ActivityViewContext<WorkoutActivity>
  @Environment(\.isDynamicIslandLimitedInWidth) private var isLimited

  var body: some View {
    Group {
      if let rest = context.rest {
        if isLimited {
          ProgressView(timerInterval: rest, countsDown: true) {
            EmptyView()
          } currentValueLabel: {
            EmptyView()
          }
          .progressViewStyle(.circular).tint(.brand).accessibilityLabel("Rest remaining")
        } else {
          // The time takes all the room there is unless it is told not to.
          RestTime(rest: rest).multilineTextAlignment(.trailing).frame(maxWidth: 44)
        }
      } else if !context.isOld, let number = context.state.number {
        let sets = context.state.sets.flatMap { number <= $0 ? "/\($0)" : nil } ?? ""
        Text("\(number)\(sets)").monospacedDigit().lineLimit(1)
          .accessibilityLabel(context.state.place ?? "")
      }
    }
    .foregroundStyle(Color.brand)
  }
}
