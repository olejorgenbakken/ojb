import SwiftUI

/// How the training of the plan is made: what comes first, the time there is, and what is in it.
struct PlanTraining: View {
  @Bindable var draft: PlanDraft
  @Environment(\.dynamicTypeSize) private var size
  private var minutes: Int { draft.aim.minutes ?? Fit.usual }
  private var days: Int { draft.aim.days ?? Program.usual }
  var body: some View {
    let plan = draft.made.map { GoalPlan(made: $0) }
    List {
      Section {
        MuscleGrid {
          ForEach(Area.allCases, id: \.self) { area in
            AreaChoice(area: area, isOn: draft.aim.areas.contains(area)) {
              draft.aim.focus = draft.aim.areas.symmetricDifference([area])
            }
          }
        }.padding(.vertical, 4).listRowInsets(.horizontal, 8)
      } header: {
        Head("star.fill", "Comes first", isEven ? "All the same" : nil)
      } footer: {
        if let plan, !plan.unmoved.isEmpty {
          Text(
            "No more sets for \(plan.unmoved.map(\.name.localizedLowercase).formatted(.list(type: .or))) in this plan."
          ).foregroundStyle(.secondary)
        }
      }
      time(plan)
      without
      added
      Section {
        named("Always in the plan", "checkmark.circle", \.always)
        named("Never in the plan", "nosign", \.never)
      } header: {
        Head("list.bullet", "Exercises")
      }
    }
    .listSectionSpacing(22).contentMargins(.top, 8, for: .scrollContent)
    .navigationTitle("Training").navigationBarTitleDisplayMode(.inline)
  }
  private var isEven: Bool {
    draft.aim.areas.isEmpty || draft.aim.areas.count == Area.allCases.count
  }
  private func time(_ plan: GoalPlan?) -> some View {
    Section {
      Stepper(
        value: Binding {
          days
        } set: {
          draft.aim.days = $0
        }, in: Program.counts
      ) {
        LabeledContent("Sessions a week", value: "\(days)").labeledContentStyle(GreyValue())
      }
      Stepper(
        value: Binding {
          minutes
        } set: {
          draft.aim.minutes = $0
        }, in: Fit.lengths, step: 5
      ) {
        LabeledContent("Longest session", value: "\(minutes) min").labeledContentStyle(GreyValue())
      }
    } header: {
      Head("timer", "Time")
    } footer: {
      if let plan, plan.new.minutes > minutes {
        Text(
          "\(plan.isGrowing ? "With heavier weights, " : "")\(plan.new.minutes) min is as short as it gets. Less would be too little."
        ).foregroundStyle(.secondary)
      } else if let plan, plan.new.minutes <= minutes - 10 {
        Text("More sets than this give little.").foregroundStyle(.secondary)
      } else if let plan, plan.isGrowing {
        Text("\(plan.first) min now, and up to \(plan.new.minutes) min as the weights grow.")
          .foregroundStyle(.secondary)
      }
    }.monospacedDigit()
  }
  /// On means left out, which the switch alone does not say.
  private func label(_ one: Without) -> String {
    let name = "Leave out: \(one.name)"
    guard draft.aim.without?.contains(one) == true, let count = count(one), count > 0 else {
      return name
    }
    return "\(name), \(count) \(count == 1 ? "exercise" : "exercises")"
  }
  /// It says what the exercises are, and never what a body can do.
  private var without: some View {
    Section {
      ForEach(Without.allCases, id: \.self) { one in
        Toggle(isOn: isOut(one)) {
          VStack(alignment: .leading, spacing: 1) {
            Text(one.name)
            if draft.aim.without?.contains(one) == true, let count = count(one), count > 0 {
              Text(count == 1 ? "1 exercise left out" : "\(count) exercises left out")
                .font(.sans(15, .subheadline)).foregroundStyle(.secondary)
            }
          }
        }.tint(.brandText).accessibilityLabel(label(one))
      }
    } header: {
      Head("minus.circle", "What to leave out")
    } footer: {
      if let untrained = draft.made?.untrained, !untrained.isEmpty {
        Text(
          "No exercise for \(untrained.map(\.name.localizedLowercase).formatted(.list(type: .and))) in this plan."
        ).foregroundStyle(.secondary)
      } else {
        Text("Others for the same muscles take their place.").foregroundStyle(.secondary)
      }
    }
  }
  private func isOut(_ one: Without) -> Binding<Bool> {
    Binding {
      draft.aim.without?.contains(one) == true
    } set: { isOut in
      var all = draft.aim.without ?? []
      if isOut { all.insert(one) } else { all.remove(one) }
      withAnimation { draft.aim.without = all.isEmpty ? nil : all }
    }
  }
  /// How many the usual plan has of it.
  private func count(_ one: Without) -> Int? {
    let ids = Set(Program.plans(for: draft.aim).flatMap(\.parts).map(\.id))
    return ids.count { Library.shared.byID[$0].map(one.covers) == true }
  }
  private var added: some View {
    Section {
      Toggle("Flexibility and mobility", isOn: $draft.aim.stretches.animation()).tint(.brandText)
      Toggle(
        isOn: Binding {
          draft.aim.balance ?? false
        } set: {
          draft.aim.balance = $0
        }.animation()
      ) {
        VStack(alignment: .leading, spacing: 1) {
          Text("Balance")
          Text("Advised from 65").font(.sans(15, .subheadline)).foregroundStyle(.secondary)
        }
      }.tint(.brandText)
    } header: {
      Head("plus.circle", "Added")
    } footer: {
      Text(
        draft.aim.balance == true && days < 3
          ? "Balance needs three days a week, so practise it once more on another day."
          : "After every session."
      ).foregroundStyle(.secondary)
    }
  }
  private func named(
    _ name: String, _ symbol: String, _ list: WritableKeyPath<Aim, Set<String>?>
  ) -> some View {
    NavigationLink {
      NamedExercises(draft: draft, name: name, list: list)
    } label: {
      LabeledContent {
        if let count = draft.aim[keyPath: list]?.count, count > 0 { Text("\(count)") }
      } label: {
        Label(name, systemImage: symbol).labelStyle(.row).tint(.primary)
      }.labeledContentStyle(GreyValue())
    }
  }
}
/// Exercises that are chosen by name. An exercise is on one of the two lists and never on both.
private struct NamedExercises: View {
  var draft: PlanDraft, name: String, list: WritableKeyPath<Aim, Set<String>?>
  @State private var search = ""
  private let library = Library.shared
  init(draft: PlanDraft, name: String, list: WritableKeyPath<Aim, Set<String>?>) {
    (self.draft, self.name, self.list) = (draft, name, list)
  }
  var body: some View {
    let ids = draft.aim[keyPath: list] ?? []
    let found =
      search.isEmpty ? [] : library.find(search, in: library.all.filter { $0.suits(.size) })
    List {
      if search.isEmpty {
        ForEach(ids.compactMap { library.byID[$0] }.sorted { $0.name < $1.name }) { exercise in
          ExerciseRow(exercise: exercise)
            .swipeActions {
              Button("Remove", systemImage: "trash", role: .destructive) {
                set(exercise, isOn: false)
              }.tint(.red)
            }
        }
      } else {
        ForEach(found) { exercise in
          let isOn = ids.contains(exercise.id)
          Button {
            set(exercise, isOn: !isOn)
          } label: {
            HStack {
              ExerciseRow(exercise: exercise)
              if isOn { Image(systemName: "checkmark").foregroundStyle(Color.brandText) }
            }.contentShape(.rect)
          }.buttonStyle(.plain).accessibilityAddTraits(isOn ? .isSelected : [])
        }
      }
    }
    .overlay {
      if search.isEmpty, ids.isEmpty {
        ContentUnavailableView(
          "No exercises", systemImage: "magnifyingglass", description: Text("Search to add one."))
      } else if !search.isEmpty, found.isEmpty {
        ContentUnavailableView.search(text: search)
      }
    }
    .searchable(text: $search, prompt: "Exercises")
    .navigationTitle(name).navigationBarTitleDisplayMode(.inline)
    .task { await library.load() }
  }
  private func set(_ exercise: Exercise, isOn: Bool) {
    withAnimation {
      var (always, never) = (draft.aim.always ?? [], draft.aim.never ?? [])
      always.remove(exercise.id)
      never.remove(exercise.id)
      if isOn {
        if list == \Aim.always { always.insert(exercise.id) } else { never.insert(exercise.id) }
      }
      draft.aim.always = always.isEmpty ? nil : always
      draft.aim.never = never.isEmpty ? nil : never
    }
  }
}
