import SwiftUI

/// What waits for an answer, or can be taken back. Today shows the first, and Changes has the rest.
enum Ask: Identifiable {
  case place([Missing])
  /// The food plan has stopped until it is answered.
  case care
  case swap(Change)
  case food
  case changed(Change)
  case ate(Shift)

  typealias Missing = (from: Exercise, to: Exercise?)
  var id: String {
    switch self {
    case .place: "place"
    case .care: "care"
    case .food: "food"
    case .swap(let change), .changed(let change): change.id.uuidString
    case .ate(let shift): shift.id.uuidString
    }
  }
  /// What was done already is in Changes by itself.
  var isWaiting: Bool {
    switch self {
    case .place, .care, .swap, .food: true
    case .changed, .ate: false
    }
  }
  /// The most important first.
  static func all(_ missing: [Missing], isFoodLater: Bool) -> [Ask] {
    let store = Store.shared
    let kitchen = Kitchen.shared
    let since = Date.now - 3 * 86_400
    var all: [Ask] = missing.isEmpty ? [] : [.place(missing)]
    let hasNoPlan = Shown.food.isOn && kitchen.isOpen && kitchen.plan == nil && !isFoodLater
    if hasNoPlan, kitchen.careNeedsAnswer { all.append(.care) }
    if let question = store.question { all.append(.swap(question)) }
    if hasNoPlan, !kitchen.careNeedsAnswer { all.append(.food) }
    if let change = store.log.changes.last(where: { $0.answer == .yes && $0.date > since }) {
      all.append(.changed(change))
    }
    if Shown.food.isOn, kitchen.plan != nil, let shift = kitchen.diary.shifts.last,
      shift.date > since, kitchen.diary.canUndo(shift)
    {
      all.append(.ate(shift))
    }
    return all
  }
}

struct AskSection: View {
  var ask: Ask
  /// How many wait behind it, and what opens them.
  var more = 0
  var open: () -> Void = {}
  private let store = Store.shared
  @AppStorage("foodLater") private var isFoodLater = false
  @State private var planning = false
  var body: some View {
    Section {
      switch ask {
      case .place(let missing): swaps(missing)
      case .care:
        food("One answer is missing", "The food plan waits for it", "Answer")
      case .food:
        food("Set up food", "How much to eat for what you train for", "Set up")
      case .swap(let change): Question(change: change)
      case .changed(let change): opening { ChangeRow(change: change) }
      case .ate(let shift): opening { ShiftRow(shift: shift) }
      }
      if more > 0 {
        Button(action: open) {
          Ends {
            Text("\(more) more")
          } end: {
            Sign("chevron.right")
          }.frame(minHeight: 44).contentShape(.rect)
        }.buttonStyle(.plain).accessibilityHint("Opens Changes")
      }
    } header: {
      header
    }.sheet(isPresented: $planning) { FoodPlanPage() }
  }
  /// What was changed is taken back in Changes.
  private func opening(_ row: () -> some View) -> some View {
    Button(action: open) {
      HStack {
        row()
        Sign("chevron.right")
      }.contentShape(.rect)
    }.buttonStyle(.plain).accessibilityHint("Opens Changes")
  }
  @ViewBuilder private var header: some View {
    switch ask {
    case .place: Head(store.log.spot.kind.symbol, "Not at \(store.log.spot.name)")
    case .care, .food: Head("fork.knife", "Food")
    case .swap(let change):
      Head("arrow.left.arrow.right", "Swap?", change.asks(in: store.log))
    case .changed(let change): Head("arrow.triangle.2.circlepath", "Changed", change.why)
    case .ate(let shift): Head("arrow.triangle.2.circlepath", "Changed", shift.reason.name)
    }
  }
  @ViewBuilder private func swaps(_ missing: [Ask.Missing]) -> some View {
    ForEach(missing, id: \.from.id) { swap in
      NavigationLink(value: Place.exercise(swap.to ?? swap.from)) {
        HStack(spacing: 12) {
          ExercisePicture(Lift(swap.to ?? swap.from), 44)
          VStack(alignment: .leading, spacing: 1) {
            Text(store.name(of: swap, among: missing)).fontWeight(.medium).lineLimit(2)
            Text(swap.from.name).font(.sans(13, .caption)).foregroundStyle(.secondary)
              .strikethrough().lineLimit(1)
          }
        }
      }
    }
    Button {
      withAnimation { store.agree(to: missing) }
    } label: {
      Label(
        missing.count == 1 ? "Swap" : "Swap \(missing.count)",
        systemImage: "arrow.left.arrow.right"
      ).fontWeight(.medium).frame(maxWidth: .infinity)
    }.buttonStyle(.bordered).buttonBorderShape(.capsule).controlSize(.large).tint(.brandText)
  }
  @ViewBuilder private func food(_ name: String, _ why: String, _ answer: String) -> some View {
    IconRow {
      Icon(.topic(.food), size: 44)
      VStack(alignment: .leading, spacing: 1) {
        Text(name).fontWeight(.medium)
        Text(why).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
      }
    }.listRowSeparator(.hidden)
    Answers {
      Button {
        withAnimation { isFoodLater = true }
      } label: {
        Text("Not now").frame(maxWidth: .infinity)
      }.buttonStyle(.bordered).tint(.primary)
      Button {
        planning = true
      } label: {
        Text(answer).frame(maxWidth: .infinity)
      }.mainButton(.borderedProminent)
    }
  }
}
