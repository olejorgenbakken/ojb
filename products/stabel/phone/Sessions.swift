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
            Fact(.symbol("timer", .brand), "\(workout.took) min", "Time")
          }.padding(.vertical, 4)
        }
        Section {
          ForEach(workout.entries.indices, id: \.self) { index in
            let entry = workout.entries[index]
            if !entry.done.isEmpty {
              NavigationLink {
                LoggedSets(workout: id, entry: index)
              } label: {
                IconRow {
                  ExercisePicture(entry.lift, 52)
                  VStack(alignment: .leading, spacing: 1) {
                    Text(entry.lift.name).fontWeight(.medium)
                    Group {
                      Text(entry.text(weights: true))
                      if let more = gains.first(where: { $0.lift.id == entry.lift.id }) {
                        Text("\(more.gain.text(for: entry.lift).whole) from last time")
                      }
                    }.font(.sans(15, .subheadline)).foregroundStyle(.secondary).monospacedDigit()
                  }
                }.accessibilityElement(children: .combine)
              }
            }
          }
        } header: {
          Head("dumbbell.fill", "Exercises")
        }
      }
      .listSectionSpacing(22)
      .navigationTitle(workout.name).navigationSubtitle(workout.began.day)
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .primaryAction) { ShareButton(workout: workout) }
        ToolbarItem(placement: .secondaryAction) {
          Button("Remove session", systemImage: "trash", role: .destructive) {
            withAnimation { store.remove(from: workout) }
          }
        }
      }
    } else {
      List { RemovedSession(id: id) }
    }
  }
}

/// A session that was just removed, with a way back.
private struct RemovedSession: View {
  /// Only this one, when it is given.
  var id: UUID?
  private let store = Store.shared
  var body: some View {
    if let gone = store.removed, id == nil || id == gone.id,
      !store.log.workouts.contains(where: { $0.id == gone.id }), store.active?.id != gone.id
    {
      Section {
        Undoable(what: "Removed \(gone.name), \(gone.sets == 1 ? "1 set" : "\(gone.sets) sets")") {
          store.bringBack()
        }
      } footer: {
        Text(
          "Its sets no longer count in strength, recovery or the plan. A workout in Apple Health stays there."
        )
      }
    }
  }
}

/// Sets that were just removed from a session that is still there.
struct RemovedSets: View {
  var workout: Workout
  private let store = Store.shared
  var body: some View {
    let sets = Set(workout.entries.flatMap(\.done).map(\.key))
    if let old = store.removed, old.id == workout.id {
      let gone = old.entries.flatMap(\.done).filter { !sets.contains($0.key) }
      if let first = gone.first { Undoable(what: "Removed \(first.text)") { store.bringBack() } }
    }
  }
}

struct LoggedSets: View {
  var workout: UUID
  var entry: Int
  private let store = Store.shared
  /// An exercise without a set left is gone, and the next one has its place.
  @State private var shown: String?
  var body: some View {
    if let session = store.active?.id == workout
      ? store.active
      : store.log.workouts.first(where: { $0.id == workout }),
      session.entries.indices.contains(entry),
      shown == nil || shown == session.entries[entry].lift.id
    {
      let lift = session.entries[entry].lift
      List {
        RemovedSets(workout: session)
        ForEach(session.entries[entry].done, id: \.key) { set in
          if let versions = set.alternatives, session.ended != nil {
            Section {
              Text("Both devices changed this set. It counts once until a version is chosen.")
              ForEach(versions, id: \.version) { version in
                Button(version.isRemoved == true ? "Remove set" : version.text) {
                  store.resolve(
                    workout: workout, entry: entry, key: set.key, choice: version.version)
                }
              }
            } header: {
              Text("Choose the correct set").foregroundStyle(.secondary)
            }
          } else {
            NavigationLink {
              SetEditor(workout: workout, entry: entry, set: set)
            } label: {
              VStack(alignment: .leading) {
                Text(set.text)
                if let machine = set.machine { Text(machine.name).foregroundStyle(.secondary) }
                if set.isWarmup { Text("Warm-up").foregroundStyle(.secondary) }
              }
            }
            .swipeActions {
              Button("Remove", systemImage: "trash", role: .destructive) {
                withAnimation { store.remove([set.key], from: session) }
              }
            }
          }
        }
      }.navigationTitle(lift.name).navigationBarTitleDisplayMode(.inline)
        .onAppear { shown = lift.id }
    } else {
      List {
        if let session = store.log.workouts.first(where: { $0.id == workout }) {
          RemovedSets(workout: session)
        } else {
          RemovedSession(id: workout)
        }
      }
    }
  }
}

struct SetEditor: View {
  var workout: UUID
  var entry: Int
  var set: Done
  @Environment(\.dismiss) private var dismiss
  @State private var weight = 0.0
  @State private var unit = WeightUnit.kg
  @State private var reps = 1
  @State private var left: Int?
  @State private var loaded = false
  private let store = Store.shared
  var body: some View {
    Form {
      if set.alternatives != nil {
        Text(
          "Both devices changed this set. Finish the session, then choose the correct version in All sessions."
        )
      }
      Section {
        Picker("Recorded unit", selection: $unit) {
          ForEach(WeightUnit.allCases, id: \.self) { Text($0.rawValue).tag($0) }
        }
        TextField("Weight (\(unit.rawValue))", value: $weight, format: .number)
          .keyboardType(.decimalPad)
        TextField("Repetitions", value: $reps, format: .number).keyboardType(.numberPad)
        if Shown.repsLeft.isOn {
          Picker("Reps left", selection: $left) {
            Text("Not recorded").tag(Int?.none)
            ForEach(0...4, id: \.self) { Text($0 == 4 ? "4 or more" : "\($0)").tag(Int?($0)) }
          }
        }
      } footer: {
        Text(
          "A new unit keeps the number: 60 kg becomes 60 lb."
        ).foregroundStyle(.secondary)
      }
      if let problem = store.problem {
        Section { Text(problem).foregroundStyle(.red) }
      }
      Button("Save set") {
        if store.correct(
          workout: workout, entry: entry, set: set,
          value: weight, unit: unit, reps: reps, left: left)
        {
          dismiss()
        }
      }.disabled(!weight.isFinite || weight < 0 || reps < 1 || set.alternatives != nil)
    }.navigationTitle("Edit set").navigationBarTitleDisplayMode(.inline)
      .onAppear {
        guard !loaded else { return }
        loaded = true
        unit = set.unit ?? .kg
        weight = set.enteredWeight ?? unit.value(set.kg)
        reps = set.reps
        left = set.left
      }
  }
}

/// Every session, the last one first.
struct SessionsPage: View {
  private let store = Store.shared
  var body: some View {
    List {
      if !(store.log.otherSessions ?? []).isEmpty {
        Section {
          ForEach(store.log.otherSessions ?? []) { workout in
            Button("Continue \(workout.name)") { store.resume(workout.id) }
              .disabled(store.active != nil)
          }
        } header: {
          Text("Other running sessions").foregroundStyle(.secondary)
        }
      }
      RemovedSession()
      ForEach(store.log.workouts.reversed(), id: \.id) { workout in
        NavigationLink {
          SessionPage(id: workout.id)
        } label: {
          LabeledContent {
            Text(workout.sets == 1 ? "1 set" : "\(workout.sets) sets")
          } label: {
            Text(workout.name)
            Text(workout.began.day).foregroundStyle(.secondary)
          }.monospacedDigit().labeledContentStyle(GreyValue())
        }
        .swipeActions {
          Button("Remove", systemImage: "trash", role: .destructive) {
            withAnimation { store.remove(from: workout) }
          }
        }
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
