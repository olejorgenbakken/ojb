import Charts
import SwiftUI

/// An icon, its value, and one word for what it is.
struct Fact: View {
  var mark: Mark, value: String, name: String
  var status: Status?
  init(_ mark: Mark, _ value: String, _ name: String, _ status: Status? = nil) {
    self.mark = mark
    self.value = value
    self.name = name
    self.status = status
  }
  var body: some View {
    VStack(spacing: 6) {
      Icon(mark, size: 38, status: status)
      VStack(spacing: 0) {
        Text(value).font(.sans(17, .body, bold: true)).monospacedDigit().lineLimit(1)
          .minimumScaleFactor(0.8)
        Text(name).font(.sans(12, .caption)).foregroundStyle(.secondary).lineLimit(1)
      }
    }
    .frame(maxWidth: .infinity)
    .accessibilityElement(children: .ignore).accessibilityLabel("\(name), \(value)")
  }
}
struct Sign: View {
  var name: String
  init(_ name: String) { self.name = name }
  var body: some View {
    Image(systemName: name).font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
      .accessibilityHidden(true)
  }
}
struct Head: View {
  var icon: String, name: String, note: String?
  init(_ icon: String, _ name: String, _ note: String? = nil) {
    self.icon = icon
    self.name = name
    self.note = note
  }
  var body: some View {
    HStack(spacing: 8) {
      Image(systemName: icon).font(.body.weight(.medium)).foregroundStyle(.primary)
      Text(name).font(.sans(20, .title3, bold: true)).foregroundStyle(.primary)
      Spacer()
      if let note { Text(note).font(.sans(15, .subheadline)).foregroundStyle(.secondary) }
    }.textCase(nil)
  }
}
/// One thing in the day, tied to the ones before and after it. The reason is one tap away.
struct Step<Side: View>: View {
  var mark: Mark, time: String?, name: String, why: [(String, String)] = []
  var solid = false, first = false, last = false, status: Status?
  @ViewBuilder var side: Side
  @State private var open = false
  var body: some View {
    HStack(alignment: .top, spacing: 14) {
      Icon(mark, size: 44, solid: solid, status: status)
        .padding(.vertical, 8)
        .background {
          VStack(spacing: 44) {
            Rectangle().fill(first ? .clear : .primary.opacity(0.18)).frame(width: 3)
            Rectangle().fill(last ? .clear : .primary.opacity(0.18)).frame(width: 3)
          }
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .background(alignment: .bottom) {
          if !last && open {
            Rectangle().fill(.primary.opacity(0.18)).frame(width: 3).padding(.top, 60)
          }
        }
      VStack(alignment: .leading, spacing: 8) {
        HStack {
          VStack(alignment: .leading, spacing: 1) {
            Text(name).fontWeight(.medium).lineLimit(2)
            if let time {
              Text(time).font(.sans(15, .subheadline)).monospacedDigit().foregroundStyle(.secondary)
            }
          }
          Spacer(minLength: 8)
          side
        }.frame(minHeight: 60)
        if open {
          HStack(spacing: 18) { ForEach(why, id: \.1) { Label($0.1, systemImage: $0.0) } }
            .labelIconToTitleSpacing(6).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
            .padding(.bottom, 12)
        }
      }
    }
    .contentShape(.rect).onTapGesture { if !why.isEmpty { withAnimation { open.toggle() } } }
    .listRowInsets(.init(top: 0, leading: 16, bottom: 0, trailing: 16)).listRowSeparator(.hidden)
  }
}
/// Logs a meal. The plus becomes a tick before the row moves.
struct LogButton: View {
  var log: () -> Void
  @State private var done = false
  var body: some View {
    Button {
      withAnimation {
        done = true
      } completion: {
        withAnimation { log() }
      }
    } label: {
      Label("Log", systemImage: done ? "checkmark" : "plus").labelStyle(.iconOnly).fontWeight(
        .semibold
      ).contentTransition(.symbolEffect(.replace)).frame(width: 20, height: 22)
    }
    .buttonStyle(.borderedProminent).buttonBorderShape(.circle).foregroundStyle(Color.onGo)
    .sensoryFeedback(.success, trigger: done)
  }
}

struct Today: View {
  @Environment(Model.self) private var model
  @State private var pain = false
  @State private var log = false
  @State private var shown: String?
  var body: some View {
    NavigationStack {
      List {
        Section {
          HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
              Text("Chest and arms").font(.sans(30, .title, bold: true)).fixedSize(
                horizontal: false, vertical: true)
              Label("58 min", systemImage: "timer").labelIconToTitleSpacing(6).foregroundStyle(
                .secondary)
            }
            Spacer(minLength: 8)
            Stage(
              [
                "chest": .go, "biceps": .go, "triceps": .go,
                "deltoids": .go.mix(with: .gray, by: 0.6),
              ], turn: 0.45, above: 0
            ).frame(width: 190, height: 230)
          }.listRowSeparator(.hidden).listRowInsets(.vertical, 0)
          ScrollView(.horizontal) {
            HStack(spacing: 8) {
              ForEach(Array(Move.today.enumerated()), id: \.offset) { _, move in
                Button {
                  shown = move.name
                } label: {
                  Still(name: move.name, width: 84)
                }.buttonStyle(.plain).accessibilityLabel(move.name)
              }
            }.padding(.horizontal, 20)
          }.scrollIndicators(.hidden).listRowInsets(.horizontal, 0).listRowSeparator(.hidden)
          HStack {
            Fact(.topic(.sleep), "7:40", "Sleep", .good)
            Fact(.topic(.heart), "54", "Pulse", .good)
            Fact(.muscle("Chest"), "98%", "Rested", .good)
            Sign("arrow.right")
            Fact(.topic(.training), "+\(2.5.formatted()) kg", "Bench")
          }.listRowSeparator(.hidden)
          Button {
            model.training = true
          } label: {
            Label("Start", systemImage: "play.fill").font(.sans(19, .headline, bold: true)).frame(
              maxWidth: .infinity
            ).padding(.vertical, 6)
          }.buttonStyle(.borderedProminent).foregroundStyle(Color.onGo)
        }
        Section {
          Step(
            mark: .topic(.training), time: "17:00", name: "Chest and arms",
            why: [("calendar", "Free until 18:15")], first: true
          ) {}
          ForEach(model.next) { meal in
            Step(
              mark: .meal(meal.food), time: meal.time,
              name: meal.name.components(separatedBy: ",")[0],
              why: [
                ("target", "\(meal.protein) of \(model.proteinLeft) g protein"),
                ("repeat", "Mondays"),
              ]
            ) { LogButton { model.log(meal) } }
          }
          Step(
            mark: .topic(.sleep), time: "23:00", name: "Sleep",
            why: [("dumbbell.fill", "Legs tomorrow"), ("bed.double.fill", "4% weaker under 6 h")],
            last: true
          ) {}
        } header: {
          Head("calendar.day.timeline.left", "Next")
        }
        Section {
          Step(
            mark: .muscle("Low back"), time: "Fewer sets this week", name: "Back",
            why: [("arrow.up.right", "35% in 2 weeks"), ("repeat", "12 sets")], first: true,
            last: true, status: .near
          ) {
            VStack(alignment: .trailing, spacing: 6) {
              Text("94%").fontWeight(.semibold)
              Gauge(value: 0.94) {}.gaugeStyle(.accessoryLinearCapacity).tint(.yellow).frame(
                width: 76)
            }.accessibilityElement(children: .ignore).accessibilityLabel(
              "Back load, 94% of the limit")
          }
        } header: {
          Head("gauge.with.needle", "Take care")
        }
        Section {
          NavigationLink {
            BodyPage()
          } label: {
            GoalChart()
          }.listRowSeparator(.hidden)
          Balance()
        } header: {
          Head("flag.fill", "85 kg", "18 March")
        }
      }
      .listSectionSpacing(22)
      .navigationTitle("Today")
      .toolbar {
        Button("Pain", systemImage: "bandage") { pain = true }.tint(.primary)
        Button("Changes", systemImage: "clock.arrow.circlepath") { log = true }.tint(.primary)
      }
      .sheet(item: $shown) { HowTo(move: .named($0)) }
      .sheet(isPresented: $pain) { Pain() }
      .sheet(isPresented: $log) { Changes() }
      .onAppear {
        if ProcessInfo.processInfo.arguments.contains("-pain") { pain = true }
        shown = UserDefaults.standard.string(forKey: "how")
        if ProcessInfo.processInfo.arguments.contains("-changes") { log = true }
      }
    }
  }
}

/// Eaten minus burned is what moves the weight.
struct Balance: View {
  var body: some View {
    HStack {
      Fact(.topic(.food), "2 390", "Eaten")
      Sign("minus")
      Fact(.topic(.burned), "2 850", "Burned")
      Sign("arrow.right")
      Fact(.topic(.weight), "−\(0.45.formatted()) kg", "A week", .less)
    }.padding(.vertical, 4)
  }
}

struct GoalChart: View {
  var body: some View {
    Chart {
      ForEach(Model.weight) {
        LineMark(
          x: .value("Day", $0.date), y: .value("Trend", $0.trend), series: .value("", "trend"))
      }
      .foregroundStyle(Color.cyan).lineStyle(.init(lineWidth: 3.5, lineCap: .round))
      ForEach(Model.forecast) {
        LineMark(
          x: .value("Day", $0.date), y: .value("Forecast", $0.value), series: .value("", "forecast")
        )
      }
      .foregroundStyle(.secondary).lineStyle(.init(lineWidth: 2, dash: [3, 5]))
      PointMark(x: .value("Day", Model.forecast[1].date), y: .value("Goal", 85)).foregroundStyle(
        .clear
      )
      .annotation(position: .overlay) { Image(systemName: "flag.fill").font(.subheadline) }
      PointMark(x: .value("Day", Date.now), y: .value("Now", 90.2)).foregroundStyle(Color.cyan)
        .symbolSize(100)
        .annotation(position: .topTrailing) {
          Text(90.2.formatted()).font(.sans(17, .body, bold: true))
        }
    }
    .chartYScale(domain: 84...96).chartYAxis(.hidden)
    .chartXAxis {
      AxisMarks(values: .stride(by: .month)) {
        AxisValueLabel(format: .dateTime.month(.abbreviated)).font(.sans(12, .caption))
      }
    }
    .frame(height: 130)
  }
}

struct Training: View {
  @Environment(Model.self) private var model
  @State private var picked = "Chest"
  @State private var at: Int?
  @State private var path = NavigationPath()
  private var muscle: Muscle { Muscle.all.first { $0.name == picked }! }
  var body: some View {
    NavigationStack(path: $path) {
      List {
        Section {
          Stage(
            Muscle.ready.mapValues { Color.gray.mix(with: .go, by: 0.1 + $0 * 0.9) },
            edge: muscle.parts, turn: picked == "Back" ? 2.75 : 0.35
          ) { name, _ in
            if let hit = Muscle.all.first(where: { $0.parts.contains(name) }) {
              withAnimation { picked = hit.name }
            }
          }.frame(height: 340).padding(36).listRowInsets(.horizontal, 0).listRowSeparator(.hidden)
            .listRowInsets(.vertical, 0)
          HStack(spacing: 0) {
            ForEach(Muscle.all) { muscle in
              Button {
                withAnimation { picked = muscle.name }
              } label: {
                Icon(.muscle(muscle.name), size: 44).padding(3).overlay {
                  if picked == muscle.name { Circle().stroke(.primary, lineWidth: 2.5) }
                }
              }.buttonStyle(.plain).frame(maxWidth: .infinity).accessibilityLabel(muscle.name)
                .accessibilityAddTraits(picked == muscle.name ? .isSelected : [])
            }
          }.listRowSeparator(.hidden)
        }.listRowBackground(Color.clear)
        Section {
          HStack {
            Text(picked).font(.sans(28, .title, bold: true)).contentTransition(.opacity)
            Spacer()
          }.listRowSeparator(.hidden)
          HStack {
            Fact(
              .symbol(
                muscle.ready > 0.8
                  ? "battery.100percent"
                  : muscle.ready > 0.4 ? "battery.50percent" : "battery.25percent",
                muscle.ready > 0.8 ? .go : .yellow),
              muscle.ready > 0.8 ? "Now" : muscle.ready > 0.4 ? "Tomorrow" : "Thursday", "Rested")
            Fact(
              .symbol("repeat", .go), "\(muscle.sets)",
              "of \(muscle.range.lowerBound)–\(muscle.range.upperBound) sets",
              muscle.range.contains(muscle.sets) ? .good : .less)
            Fact(
              .symbol("chart.line.uptrend.xyaxis", .go),
              "+\(Int(muscle.best.last! - muscle.best.first!)) kg", "8 weeks")
          }.listRowSeparator(.hidden)
          VStack(alignment: .leading, spacing: 10) {
            HStack {
              Text(muscle.lift)
              Spacer()
              Text(
                "\(Int(muscle.best[at.flatMap { muscle.best.indices.contains($0) ? $0 : nil } ?? 7])) kg"
              ).font(.sans(17, .body, bold: true)).contentTransition(.numericText())
            }
            Chart(Array(muscle.best.enumerated()), id: \.offset) { week, kg in
              LineMark(x: .value("Week", week), y: .value("kg", kg)).foregroundStyle(Color.go)
                .lineStyle(.init(lineWidth: 3.5, lineCap: .round))
              if week == at ?? 7 {
                PointMark(x: .value("Week", week), y: .value("kg", kg)).foregroundStyle(Color.go)
                  .symbolSize(110)
              }
            }
            .chartXSelection(value: $at).chartXAxis(.hidden).chartXScale(domain: 0...7.2)
            .chartYScale(domain: (muscle.best.min()! - 2)...(muscle.best.max()! + 2))
            .chartYAxis {
              AxisMarks(values: .automatic(desiredCount: 3)) {
                AxisGridLine()
                AxisValueLabel().font(.sans(12, .caption))
              }
            }
            .frame(height: 120)
          }
          NavigationLink(value: Place.library(picked)) {
            Label("Exercises", systemImage: "list.bullet")
          }
        }
        Section {
          Chart(Muscle.all) { muscle in
            BarMark(
              xStart: .value("From", muscle.range.lowerBound),
              xEnd: .value("To", muscle.range.upperBound), y: .value("Muscle", muscle.name),
              height: 24
            ).foregroundStyle(.primary.opacity(0.13)).cornerRadius(6)
            BarMark(
              xStart: .value("Zero", 0), xEnd: .value("Sets", muscle.sets),
              y: .value("Muscle", muscle.name), height: 10
            ).foregroundStyle(muscle.range.contains(muscle.sets) ? Color.go : Color.secondary)
              .cornerRadius(5)
          }
          .chartYAxis {
            AxisMarks(preset: .aligned, position: .leading) {
              AxisValueLabel().font(.sans(15, .subheadline)).foregroundStyle(.primary)
            }
          }
          .chartXAxis(.hidden).frame(height: 210).listRowSeparator(.hidden)
          HStack {
            ForEach(
              [
                ("Mon", "Chest", true), ("Tue", "Back", true), ("Thu", "Legs", false),
                ("Fri", "Shoulders", false), ("Sat", "Arms", false),
              ], id: \.0
            ) { day, name, done in
              VStack(spacing: 6) {
                Icon(.muscle(name), size: 46, status: done ? .good : nil).opacity(done ? 1 : 0.75)
                Text(day).font(.sans(13, .caption)).foregroundStyle(.secondary)
              }.frame(maxWidth: .infinity).accessibilityElement(children: .ignore)
                .accessibilityLabel("\(day), \(name), \(done ? "done" : "planned")")
            }
          }
        } header: {
          Head("calendar", "Week", "46 of 62 sets")
        }
        Section {
          let load: [Double] = [61, 64, 62, 66, 68, 65, 71, 74]
          Chart(Array(load.enumerated()), id: \.offset) { week, value in
            AreaMark(
              x: .value("Week", week), yStart: .value("Low", value * 0.84),
              yEnd: .value("High", value * 1.14)
            ).foregroundStyle(.primary.opacity(0.13)).interpolationMethod(.monotone)
            LineMark(x: .value("Week", week), y: .value("Load", value)).foregroundStyle(Color.go)
              .lineStyle(.init(lineWidth: 3.5, lineCap: .round))
          }.chartXAxis(.hidden).chartYAxis(.hidden).chartYScale(domain: 45...88).frame(height: 100)
            .listRowSeparator(.hidden)
          HStack {
            Fact(.symbol("figure.stand", .go), "71%", "All", .good)
            Fact(.muscle("Low back"), "94%", "Back", .near)
            Fact(.muscle("Shoulders"), "62%", "Shoulders", .good)
            Fact(.muscle("Knees"), "48%", "Knees", .good)
          }
        } header: {
          Head("gauge.with.needle", "Load", "8 weeks")
        }
      }
      .listSectionSpacing(22)
      .navigationTitle("Training")
      .opensExercises()
      .task {
        await Library.shared.load()
        let start = UserDefaults.standard
        if let id = start.string(forKey: "exercise"),
          let exercise = Library.shared.all.first(where: { $0.id == id })
        {
          path.append(Place.exercise(exercise))
        } else if let muscle = start.string(forKey: "library") {
          path.append(Place.library(muscle == "all" ? nil : muscle))
        }
      }
    }
  }
}

struct Food: View {
  @Environment(Model.self) private var model
  @State private var adding = ProcessInfo.processInfo.arguments.contains("-add")
  private let week: [(String, Int, Int)] = [
    ("Tue", 2410, 2480), ("Wed", 2260, 2280), ("Thu", 2470, 2480), ("Fri", 2690, 2480),
    ("Sat", 2170, 2175), ("Sun", 2170, 2175),
  ]
  var body: some View {
    NavigationStack {
      List {
        Section {
          VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
              Text(model.kcalLeft, format: .number).font(.sans(52, .largeTitle, bold: true))
                .contentTransition(.numericText())
              Text("kcal left").foregroundStyle(.secondary)
              Spacer()
              HStack(spacing: 6) {
                Icon(.topic(.training), size: 28)
                Text("+200").font(.sans(15, .subheadline, bold: true))
              }
              .accessibilityElement(children: .ignore).accessibilityLabel(
                "200 more, because you train today")
            }
            HStack(spacing: 16) {
              macro("Protein", model.proteinLeft, 175)
              macro("Carbs", 118, 280)
              macro("Fat", 41, 73)
            }
          }.listRowSeparator(.hidden)
        }
        Section {
          ForEach(meals) { meal in
            let planned = model.next.contains { $0.id == meal.id }
            step(meal, planned)
          }
        } header: {
          Head("clock", "Today")
        }
        Section {
          Chart {
            ForEach(week, id: \.0) { day, eaten, target in
              BarMark(x: .value("Day", day), y: .value("Eaten", eaten), width: 22).foregroundStyle(
                day == "Fri" ? Color.yellow : Color.secondary.opacity(0.6)
              ).cornerRadius(5)
              RectangleMark(
                x: .value("Day", day), y: .value("Target", target), width: 34, height: 3
              ).foregroundStyle(.primary)
            }
            BarMark(x: .value("Day", "Now"), y: .value("Eaten", 2480 - model.kcalLeft), width: 22)
              .foregroundStyle(Color.orange).cornerRadius(5)
            RectangleMark(x: .value("Day", "Now"), y: .value("Target", 2480), width: 34, height: 3)
              .foregroundStyle(.primary)
          }
          .chartYAxis(.hidden).chartXAxis {
            AxisMarks { AxisValueLabel().font(.sans(12, .caption)) }
          }.frame(height: 150).listRowSeparator(.hidden)
          HStack {
            Fact(.topic(.food), "+210", "Fri", .more)
            Sign("arrow.right")
            Fact(.topic(.food), "−105", "Sat", .less)
            Fact(.topic(.food), "−105", "Sun", .less)
            Sign("arrow.right")
            Fact(.topic(.weight), "On pace", "Week", .good)
          }
        } header: {
          Head("calendar", "Week")
        }
      }
      .listSectionSpacing(22)
      .navigationTitle("Food")
      .toolbar {
        Button("Scan", systemImage: "barcode.viewfinder") {}.tint(.primary)
        Button("Add food", systemImage: "plus") { adding = true }.tint(.primary)
      }
      .sheet(isPresented: $adding) { AddFood().environment(model) }
    }
  }
  private var meals: [Meal] { model.next.reversed() + model.eaten }
  private func step(_ meal: Meal, _ planned: Bool) -> some View {
    Step(
      mark: .meal(meal.food), time: meal.time, name: meal.name, solid: !planned,
      first: meal.id == meals.first?.id, last: meal.id == meals.last?.id,
      status: planned ? nil : .good
    ) {
      Text("\(meal.kcal)").monospacedDigit().foregroundStyle(planned ? .secondary : .primary)
      if planned { LogButton { model.log(meal) } }
    }
    .swipeActions { Button("Swap", systemImage: "arrow.left.arrow.right") {} }
  }
  private func macro(_ name: String, _ left: Int, _ all: Int) -> some View {
    VStack(alignment: .leading, spacing: 6) {
      HStack(alignment: .firstTextBaseline) {
        Text(name).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
        Spacer(minLength: 0)
        Text("\(left)").font(.sans(17, .body, bold: true))
      }
      ProgressView(value: Double(all - left), total: Double(all)).tint(.orange)
    }.accessibilityElement(children: .ignore).accessibilityLabel("\(name), \(left) grams left")
  }
}

/// What is usually eaten at this hour comes first. Searching is for the rest.
struct AddFood: View {
  @Environment(Model.self) private var model
  @Environment(\.dismiss) private var dismiss
  @State private var search = ""
  private static let usual = [
    Meal(time: "Now", food: .snack, name: "Skyr and banana", kcal: 260, protein: 24),
    Meal(time: "Now", food: .evening, name: "Cottage cheese and berries", kcal: 230, protein: 26),
    Meal(time: "Now", food: .lunch, name: "Chicken wrap", kcal: 620, protein: 44),
  ]
  private static let rest = [
    Meal(time: "Now", food: .breakfast, name: "Oatmeal with milk", kcal: 340, protein: 16),
    Meal(time: "Now", food: .dinner, name: "Salmon, potatoes, broccoli", kcal: 690, protein: 46),
    Meal(time: "Now", food: .snack, name: "Protein bar", kcal: 205, protein: 20),
    Meal(time: "Now", food: .snack, name: "Apple", kcal: 80, protein: 0),
  ]
  private var found: [Meal] {
    search.isEmpty
      ? Self.usual : (Self.usual + Self.rest).filter { $0.name.localizedStandardContains(search) }
  }
  var body: some View {
    NavigationStack {
      List {
        Section {
          ForEach(found) { meal in
            HStack(spacing: 12) {
              Icon(.meal(meal.food), size: 44)
              VStack(alignment: .leading, spacing: 2) {
                Text(meal.name).fontWeight(.medium)
                Text("\(meal.kcal) kcal, \(meal.protein) g protein").font(.sans(15, .subheadline))
                  .foregroundStyle(.secondary)
              }
              Spacer()
              LogButton {
                var eaten = meal
                eaten.time = Date.now.formatted(date: .omitted, time: .shortened)
                model.log(eaten)
                dismiss()
              }
            }
          }
        } header: {
          if search.isEmpty { Head("clock.arrow.circlepath", "Usual now") }
        }
      }
      .overlay { if found.isEmpty { ContentUnavailableView.search(text: search) } }
      .searchable(text: $search, prompt: "Food")
      .navigationTitle("Add food").navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
        ToolbarItem(placement: .primaryAction) {
          Button("Scan", systemImage: "barcode.viewfinder") {}.tint(.primary)
        }
      }
    }
  }
}

struct BodyPage: View {
  @State private var days = 30
  @State private var at: Date?
  private var shown: [Day] { Model.weight.filter { $0.id >= -days } }
  var body: some View {
    let near = at.flatMap { at in
      shown.min { abs($0.date.distance(to: at)) < abs($1.date.distance(to: at)) }
    }
    List {
      Section {
        HStack(alignment: .firstTextBaseline) {
          Text("\((near ?? shown.last!).trend, format: .number.precision(.fractionLength(1))) kg")
            .font(.sans(40, .largeTitle, bold: true)).contentTransition(.numericText())
          Spacer()
          if let near {
            Text(near.date, format: .dateTime.day().month(.wide)).foregroundStyle(.secondary)
          } else {
            Label("85 kg", systemImage: "flag.fill").labelIconToTitleSpacing(6).foregroundStyle(
              .secondary)
          }
        }
        Chart {
          ForEach(shown) {
            PointMark(x: .value("Day", $0.date), y: .value("Weight", $0.value)).foregroundStyle(
              .secondary.opacity(0.5)
            ).symbolSize(18)
          }
          ForEach(shown) {
            LineMark(x: .value("Day", $0.date), y: .value("Trend", $0.trend)).foregroundStyle(
              Color.cyan
            ).lineStyle(.init(lineWidth: 3.5, lineCap: .round))
          }
          if let near { RuleMark(x: .value("Day", near.date)).foregroundStyle(.secondary) }
        }
        .chartXSelection(value: $at).chartYScale(domain: .automatic(includesZero: false))
        .chartYAxis {
          AxisMarks(values: .automatic(desiredCount: 4)) {
            AxisGridLine()
            AxisValueLabel().font(.sans(12, .caption))
          }
        }
        .chartXAxis {
          AxisMarks(values: .automatic(desiredCount: 4)) {
            AxisValueLabel(format: .dateTime.day().month(.abbreviated)).font(.sans(12, .caption))
          }
        }
        .frame(height: 190)
        Picker("Period", selection: $days) {
          Text("7 d").tag(7)
          Text("30 d").tag(30)
          Text("90 d").tag(90)
        }.pickerStyle(.segmented)
        Balance()
      }.listRowSeparator(.hidden)
      Section {
        Chart(Array([7.2, 6.1, 6.8, 5.9, 7.4, 8.1, 7.7].enumerated()), id: \.offset) {
          night, hours in
          BarMark(x: .value("Night", night), y: .value("Hours", hours), width: 22).foregroundStyle(
            night == 6 ? Color.indigo : Color.secondary.opacity(0.6)
          ).cornerRadius(5)
          RuleMark(y: .value("Need", 7.5)).foregroundStyle(.primary).lineStyle(
            .init(lineWidth: 1.5, dash: [3, 4]))
        }.chartXAxis(.hidden).chartXScale(domain: -0.5...6.5).chartYScale(domain: 0...9).chartYAxis
        { AxisMarks(values: [0, 4, 8]) { AxisValueLabel().font(.sans(12, .caption)) } }.frame(
          height: 110)
        HStack {
          Fact(.topic(.sleep), "7:40", "Sleep", .good)
          Fact(.topic(.heart), "54", "Pulse", .good)
          Fact(.symbol("waveform.path.ecg", .pink), "62 ms", "Variation", .good)
          Sign("arrow.right")
          Fact(.topic(.training), "100%", "Weights")
        }
      } header: {
        Head("bed.double.fill", "Recovery", "7 nights")
      }.listRowSeparator(.hidden)
    }
    .listSectionSpacing(22)
    .navigationTitle("Body")
  }
}

struct EffectRow: View {
  var effect: Effect, undo: () -> Void
  var body: some View {
    HStack(spacing: 12) {
      Icon(effect.mark, size: 38)
      if let from = effect.from {
        Text(from).foregroundStyle(.secondary).strikethrough()
        Sign("arrow.right")
      }
      Text(effect.to).fontWeight(.medium)
      Spacer(minLength: 4)
      Button("Undo", systemImage: "arrow.uturn.backward", action: undo).labelStyle(.iconOnly)
        .buttonStyle(.bordered).buttonBorderShape(.circle).tint(.primary)
    }
  }
}

struct Changes: View {
  @Environment(Model.self) private var model
  @Environment(\.dismiss) private var dismiss
  var body: some View {
    NavigationStack {
      List {
        ForEach(model.causes) { cause in
          Section {
            ForEach(cause.effects) { effect in
              EffectRow(effect: effect) {
                withAnimation {
                  let index = model.causes.firstIndex { $0.id == cause.id }!
                  model.causes[index].effects.removeAll { $0.id == effect.id }
                  if model.causes[index].effects.isEmpty { model.causes.remove(at: index) }
                }
              }
            }
          } header: {
            HStack(spacing: 10) {
              Icon(cause.mark, size: 30)
              Text(cause.name).font(.sans(20, .title3, bold: true)).foregroundStyle(.primary)
              Spacer()
              Text(cause.value).font(.sans(15, .subheadline))
            }.textCase(nil)
          }
        }
      }
      .listSectionSpacing(18)
      .navigationTitle("Changes").navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
      }
    }
  }
}

struct Pain: View {
  @Environment(Model.self) private var model
  @Environment(\.dismiss) private var dismiss
  @State private var level = "Moderate"
  @State private var name: String?
  @State private var fixes = [
    Effect(mark: .muscle("Chest"), from: "Bench", to: "Floor press"),
    Effect(mark: .muscle("Arms"), from: "Overhead", to: "Triceps"),
    Effect(mark: .muscle("Shoulders"), from: "10", to: "6 kg lateral raise"),
  ]
  var body: some View {
    NavigationStack {
      List {
        Section {
          Stage(Dictionary(uniqueKeysWithValues: model.sore.map { ($0, Color.red) }), turn: 0.4) {
            muscle, left in
            let paired = !["abs", "lower-back", "neck"].contains(muscle)
            let side = left ? "left " : "right "
            model.sore = paired ? [side + muscle] : [muscle]
            let word =
              [
                "deltoids": "shoulder", "gluteal": "glute", "calves": "calf", "knees": "knee",
                "quadriceps": "thigh", "upper-back": "upper back", "lower-back": "lower back",
              ][muscle] ?? muscle
            withAnimation { name = paired ? (left ? "Left " : "Right ") + word : word.capitalized }
          }.frame(height: 340).padding(36).listRowInsets(.horizontal, 0)
        }.listRowBackground(Color.clear).listRowInsets(.vertical, 0)
        if let name {
          Section {
            Picker("How much", selection: $level) {
              ForEach(["Mild", "Moderate", "Strong"], id: \.self) { Text($0) }
            }.pickerStyle(.segmented).listRowSeparator(.hidden)
            if level == "Strong" {
              Label("Have it examined. Training here is off.", systemImage: "stethoscope")
            } else if name.hasSuffix("shoulder") {
              ForEach(fixes) { fix in
                EffectRow(effect: fix) { withAnimation { fixes.removeAll { $0.id == fix.id } } }
              }
            }
          } header: {
            Head("bandage.fill", name, "7 days")
          }
        }
      }
      .navigationTitle("Pain").navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .confirmationAction) { Button(role: .confirm) { dismiss() } }
      }
      .onAppear {
        if ProcessInfo.processInfo.arguments.contains("-pain") {
          model.sore = ["left deltoids"]
          name = "Left shoulder"
        }
      }
    }
  }
}

extension String: @retroactive Identifiable { public var id: String { self } }

/// How an exercise is done, what it trains and how it has gone.
struct HowTo: View {
  var move: Move
  @Environment(\.dismiss) private var dismiss
  private static let names = [
    "chest": "Chest", "triceps": "Triceps", "deltoids": "Shoulders", "biceps": "Arms",
    "forearm": "Arms", "quadriceps": "Legs", "gluteal": "Legs", "hamstring": "Legs",
    "adductors": "Legs", "lower-back": "Low back", "trapezius": "Back", "upper-back": "Back",
  ]
  private var main: [String] { Set(move.main.compactMap { Self.names[$0] }).sorted() }
  var body: some View {
    NavigationStack {
      VStack(spacing: 20) {
        Stage(move).frame(maxHeight: .infinity)
        HStack {
          Fact(
            .symbol("arrow.down", .primary), "\(move.lower.formatted()) s",
            move.lower > move.lift ? "Lower" : "Lift")
          Fact(
            .symbol("arrow.up", .primary), "\(move.lift.formatted()) s",
            move.lower > move.lift ? "Lift" : "Lower")
          ForEach(main, id: \.self) {
            Fact(.muscle($0), $0, "Main")
          }
          if let helps = move.helps.compactMap({ Self.names[$0] }).first(where: {
            !main.contains($0)
          }) {
            Fact(.muscle(helps), helps, "Helps")
          }
        }
        HStack {
          Fact(.symbol("clock.arrow.circlepath", .go), "80 × 8", "Monday")
          Sign("arrow.right")
          Fact(.topic(.training), "\(82.5.formatted()) × 8", "Today", .more)
        }
      }
      .padding(.horizontal, 20).padding(.bottom, 20)
      .navigationTitle(move.name).navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
      }
    }
  }
}

/// Every icon there is, for looking at them together.
struct IconSheet: View {
  var body: some View {
    NavigationStack {
      List {
        Section("One symbol, one colour") {
          grid(Topic.allCases.map { (.topic($0), $0.rawValue.capitalized, nil) })
        }
        Section("Exercises show the muscle") {
          grid(
            ["Chest", "Back", "Arms", "Legs", "Shoulders", "Core", "Triceps", "Knees"].map {
              (.muscle($0), $0, nil)
            })
        }
        Section("Food shows the meal") {
          grid(
            [Meals.breakfast, .lunch, .snack, .dinner, .evening].map {
              (.meal($0), $0.rawValue.capitalized, nil)
            })
        }
        Section("State has its own shape") {
          grid([
            (.topic(.sleep), "Good", .good), (.muscle("Low back"), "Near limit", .near),
            (.topic(.food), "Less", .less), (.topic(.food), "More", .more),
          ])
        }
      }.navigationTitle("Icons").navigationBarTitleDisplayMode(.inline)
    }
  }
  private func grid(_ all: [(Mark, String, Status?)]) -> some View {
    LazyVGrid(columns: Array(repeating: GridItem(), count: 4), spacing: 14) {
      ForEach(all, id: \.1) { mark, name, status in
        VStack(spacing: 6) {
          Icon(mark, size: 52, status: status)
          Text(name).font(.caption).foregroundStyle(.secondary)
        }
      }
    }.padding(.vertical, 6)
  }
}
