import AppIntents
import os
import SwiftUI
import WidgetKit

@main struct StabelWidgets: WidgetBundle {
  var body: some Widget {
    TrainingWidget()
    WeekWidget()
    FoodWidget()
    RecoveryWidget()
    StartWorkoutControl()
    WorkoutLive()
  }
}

private struct StartWorkoutControl: ControlWidget {
  var body: some ControlWidgetConfiguration {
    StaticControlConfiguration(kind: "ojb.stabel.start-workout") {
      ControlWidgetButton(action: OpenWorkout()) {
        Label("Start Session", systemImage: "figure.strengthtraining.traditional")
      }
    }
    .displayName("Start Session")
    .description("Start or open the current session.")
  }
}

nonisolated private struct TrainingEntry: TimelineEntry {
  var date: Date
  var data: WidgetData?
  var isLocked = false

  var isNight: Bool { WidgetData.isNight(at: date) }
  func missing(_ text: String) -> String { isLocked ? "Unlock iPhone to update." : text }
}

nonisolated private struct TrainingProvider: TimelineProvider {
  private let logger = Logger(subsystem: "ojb.stabel.widgets", category: "snapshot")

  func placeholder(in context: Context) -> TrainingEntry {
    TrainingEntry(date: .now, data: .example)
  }

  func getSnapshot(in context: Context, completion: @escaping (TrainingEntry) -> Void) {
    completion(context.isPreview ? TrainingEntry(date: .now, data: .example) : entry(read(), at: .now))
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<TrainingEntry>) -> Void) {
    let copy = read()
    let now = Date.now
    let end = WidgetData.timeline(from: now)
    let nights = WidgetData.nights(after: now, before: end)
    let dates = copy.data?.changes(after: now, before: end, including: nights) ?? nights
    completion(Timeline(
      entries: ([now] + dates).map { entry(copy, at: $0) },
      policy: .after(copy.nextRead(after: now))))
  }

  private func entry(_ copy: WidgetCopy, at date: Date) -> TrainingEntry {
    TrainingEntry(date: date, data: copy.data?.carried(to: date), isLocked: copy.isLocked)
  }

  private func read() -> WidgetCopy {
    do {
      return try .read()
    } catch {
      logger.error("Could not read the training snapshot: \(error.localizedDescription)")
      return WidgetCopy()
    }
  }
}

private struct TrainingWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "training", provider: TrainingProvider()) { entry in
      Group {
        if entry.isNight, entry.data?.active != true {
          NightView(
            line: "The weights are resting too.",
            detail: entry.data?.training.map { "Next session: \($0.name)" })
        } else {
          training(entry)
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
      .containerBackground(.background, for: .widget)
      .widgetURL(WidgetLink.session.url)
    }
    .configurationDisplayName("Training")
    .description("The next session or current set.")
    .supportedFamilies([.systemSmall, .systemMedium])
  }

  private func training(_ entry: TrainingEntry) -> some View {
    let isOn = entry.data?.active == true
    return Pictured(
      title: isOn ? "Training" : "Next session", symbol: "dumbbell", colour: .brandText,
      picture: entry.data?.training?.picture
    ) {
      if let training = entry.data?.training {
        if isOn, let exercise = training.exercise {
          Main(exercise)
          if let set = training.set { Text(set).privacySensitive() }
        } else {
          Main(training.name)
          if let exercise = training.exercise { Text("First: \(exercise)") }
        }
      } else {
        Text(entry.missing("Open Stabel to update training."))
      }
    } more: {
      if isOn, let training = entry.data?.training, training.exercise != nil {
        Text(training.name).foregroundStyle(.secondary).lineLimit(1)
      }
    } note: {
      if let data = entry.data, data.training != nil {
        HStack(spacing: 4) {
          Text("Updated")
          Text(data.updated, format: .dateTime.day().month().hour().minute())
        }.font(.caption).foregroundStyle(.secondary)
      }
    }
  }
}

private struct RecoveryWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "recovery", provider: TrainingProvider()) { entry in
      Group {
        if entry.isNight, entry.data?.recoveryHidden != true {
          let tonight = entry.data?.recoveryTonight(at: entry.date)
          NightView(
            line: tonight ?? "Rest is part of training.",
            detail: tonight == nil ? nil : "An estimate from logged sets.")
        } else {
          recovery(entry)
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
      .containerBackground(.background, for: .widget)
      .widgetURL(WidgetLink.recovery.url)
    }
    .configurationDisplayName("Recovery")
    .description("Muscle rest estimated from training.")
    .supportedFamilies([.systemSmall, .systemMedium])
  }

  private func recovery(_ entry: TrainingEntry) -> some View {
    let resting = entry.data?.resting(at: entry.date) ?? []
    return Group {
      if entry.data?.recoveryHidden == true {
        Named()
      } else {
        Pictured(
          title: "Recovery", symbol: "bed.double", colour: .recovery,
          picture: resting.first.map { WidgetPicture.muscle($0.muscle) }
        ) {
          if let first = resting.first {
            Main(first.line)
            Text(first.ready(at: entry.date))
          } else if entry.data?.muscles != nil {
            Main("All muscles are rested")
          } else if entry.data == nil || entry.data?.restedAt != nil {
            Text(entry.missing("Recovery unavailable. Open Stabel to update."))
          } else {
            Text("No training recorded. Open Stabel to start.")
          }
        } more: {
          if resting.count > 1 {
            Text("\(resting.count - 1) more resting").foregroundStyle(.secondary)
          }
        } note: {
          if entry.data?.muscles != nil {
            Text("An estimate from logged sets.").font(.caption).foregroundStyle(.secondary)
          }
        }
        .privacySensitive(!resting.isEmpty)
      }
    }
  }
}

/// The one line a widget is there to say.
private struct Main: View {
  var text: String
  init(_ text: String) { self.text = text }
  var body: some View {
    Text(text).font(.title3).fontWeight(.semibold).lineLimit(2).minimumScaleFactor(0.7)
  }
}

/// What is turned off is not named, so a widget for it shows only whose it is.
private struct Named: View {
  var body: some View {
    HStack {
      Logo().fill(Color.brand).frame(width: 24, height: 24).accessibilityHidden(true)
      Text("Stabel")
    }
  }
}

private struct FoodWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "food", provider: TrainingProvider()) { entry in
      Group {
        if entry.isNight, entry.data?.foodHidden != true,
          entry.data?.food?.isQuiet(at: entry.date) != false
        {
          NightView(
            line: "The kitchen is quiet.",
            detail: entry.data?.mealInTheMorning(after: entry.date).map { "In the morning: \($0)" }
          )
          .privacySensitive()
        } else {
          food(entry)
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
      .containerBackground(.background, for: .widget)
      .widgetURL(WidgetLink.food.url)
    }
    .configurationDisplayName("Food")
    .description("Food logged on this iPhone and a usual meal.")
    .supportedFamilies([.systemSmall, .systemMedium])
  }

  private func food(_ entry: TrainingEntry) -> some View {
    VStack(alignment: .leading) {
      if entry.data?.foodHidden != true { AreaLabel("Food", "fork.knife", .food) }
      if entry.data == nil {
        Text(entry.missing("Food unavailable. Open Stabel to update."))
      } else if entry.data?.foodHidden == true {
        Named()
      } else if let food = entry.data?.food {
        ViewThatFits(in: .vertical) {
          details(food, at: entry.date, full: true)
          details(food, at: entry.date, full: false)
        }
        .privacySensitive()
      } else {
        Text("Food unavailable. Open Stabel to update.")
      }
    }
  }

  private func details(_ food: WidgetData.Food, at date: Date, full: Bool) -> some View {
    VStack(alignment: .leading) {
      if let kcal = food.kcal, full || food.suggestion(at: date) == nil {
        Text("\(kcal.formatted(.number.precision(.fractionLength(0)))) kcal eaten")
      }
      if full, let protein = food.protein, let carbs = food.carbs, let fat = food.fat {
        Text(
          "\(protein.formatted(.number.precision(.fractionLength(0)))) g protein, "
            + "\(carbs.formatted(.number.precision(.fractionLength(0)))) g carbs, "
            + "\(fat.formatted(.number.precision(.fractionLength(0)))) g fat"
        )
      }
      if let suggestion = food.suggestion(at: date) {
        Text("Eat next: \(suggestion)").lineLimit(full ? nil : 2)
      } else if food.kcal == nil && (!full || food.protein == nil) {
        Text(food.loggedToday ? "Food logged today" : "No food available. Open Stabel to log food.")
      }
      Text("Logged on this iPhone").font(.caption).foregroundStyle(.secondary)
    }
  }
}

private struct WeekWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "week", provider: TrainingProvider()) { entry in
      VStack(alignment: .leading) {
        Label("7 days", systemImage: "calendar").font(.headline)
        if let data = entry.data {
          WeekRow(title: "Training", days: data.days) { $0.trained ? true : nil }
          if !data.foodHidden {
            WeekRow(title: "Food logged on this iPhone", days: data.days) { $0.foodLogged }
              .privacySensitive()
          }
        } else if entry.isNight {
          NightView(line: "Rest is part of the week.")
        } else {
          Text(entry.missing("7 days unavailable. Open Stabel to update."))
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
      .containerBackground(.background, for: .widget)
      .widgetURL(WidgetLink.training.url)
    }
    .configurationDisplayName("7 days")
    .description("Training and food logged over the last seven days.")
    .supportedFamilies([.systemMedium, .systemLarge])
  }
}

private struct WeekRow: View {
  var title: String
  var days: [WidgetData.Day]
  var logged: (WidgetData.Day) -> Bool?

  var body: some View {
    VStack(alignment: .leading) {
      Text(title).font(.caption)
      HStack {
        ForEach(days, id: \.date) { day in
          VStack {
            Text(day.date, format: .dateTime.weekday(.narrow))
            Image(systemName: logged(day) == true ? "checkmark.circle.fill" : "minus")
          }
          .frame(maxWidth: .infinity)
          .accessibilityElement(children: .ignore)
          .accessibilityLabel(
            "\(day.date.formatted(.dateTime.weekday(.wide))), \(logged(day) == true ? "Logged" : "Unknown")")
        }
      }
    }
  }
}
