import Charts
import SwiftUI

/// What would help most now, and the way back to each of the last seven days.
struct WeekSection: View {
  var open: (Date) -> Void
  var body: some View {
    Section {
      AdviceRow()
      WeekDays(choose: open)
      NavigationLink("The whole week", value: Place.week)
    } header: {
      let log = Store.shared.log
      Head(
        "calendar", "The week",
        "\(log.sessionsInWeek(to: .now)) of \(log.plans.count) sessions")
    }
  }
}
/// Seven days, to choose one of. A dumbbell is under a day with a session.
private struct WeekDays: View {
  /// The last of them.
  var end = Calendar.current.startOfDay(for: .now)
  var chosen: Date?
  var choose: (Date) -> Void
  private let store = Store.shared
  @Environment(\.dynamicTypeSize) private var size
  var body: some View {
    let calendar = Calendar.current
    let days = (0..<7).reversed().compactMap {
      calendar.date(byAdding: .day, value: -$0, to: end)
    }
    let trained = Set(store.log.workouts.map { calendar.startOfDay(for: $0.began) })
    let row = HStack(spacing: 4) {
      ForEach(days, id: \.self) { cell($0, isTrained: trained.contains($0)) }
    }
    if size.isAccessibilitySize {
      // Seven columns have no room for letters this large.
      ScrollView(.horizontal) { row }.scrollIndicators(.hidden).defaultScrollAnchor(.trailing)
    } else {
      row
    }
  }
  private func cell(_ day: Date, isTrained: Bool) -> some View {
    let isChosen = day == chosen
    return Button {
      choose(day)
    } label: {
      VStack(spacing: 4) {
        Text(day, format: .dateTime.weekday(.narrow)).font(.sans(13, .caption))
        Text(day, format: .dateTime.day()).font(.sans(17, .body, bold: true)).monospacedDigit()
        Image(systemName: "dumbbell.fill").imageScale(.small).opacity(isTrained ? 1 : 0)
      }
      .foregroundStyle(isChosen ? Color.onBrand : .primary)
      .frame(maxWidth: .infinity, minHeight: 44)
      .padding(.vertical, 8).padding(.horizontal, size.isAccessibilitySize ? 12 : 0)
      .background(isChosen ? Color.brand : .clear, in: .rect(cornerRadius: 12))
      .contentShape(.rect)
    }
    .buttonStyle(.plain)
    .accessibilityLabel(isTrained ? "\(day.day), trained" : day.day)
    .accessibilityAddTraits(isChosen ? .isSelected : [])
  }
}

/// What the last seven days came to, and the way to each of them and to those before.
struct WeekPage: View {
  @State private var day: Date?
  private let store = Store.shared
  private let kitchen = Kitchen.shared
  var body: some View {
    let calendar = Calendar.current
    // The same seven days as the row on top.
    let first = calendar.date(byAdding: .day, value: -6, to: calendar.startOfDay(for: .now))!
    let sessions = store.log.workouts.count { $0.began >= first }
    List {
      Section {
        WeekDays { day = $0 }
      }.listRowBackground(Color.clear).listRowInsets(.horizontal, 0)
      Section {
        NavigationLink(value: Place.sessions) {
          LabeledContent {
            Text(sessions == 1 ? "1 session" : "\(sessions) sessions")
          } label: {
            Label("Training", systemImage: "dumbbell")
          }.monospacedDigit().labeledContentStyle(GreyValue())
        }
      }
      if Shown.food.isOn, kitchen.isOpen, !kitchen.isUnread { FoodWeek() }
      Section {
        NavigationLink {
          DaysPage()
        } label: {
          Label("Earlier days", systemImage: "calendar")
        }
      }
    }
    .labelStyle(.row).listSectionSpacing(22)
    .navigationTitle("The week").navigationBarTitleDisplayMode(.inline)
    .navigationDestination(item: $day) { DayPage(day: $0) }
  }
}
/// The food of the last seven days. A day that is not written down whole has no bar, as it is not known.
private struct FoodWeek: View {
  @Environment(\.dynamicTypeSize) private var size
  private let kitchen = Kitchen.shared
  var body: some View {
    let diary = kitchen.diary
    let days = diary.wholeDays(7, before: .now)
    let calendar = Calendar.current
    let today = calendar.startOfDay(for: .now)
    let first = calendar.date(byAdding: .day, value: -7, to: today)!
    let known = Set(days.map(\.date))
    let missing = (0..<7).map { calendar.date(byAdding: .day, value: $0, to: first)! }
      .filter { !known.contains($0) }
    if !diary.bites.isEmpty {
      Section {
        if Shown.calories.isOn, !days.isEmpty { chart(days, first) }
        if Shown.calories.isOn || Shown.nutrients.isOn, let average = diary.average(at: .now) {
          Facts {
            if Shown.calories.isOn {
              Fact(.topic(.food), Int(average.kcal.rounded()).formatted(), "kcal a day")
            }
            if Shown.nutrients.isOn {
              Fact(.symbol("fish.fill", .food), "\(Int(average.protein.rounded())) g", "Protein")
              if let fibre = average.fibre {
                let isLeast = Intake.fibre(in: diary.week(at: .now).bites).isLeast
                Fact(
                  .symbol("leaf.fill", .food),
                  "\(isLeast ? "At least " : "")\(Int(fibre.rounded())) g", "Fibre")
              }
            }
          }
          if Shown.nutrients.isOn {
            let lowest = diary.lowest(at: .now).map {
              $0.name.prefix(1).lowercased() + $0.name.dropFirst()
            }
            let week = diary.week(at: .now)
            NavigationLink {
              NutrientsPage(name: "A day this week", bites: week.bites, days: week.days)
            } label: {
              Label {
                VStack(alignment: .leading, spacing: 1) {
                  Text("All nutrients")
                  if !lowest.isEmpty {
                    Text("Lowest: \(lowest.formatted(.list(type: .and)))")
                      .font(.sans(15, .subheadline)).foregroundStyle(.secondary)
                  }
                }
              } icon: {
                Image(systemName: "list.bullet")
              }
            }
          }
        }
      } header: {
        let note = missing.isEmpty ? nil : "\(known.count) of 7 days known"
        let label =
          if let note, missing.count == 1 {
            "Food, \(note), no complete data for \(missing[0].formatted(.dateTime.weekday(.wide)))"
          } else if let note { "Food, \(note)" } else { "Food" }
        Head("fork.knife", "Food", note)
          .accessibilityElement(children: .ignore).accessibilityLabel(label)
      }.listRowSeparator(.hidden)
    }
  }
  private func chart(_ days: [(date: Date, eaten: Nutrients)], _ first: Date) -> some View {
    let diary = kitchen.diary
    let calendar = Calendar.current
    let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: .now))!
    let hasToday = !diary.eaten(on: .now).isEmpty
    let today = diary.total(on: .now).kcal
    return VStack(alignment: .leading) {
      if let kcal = kitchen.targets?.kcal {
        Text("Target today: \(kcal.formatted()) kcal")
          .font(.sans(13, .caption)).foregroundStyle(.secondary)
      }
      if !hasToday {
        Text("Nothing logged today").font(.sans(13, .caption)).foregroundStyle(.secondary)
      } else if today.rounded() < 1 {
        Text("No calories logged today").font(.sans(13, .caption)).foregroundStyle(.secondary)
      }
      Chart {
        ForEach(days, id: \.date) { day in
          BarMark(
            x: .value("Day", day.date, unit: .day), y: .value("Eaten", day.eaten.kcal), width: 22
          ).foregroundStyle(Color.secondary.opacity(0.6)).cornerRadius(5)
        }
        if hasToday, today.rounded() >= 1 {
          BarMark(
            x: .value("Day", Date.now, unit: .day),
            y: .value("Eaten", today), width: 22
          ).foregroundStyle(Color.food).cornerRadius(5)
            .accessibilityLabel("Today so far")
            .accessibilityValue("\(Int(today.rounded())) kcal")
        }
        if let kcal = kitchen.targets?.kcal {
          RuleMark(y: .value("Target", kcal)).foregroundStyle(.primary)
            .lineStyle(.init(lineWidth: 1.5, dash: [3, 4]))
        }
      }
      .accessibilityLabel("Energy, kcal a day")
      .dynamicTypeSize(...DynamicTypeSize.accessibility2)
      .chartXScale(domain: first...tomorrow)
      .chartYAxis {
        if !size.isAccessibilitySize {
          AxisMarks(values: .automatic(desiredCount: 3)) {
            AxisValueLabel().font(.sans(12, .caption)).foregroundStyle(Color.grey)
          }
        }
      }
      .chartXAxis {
        AxisMarks(values: .stride(by: .day)) { tick in
          if let date = tick.as(Date.self) {
            AxisValueLabel(centered: true) {
              Text(date, format: .dateTime.weekday(.narrow))
                .font(.sans(12, .caption))
                .fontWeight(Calendar.current.isDateInToday(date) ? .semibold : .regular)
                .foregroundStyle(Color.grey)
            }
          }
        }
      }.frame(height: 150)
    }
  }
}

/// Everything that is known about one day: the training, the night, the steps and the food.
struct DayPage: View {
  @State private var day: Date
  /// The days on top stay where they are while one of them is chosen.
  private let end: Date
  private let store = Store.shared
  private let kitchen = Kitchen.shared
  init(day: Date) {
    let calendar = Calendar.current
    let today = calendar.startOfDay(for: .now)
    let isRecent = calendar.dateComponents([.day], from: day, to: today).day.map { $0 < 7 } ?? true
    end = isRecent ? today : calendar.date(byAdding: .day, value: 3, to: day) ?? day
    _day = State(initialValue: day)
  }
  var body: some View {
    let calendar = Calendar.current
    let sessions = store.log.workouts.filter { calendar.isDate($0.began, inSameDayAs: day) }
    List {
      Section {
        WeekDays(end: end, chosen: day) { day = $0 }
      }.listRowBackground(Color.clear).listRowInsets(.horizontal, 0)
      facts
      Section {
        ForEach(sessions, id: \.id) { workout in
          NavigationLink {
            SessionPage(id: workout.id)
          } label: {
            LabeledContent {
              Text(workout.sets == 1 ? "1 set" : "\(workout.sets) sets")
            } label: {
              Text(workout.name)
            }.monospacedDigit().labeledContentStyle(GreyValue())
          }
        }
        if sessions.isEmpty { Text("No session").foregroundStyle(.secondary) }
      } header: {
        Head("dumbbell.fill", "Training")
      }
      if Shown.food.isOn, kitchen.isOpen, !kitchen.isUnread {
        // What was removed on one day is not offered back on another.
        DayFood(day: day).id(day)
      }
    }
    .labelStyle(.row).listSectionSpacing(22)
    .navigationTitle(day.day).navigationBarTitleDisplayMode(.inline)
  }
  @ViewBuilder private var facts: some View {
    let calendar = Calendar.current
    let body = kitchen.body
    let slept = Shown.recovery.isOn ? value(body.sleep) : nil
    let steps = value(body.steps)
    let cardio = body.cardio.efforts.filter { calendar.isDate($0.at, inSameDayAs: day) }
      .reduce(0) { $0 + $1.minutes }
    let weighing =
      Shown.weight.isOn
      ? kitchen.diary.weighings.last { calendar.isDate($0.at, inSameDayAs: day) } : nil
    if slept != nil || steps != nil || cardio >= 1 || weighing != nil {
      Section {
        Facts {
          if let slept { Fact(.topic(.sleep), slept.hours, "Slept") }
          if let steps {
            Fact(.symbol("figure.walk", .brand), Int(steps).formatted(), "Steps")
          }
          if cardio >= 1 { Fact(.topic(.heart), "\(Int(cardio)) min", "Cardio") }
          if let weighing { Fact(.topic(.weight), "\(weighing.kg.weight) kg", "Weight") }
        }.padding(.vertical, 4)
      }
    }
  }
  private func value(_ vital: Vital) -> Double? {
    vital.days.last { Calendar.current.isDate($0.date, inSameDayAs: day) }?.value
  }
}
