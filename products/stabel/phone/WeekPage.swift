import SwiftUI

/// What would help most now, and the way back to each of the last seven days.
struct WeekSection: View {
  var open: (Date) -> Void
  var body: some View {
    Section {
      AdviceRow()
      WeekDays(choose: open)
    } header: {
      Head("calendar", "The week")
    }
  }
}
/// The last seven days, to choose one of. A dumbbell is under a day with a session.
private struct WeekDays: View {
  var chosen: Date?
  var choose: (Date) -> Void
  private let store = Store.shared
  @Environment(\.dynamicTypeSize) private var size
  var body: some View {
    let calendar = Calendar.current
    let today = calendar.startOfDay(for: .now)
    let days = (0..<7).reversed().compactMap {
      calendar.date(byAdding: .day, value: -$0, to: today)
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

/// Everything that is known about one day: the training, the night, the steps and the food.
struct WeekPage: View {
  @State var day: Date
  private let store = Store.shared
  private let kitchen = Kitchen.shared
  var body: some View {
    let calendar = Calendar.current
    let sessions = store.log.workouts.filter { calendar.isDate($0.began, inSameDayAs: day) }
    List {
      Section {
        WeekDays(chosen: day) { day = $0 }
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
