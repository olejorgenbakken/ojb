import Charts
import SwiftUI

/// The week a goal gives, what it changes from the one that is followed, and why.
struct GoalPlan: View {
  let made: Proposal
  private var aim: Aim { made.aim }
  private var isDone: Bool { made.isFitted }
  private var now: Outlook { made.now }
  private var changes: [Fitting] { made.changes }
  var new: Outlook { made.new }
  var unmoved: [Area] { made.unmoved }
  /// The longest session with the weights there are today.
  var first: Int { new.sessions.map(\.minutes).max() ?? 0 }
  /// Heavier weights need more warming up, by so much that it is worth saying.
  var isGrowing: Bool { first <= new.minutes - 5 }
  var summary: String {
    let count = changes.reduce(0) { $0 + $1.parts.count }
    return count == 0 ? "The training week" : count == 1 ? "1 change" : "\(count) changes"
  }
  var body: some View {
    List {
      Section {
        facts(new, now).listRowSeparator(.hidden)
        SetsChart(new: new, now: isDone ? nil : now)
      } header: {
        Head("calendar", "The training week")
      }
      FittingRows(changes: changes)
      lifts(new)
      Section {
        ForEach(aim.studies) { StudyRow(study: $0) }
      } header: {
        Head("text.book.closed.fill", "Why")
      }
    }
    .listSectionSpacing(22).contentMargins(.top, 8, for: .scrollContent)
    .navigationTitle(summary).navigationBarTitleDisplayMode(.inline)
  }
  private func facts(_ new: Outlook, _ now: Outlook) -> some View {
    Facts {
      Fact(.symbol("calendar", .brand), "\(new.sessions.count)", "Sessions")
      Fact(
        .symbol("timer", .brand), "\(new.minutes) min", "Longest", change(new.minutes, now.minutes))
      Fact(.symbol("repeat", .brand), "\(new.sets)", "Sets", change(new.sets, now.sets))
    }
  }
  private func change(_ new: Int, _ now: Int) -> Status? {
    new > now ? .more : new < now ? .less : nil
  }
  @ViewBuilder private func lifts(_ week: Outlook) -> some View {
    let way: Way? = aim.goal == .strength ? .heavy : aim.goal == .power ? .fast : nil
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
        Head(aim.goal.symbol, way == .heavy ? "Heavy, and first" : "Lifted fast")
      }
    }
  }
}

/// A part of the body that can come before the others.
struct AreaChoice: View {
  var area: Area, isOn: Bool, pick: () -> Void
  var body: some View {
    Button {
      withAnimation { pick() }
    } label: {
      VStack(spacing: 6) {
        Icon(.muscle(area.name), size: 44).padding(3).overlay {
          if isOn { Circle().stroke(.primary, lineWidth: 2.5) }
        }.overlay(alignment: .topTrailing) {
          if isOn {
            Image(systemName: "star.fill").font(.system(size: 10, weight: .bold))
              .foregroundStyle(Color(.systemBackground)).frame(width: 20, height: 20)
              .background(.primary, in: .circle)
          }
        }
        Text(area.name).font(.sans(12, .caption)).fontWeight(isOn ? .semibold : .regular)
          .foregroundStyle(isOn ? .primary : .secondary).oneLine(0.8)
      }.contentShape(.rect)
    }.buttonStyle(.plain).frame(maxWidth: .infinity)
      .accessibilityAddTraits(isOn ? .isSelected : [])
  }
}

/// One of a few, with what it gives.
struct BigChoice: View {
  var symbol: String, name: String, about: String, isOn: Bool, pick: () -> Void
  init(
    _ symbol: String, _ name: String, _ about: String, isOn: Bool, pick: @escaping () -> Void
  ) {
    (self.symbol, self.name, self.about) = (symbol, name, about)
    (self.isOn, self.pick) = (isOn, pick)
  }
  var body: some View {
    Button {
      withAnimation { pick() }
    } label: {
      VStack(spacing: 8) {
        Icon(.symbol(symbol, .brand), size: 72).padding(4).overlay {
          if isOn { Circle().stroke(.primary, lineWidth: 3) }
        }
        VStack(spacing: 1) {
          Text(name).fontWeight(.semibold).lineLimit(1).minimumScaleFactor(0.6)
          Text(about).font(.sans(13, .caption)).foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
        }
      }.contentShape(.rect)
    }.buttonStyle(.plain).frame(maxWidth: .infinity)
      .accessibilityAddTraits(isOn ? .isSelected : [])
  }
}

/// Hard sets for each muscle in a week, and where they are now when that is another number.
private struct SetsChart: View {
  var new: Outlook, now: Outlook?
  @ScaledMetric(relativeTo: .subheadline) private var line = 22
  private static let parts = Muscle.trained.map { (name: $0.name, parts: $0.parts) }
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
      }.frame(height: max(330, line * Double(Self.parts.count)))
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
    // The same length for a set in most plans, and room for the longest bar in the others.
    let most = Self.parts.flatMap { [new.sets(of: $0.parts), now?.sets(of: $0.parts) ?? 0] }
      .reduce(30, max)
    return Chart {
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
    }.chartXScale(domain: 0...most).chartXAxis(.hidden).chartYAxis(.hidden)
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
    ).foregroundStyle(Color.brandText).cornerRadius(6)
      .accessibilityLabel(name)
      .accessibilityValue("\(sets.formatted(.number.precision(.fractionLength(0)))) sets a week")
  }
}

extension Outlook {
  var sets: Int {
    entries.filter { $0.lift.way != .stretch }.reduce(0) { $0 + $1.sets }
  }
}
extension Goal {
  var promise: String {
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
    return own + (days ?? Program.usual < Program.usual ? [.spread] : [])
      + (stretches ? [.stretching] : []) + (balance == true ? [.balance, .often] : [])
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
  /// Said wherever a plan is made. Nobody who teaches lifting has checked it, so it never says so.
  static let basis = "The plan is built on mathematical models and research."
  var name: String, what: String, link: URL
  var id: String { what }
  init(_ name: String, _ doi: String, _ what: String) {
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
    "Pelland and others, 2025", dose,
    "The first sets in a week do most for strength. From five, more add little.")
  static let fast = Study(
    "ACSM, 2026", position, "30 to 70 % of your best, lifted fast, with few repetitions.")
  static let stretching = Study(
    "Ingram and others, 2024", "10.1007/s40279-024-02143-9",
    "Up to ten minutes a week for each muscle helps. This is about half of it.")
  static let spread = Study(
    "Schoenfeld and others, 2019", "10.1080/02640414.2018.1555906",
    "The same sets give the same growth, whatever number of days they are spread over.")
  static let balance = Study(
    "Sherrington and others, 2020", "10.1136/bjsports-2019-101512",
    "Programmes of balance exercise gave about a quarter fewer falls from the age of 60. A minute on each leg is our own judgement."
  )
  static let often = Study(
    "WHO, 2020", "10.1136/bjsports-2020-102955",
    "From 65, balance and strength on three days a week or more.")
  private static let range = Study(
    "Alizadeh and others, 2023", "10.1007/s40279-022-01804-x",
    "Lifting weights makes you about as flexible as stretching.")
  static let all = [volume, less, heavy, few, fast, spread, stretching, balance, often, range]
}
