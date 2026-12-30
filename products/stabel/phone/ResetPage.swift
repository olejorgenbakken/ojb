import SwiftUI

/// Deletes what was logged, in parts or all of it.
struct ResetPage: View {
  private enum Part: Identifiable {
    case training, food, everything
    var id: Self { self }
    var name: String {
      switch self {
      case .training: "Training"
      case .food: "Food and weight"
      case .everything: "Everything"
      }
    }
    var about: String {
      switch self {
      case .training: "Sessions, goal, pain and places"
      case .food: "Meals, water, weight, saved foods, and the food plan with its answers"
      case .everything: "All of it. Settings go back to how they began, with every feature on"
      }
    }
  }
  /// Closes Settings, since the welcome comes when everything is gone.
  var close: () -> Void
  @State private var asked: Part?
  @State private var done: Part?
  private let store = Store.shared
  private let kitchen = Kitchen.shared
  init(close: @escaping () -> Void) { self.close = close }
  /// Nothing is deleted under a session, or before what is there has been read.
  private var why: String? {
    if store.isTraining { return "End the session first." }
    return store.isUnread || kitchen.isUnread ? "What was logged cannot be read yet." : nil
  }
  var body: some View {
    List {
      if let problem = store.problem ?? kitchen.problem {
        Label(problem, systemImage: "exclamationmark.triangle.fill")
      }
      if let done { Text("\(done.name) deleted").foregroundStyle(.secondary) }
      Section {
        row(.training)
        if Shown.food.isOn || Shown.weight.isOn { row(.food) }
        row(.everything)
      } footer: {
        Text(
          "\(why.map { "\($0) " } ?? "")Deleted on iPhone now, and on Apple Watch when they next connect. Workouts, food and weight saved in Apple Health stay there. An earlier backup of iPhone keeps what was in it."
        ).foregroundStyle(.secondary)
      }
    }
    .navigationTitle("Reset").navigationBarTitleDisplayMode(.inline)
    .alert(
      asked.map { "Delete \($0.name.lowercased())?" } ?? "",
      isPresented: Binding {
        asked != nil
      } set: {
        if !$0 { asked = nil }
      }, presenting: asked
    ) { part in
      Button("Delete \(part.name.lowercased())", role: .destructive) { delete(part) }
      Button("Cancel", role: .cancel) {}
    } message: { part in
      Text("\(part.about). This cannot be undone.")
    }
  }
  private func row(_ part: Part) -> some View {
    Button(role: .destructive) {
      asked = part
    } label: {
      VStack(alignment: .leading, spacing: 1) {
        Text(part.name).fontWeight(.medium)
        Text(part.about).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
      }
    }.disabled(why != nil)
  }
  private func delete(_ part: Part) {
    guard why == nil else { return }
    done = nil
    if part != .food {
      guard store.reset() else { return }
      UserDefaults.standard.removeObject(forKey: "keepsSessions")
      done = .training
    }
    if part != .training {
      // What is deleted already is still told.
      guard kitchen.reset() else { return }
      done = .food
    }
    if part == .everything {
      store.options = Options()
      for one in Shown.allCases where Shown.off.contains(one) { one.isOn = true }
      for key in ["pictures", "sharesBody", "welcomed"] {
        UserDefaults.standard.removeObject(forKey: key)
      }
      // The choice of how sessions are done is a setting, and no longer something that was done.
      _ = Journal.shared.forget(food: false)
    }
    Surfaces.shared.update(.current)
    if part == .everything {
      Model.shared.beginsAgain = true
      close()
    }
  }
}
