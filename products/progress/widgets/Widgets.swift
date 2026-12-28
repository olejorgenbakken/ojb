import AppIntents
import os
import SwiftUI
import WidgetKit

@main struct ProgressWidgets: WidgetBundle {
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
    StaticControlConfiguration(kind: "party.lmfaole.progress.start-workout") {
      ControlWidgetButton(action: OpenWorkout()) {
        Label("Start Workout", systemImage: "figure.strengthtraining.traditional")
      }
    }
    .displayName("Start Workout")
    .description("Start or open the current session.")
  }
}

private struct TrainingEntry: TimelineEntry {
  var date: Date
  var data: WidgetData?
}

private struct TrainingProvider: TimelineProvider {
  private let logger = Logger(subsystem: "party.lmfaole.progress.widgets", category: "snapshot")

  func placeholder(in context: Context) -> TrainingEntry {
    TrainingEntry(date: .now, data: .example)
  }

  func getSnapshot(in context: Context, completion: @escaping (TrainingEntry) -> Void) {
    completion(context.isPreview ? TrainingEntry(date: .now, data: .example) : entry())
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<TrainingEntry>) -> Void) {
    let first = entry()
    let calendar = Calendar.current
    guard let tomorrow = calendar.date(
      byAdding: .day, value: 1, to: calendar.startOfDay(for: first.date))
    else {
      logger.error("Could not calculate the next day for the widget timeline.")
      completion(Timeline(entries: [first], policy: .after(first.date.addingTimeInterval(3600))))
      return
    }
    let dates = first.data?.changes(after: first.date, before: tomorrow) ?? []
    let entries = [first] + dates.map { TrainingEntry(date: $0, data: first.data) }
      + [TrainingEntry(date: tomorrow, data: nil)]
    completion(Timeline(entries: entries, policy: .after(tomorrow)))
  }

  private func entry() -> TrainingEntry {
    do {
      let data = try WidgetData.read()
      let now = Date.now
      guard data.isCurrent(at: now) else {
        return TrainingEntry(date: now, data: nil)
      }
      return TrainingEntry(date: now, data: data)
    } catch {
      logger.error("Could not read the training snapshot: \(error.localizedDescription)")
      return TrainingEntry(date: .now, data: nil)
    }
  }
}

private struct TrainingWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "training", provider: TrainingProvider()) { entry in
      VStack(alignment: .leading) {
        Label(entry.data?.active == true ? "Training" : "Next session", systemImage: "dumbbell")
          .font(.headline)
        if let data = entry.data, let training = data.training {
          Text(training.name)
          if let exercise = training.exercise { Text(exercise) }
          if let set = training.set { Text(set).privacySensitive() }
          HStack(spacing: 4) {
            Text("Updated")
            Text(data.updated, format: .dateTime.day().month().hour().minute())
          }.font(.caption).foregroundStyle(.secondary)
        } else {
          Text("Open Stabel to update training.")
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
      .containerBackground(.background, for: .widget)
    }
    .configurationDisplayName("Training")
    .description("The next session or current set.")
    .supportedFamilies([.systemSmall, .systemMedium])
  }
}

private struct RecoveryWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "recovery", provider: TrainingProvider()) { entry in
      VStack(alignment: .leading) {
        Label("Recovery", systemImage: "figure").font(.headline)
        if entry.data == nil {
          Text("Recovery unavailable. Open Stabel to update.")
        } else if entry.data?.recoveryHidden == true {
          Text("Recovery is hidden. Open Stabel to change Shown.")
        } else if let restedAt = entry.data?.restedAt {
          let recovering = restedAt.count { $0 > entry.date }
          Text(
            recovering == 0 ? "All muscles rested" :
              "\(recovering) \(recovering == 1 ? "muscle" : "muscles") recovering"
          )
          Text("An estimate from logged sets.").font(.caption).foregroundStyle(.secondary)
        } else {
          Text("No training recorded. Open Stabel to start.")
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
      .containerBackground(.background, for: .widget)
    }
    .configurationDisplayName("Recovery")
    .description("Muscle rest estimated from training.")
    .supportedFamilies([.systemSmall, .systemMedium])
  }
}

private struct FoodWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "food", provider: TrainingProvider()) { entry in
      VStack(alignment: .leading) {
        Label("Food", systemImage: "fork.knife").font(.headline)
        if entry.data == nil {
          Text("Food unavailable. Open Stabel to update.")
        } else if entry.data?.foodHidden == true {
          Text("Food is hidden. Open Stabel to change Shown.")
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
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
      .containerBackground(.background, for: .widget)
    }
    .configurationDisplayName("Food")
    .description("Food logged on this iPhone and a usual meal.")
    .supportedFamilies([.systemSmall, .systemMedium])
  }

  private func details(_ food: WidgetData.Food, at date: Date, full: Bool) -> some View {
    VStack(alignment: .leading) {
      if let kcal = food.kcal, full || food.suggestion(at: date) == nil {
        Text("\(kcal.formatted(.number.precision(.fractionLength(0)))) kcal")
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
        } else {
          Text("7 days unavailable. Open Stabel to update.")
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
      .containerBackground(.background, for: .widget)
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
