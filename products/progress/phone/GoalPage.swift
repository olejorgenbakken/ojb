import Charts
import SwiftUI

/// What the training is for, and what a week becomes. Nothing changes before it is confirmed.
struct GoalPage: View {
  @Environment(\.dismiss) private var dismiss
  private let store = Store.shared
  @State private var choice = Store.shared.log.aim
  private var minutes: Int { choice.minutes ?? Fit.usual }
  var body: some View {
    let aim = store.fitted(choice)
    let now = store.log.outlook(store.log.aim, in: Library.shared.byID, now: .now)
    let new = store.log.outlook(aim, in: Library.shared.byID, now: .now)
    let isSame = aim == store.log.aim
    NavigationStack {
      List {
        Section {
          HStack(spacing: 0) {
            ForEach(Goal.allCases, id: \.self) { goal in
              GoalChoice(goal: goal, isOn: choice.goal == goal) { choice.goal = goal }
            }
          }
        }.listRowBackground(Color.clear).listRowInsets(.horizontal, 0)
        Section {
          Toggle(isOn: $choice.stretches.animation()) {
            HStack(spacing: 14) {
              Icon(.symbol("figure.flexibility", .go), size: 40)
              VStack(alignment: .leading, spacing: 1) {
                Text("Flexibility and mobility").fontWeight(.medium)
                Text("After every session").font(.sans(15, .subheadline))
                  .foregroundStyle(.secondary)
              }
            }
          }.tint(.go)
          Stepper(value: length.animation(), in: Fit.lengths, step: 5) {
            HStack(spacing: 14) {
              Icon(.symbol("timer", .go), size: 40)
              VStack(alignment: .leading, spacing: 1) {
                Text("\(minutes) min").fontWeight(.medium).monospacedDigit()
                  .contentTransition(.numericText())
                Text("Longest session").font(.sans(15, .subheadline)).foregroundStyle(.secondary)
              }
            }
          }
        }
        FittingRows(aim: aim, minutes: minutes, longest: new.minutes)
        Section {
          facts(new, now).listRowSeparator(.hidden)
          SetsChart(new: new, now: isSame ? nil : now)
        } header: {
          Head("calendar", "Your week")
        }
        lifts(new)
        Section {
          ForEach(aim.studies) { StudyRow(study: $0) }
        } header: {
          Head("text.book.closed.fill", "Why")
        }
      }
      .listSectionSpacing(22).contentMargins(.top, 8, for: .scrollContent)
      .navigationTitle("Goal").navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
      }
      .safeAreaBar(edge: .bottom) {
        Button {
          store.choose(aim)
          dismiss()
        } label: {
          Label(isSame ? "Your plan" : "Use this plan", systemImage: "checkmark")
            .font(.sans(19, .headline, bold: true)).frame(maxWidth: .infinity, minHeight: 44)
        }.buttonStyle(.borderedProminent).foregroundStyle(isSame ? Color.secondary : .onGo)
          .disabled(isSame).padding(.horizontal, 20).padding(.bottom, 8)
      }
      .sensoryFeedback(.selection, trigger: choice)
      .onAppear {
        if let goal = UserDefaults.standard.string(forKey: "goal").flatMap(Goal.init) {
          choice.goal = goal
        }
        if UserDefaults.standard.bool(forKey: "stretches") { choice.stretches = true }
        let length = UserDefaults.standard.integer(forKey: "minutes")
        if length > 0 { choice.minutes = length }
      }
    }
  }
  private var length: Binding<Int> {
    Binding {
      minutes
    } set: {
      choice.minutes = $0
    }
  }
  private func facts(_ new: Outlook, _ now: Outlook) -> some View {
    HStack {
      Fact(.symbol("calendar", .go), "\(new.sessions.count)", "Sessions")
      Fact(.symbol("timer", .go), "\(new.minutes) min", "Longest", change(new.minutes, now.minutes))
      Fact(.symbol("repeat", .go), "\(sets(new))", "Sets", change(sets(new), sets(now)))
    }
  }
  private func sets(_ week: Outlook) -> Int {
    week.entries.filter { $0.lift.way != .stretch }.reduce(0) { $0 + $1.sets }
  }
  private func change(_ new: Int, _ now: Int) -> Status? {
    new > now ? .more : new < now ? .less : nil
  }
  @ViewBuilder private func lifts(_ week: Outlook) -> some View {
    let way: Way? = choice.goal == .strength ? .heavy : choice.goal == .power ? .fast : nil
    if let way {
      Section {
        ForEach(week.lifts(way), id: \.entry.lift.id) { entry, days in
          HStack(spacing: 14) {
            ExercisePicture(entry.lift, 48)
            VStack(alignment: .leading, spacing: 2) {
              Text(entry.lift.name).fontWeight(.medium)
              Text(days == 1 ? "1 day a week" : "\(days) days a week")
                .font(.sans(15, .subheadline)).foregroundStyle(.secondary)
            }
            Spacer()
            Text(
              entry.start.kg > 0
                ? "\(entry.start.kg.formatted()) kg × \(entry.start.reps)"
                : "\(entry.start.reps) reps"
            ).monospacedDigit()
          }
        }
      } header: {
        Head(choice.goal.symbol, way == .heavy ? "Heavy, and first" : "Lifted fast")
      }
    }
  }
}

private struct GoalChoice: View {
  var goal: Goal, isOn: Bool, pick: () -> Void
  var body: some View {
    Button {
      withAnimation { pick() }
    } label: {
      VStack(spacing: 8) {
        Icon(.symbol(goal.symbol, .go), size: 72).padding(4).overlay {
          if isOn { Circle().stroke(.primary, lineWidth: 3) }
        }
        VStack(spacing: 1) {
          Text(goal.name).fontWeight(.semibold)
          Text(goal.promise).font(.sans(13, .caption)).foregroundStyle(.secondary)
        }
      }.contentShape(.rect)
    }.buttonStyle(.plain).frame(maxWidth: .infinity)
      .accessibilityAddTraits(isOn ? .isSelected : [])
  }
}

/// Hard sets for each muscle in a week, and where they are now when that is another number.
private struct SetsChart: View {
  var new: Outlook, now: Outlook?
  private static let parts: [(name: String, parts: Set<String>)] = [
    ("Chest", ["chest"]), ("Biceps", ["biceps"]), ("Triceps", ["triceps"]),
    ("Shoulders", ["deltoids"]), ("Back", ["upper-back"]), ("Abs", ["abs"]),
    ("Quads", ["quadriceps"]), ("Hamstrings", ["hamstring"]),
  ]
  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack(spacing: 10) {
        column { Text($0.name).frame(maxWidth: .infinity, alignment: .leading) }.fixedSize(
          horizontal: true, vertical: false)
        bars
        column {
          Text(new.sets(of: $0.parts), format: .number.precision(.fractionLength(0)))
            .monospacedDigit()
        }.fixedSize(horizontal: true, vertical: false)
      }.frame(height: 270)
      HStack(spacing: 16) {
        HStack(spacing: 6) {
          VStack(spacing: 3) {
            ForEach(0..<3, id: \.self) { _ in Rectangle().frame(width: 1.5, height: 3) }
          }
          Text("10 sets")
        }
        if now != nil {
          HStack(spacing: 6) {
            Rectangle().fill(.primary).frame(width: 3, height: 14)
            Text("Now")
          }
        }
      }.font(.sans(13, .caption)).foregroundStyle(.secondary)
    }
  }
  private var bars: some View {
    Chart {
      ForEach(Self.parts, id: \.name) { name, parts in
        bar(name, new.sets(of: parts))
        if let now {
          RectangleMark(
            x: .value("Now", now.sets(of: parts)), y: .value("Muscle", name), width: 3, height: 22
          ).foregroundStyle(Color.primary)
        }
      }
      RuleMark(x: .value("Enough", 10)).foregroundStyle(Color.primary.opacity(0.35))
        .lineStyle(.init(lineWidth: 1.5, dash: [3, 4]))
    }.chartXScale(domain: 0...27).chartXAxis(.hidden).chartYAxis(.hidden)
  }
  /// The names and numbers stand beside the bars, one to each, and the chart itself reads them aloud.
  private func column(_ cell: @escaping ((name: String, parts: Set<String>)) -> some View)
    -> some View
  {
    VStack(spacing: 0) {
      ForEach(Self.parts, id: \.name) { part in cell(part).frame(maxHeight: .infinity) }
    }.font(.sans(15, .subheadline)).accessibilityHidden(true)
  }
  private func bar(_ name: String, _ sets: Double) -> some ChartContent {
    BarMark(
      xStart: .value("Zero", 0), xEnd: .value("Sets", sets), y: .value("Muscle", name),
      height: 12
    ).foregroundStyle(Color.go).cornerRadius(6)
      .accessibilityLabel(name)
      .accessibilityValue("\(sets.formatted(.number.precision(.fractionLength(0)))) sets a week")
  }
}

extension Goal {
  fileprivate var promise: String {
    switch self {
    case .size: "Bigger muscles"
    case .strength: "Heavier lifts"
    case .power: "Faster lifts"
    }
  }
}
extension Aim {
  var name: String { stretches ? "\(goal.name) and flexibility" : goal.name }
  /// What the plan rests on.
  fileprivate var studies: [Study] {
    let own: [Study] =
      switch goal {
      case .size: [.volume, .less]
      case .strength: [.heavy, .few]
      case .power: [.fast]
      }
    return own + (stretches ? [.stretching] : [])
  }
}

struct StudyRow: View {
  var study: Study
  var body: some View {
    Link(destination: study.link) {
      HStack {
        VStack(alignment: .leading, spacing: 2) {
          Text(study.what)
          Text(study.name).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
        }
        Spacer()
        Sign("arrow.up.right")
      }
    }.foregroundStyle(.primary)
  }
}

/// A study the plans or the swaps are built on, and what it found.
struct Study: Identifiable {
  var name: String, what: String, link: URL
  var id: String { what }
  private init(_ name: String, _ doi: String, _ what: String) {
    self.name = name
    self.what = what
    link = URL(string: "https://doi.org/\(doi)")!
  }
  private static let position = "10.1249/mss.0000000000003897"
  private static let dose = "10.1007/s40279-025-02344-w"
  static let volume = Study(
    "ACSM, 2026", position, "Ten sets or more a week for each muscle, light or heavy.")
  static let less = Study(
    "Pelland and others, 2025", dose,
    "More sets give more growth, but each gives less than the one before.")
  static let heavy = Study(
    "ACSM, 2026", position, "Over 80 % of your best, first in the session, two days a week.")
  static let few = Study(
    "Pelland and others, 2025", dose, "Two heavy sets a week do most. After five, more do little.")
  static let fast = Study(
    "ACSM, 2026", position, "30 to 70 % of your best, lifted fast, with few repetitions.")
  static let stretching = Study(
    "Ingram and others, 2024", "10.1007/s40279-024-02143-9",
    "Up to ten minutes a week for each muscle helps. This is about half of it.")
  private static let range = Study(
    "Alizadeh and others, 2023", "10.1007/s40279-022-01804-x",
    "Lifting weights makes you about as flexible as stretching.")
  static let all = [volume, less, heavy, few, fast, stretching, range]
}
