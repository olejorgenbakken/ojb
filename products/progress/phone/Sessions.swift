import SwiftUI

/// A session that is over: what was done, and how much more than the time before.
struct SessionPage: View {
  var id: UUID
  private let store = Store.shared
  var body: some View {
    if let workout = store.log.workouts.first(where: { $0.id == id }) {
      let gains = workout.gains(after: store.log)
      List {
        Section {
          Facts {
            Fact(.symbol("repeat", .brand), "\(workout.sets)", workout.sets == 1 ? "Set" : "Sets")
            Fact(.symbol("clock", .brand), "\(workout.took) min", "Time")
          }.padding(.vertical, 4)
        }
        Section {
          ForEach(workout.trained.entries, id: \.lift.id) { entry in
            IconRow {
              ExercisePicture(entry.lift, 52)
              VStack(alignment: .leading, spacing: 1) {
                Text(entry.lift.name).fontWeight(.medium)
                Group {
                  Text(entry.text(weights: true))
                  if let more = gains.first(where: { $0.lift.id == entry.lift.id }) {
                    Text("\(more.gain.text.whole) from last time")
                  }
                }.font(.sans(15, .subheadline)).foregroundStyle(.secondary).monospacedDigit()
              }
            }.accessibilityElement(children: .combine)
          }
        } header: {
          Head("dumbbell.fill", "Exercises")
        }
      }
      .listSectionSpacing(22)
      .navigationTitle(workout.name).navigationSubtitle(workout.began.day)
      .navigationBarTitleDisplayMode(.inline)
      .toolbar { ToolbarItem(placement: .primaryAction) { ShareButton(workout: workout) } }
    }
  }
}

/// Every session, the last one first.
struct SessionsPage: View {
  private let store = Store.shared
  var body: some View {
    List(store.log.workouts.reversed(), id: \.id) { workout in
      NavigationLink {
        SessionPage(id: workout.id)
      } label: {
        LabeledContent {
          Text(workout.sets == 1 ? "1 set" : "\(workout.sets) sets")
        } label: {
          Text(workout.name)
          Text(workout.began.day)
        }.monospacedDigit()
      }
    }
    .navigationTitle("All sessions").navigationBarTitleDisplayMode(.inline)
    .toolbar {
      let months = store.log.months()
      if let likely = months.likely(at: .now) {
        ToolbarItem(placement: .primaryAction) {
          ShareButton(
            title: "Share month", stories: months.map { Story($0) }, first: Story(likely).name)
        }
      }
    }
  }
}
