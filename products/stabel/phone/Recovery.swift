import Charts
import SwiftUI
import WeatherKit

/// What makes room for the training to work: which muscles are rested, sleep, and what hurts.
struct Recovery: View {
  private let store = Store.shared
  private let kitchen = Kitchen.shared
  @Environment(\.scenePhase) private var phase
  @Environment(\.accessibilityReduceMotion) private var calm
  @State private var pain = false
  /// Where the office is, as a `Spot.Point`. It is no place to train, so it is not one of those.
  @AppStorage("office") private var office: Data?
  @AppStorage("dressesForWeather") private var dressesForWeather = false
  /// Where the phone was when the page was opened. It is only looked up when that is allowed.
  @State private var here: Spot.Point?
  @State private var figure = Company(rested: Store.shared.log.ready)
  private var isAtOffice: Bool {
    guard let here, let office, let point = try? JSONDecoder().decode(Spot.Point.self, from: office)
    else { return false }
    return here.distance(to: point) < 200
  }
  var body: some View {
    List {
      if let problem = kitchen.problem {
        Label(problem, systemImage: "exclamationmark.triangle.fill")
      }
      Rested(isAtOffice: isAtOffice, here: here, figure: $figure)
      if store.log.isEasy(at: .now),
        let easy = store.log.changes.last(where: {
          if case .easyWeek = $0.kind { $0.answer == .yes } else { false }
        })
      {
        Section { ChangeRow(change: easy) }
      }
      if Shown.recovery.isOn, Health.isThere || kitchen.body.isRecoveryAsked {
        Nights().listRowSeparator(.hidden)
      }
      Hurting { pain = true }
      if Shown.poses.isOn {
        HereRow(
          name: "Sit at a desk at the office", note: "The office is where this is turned on.",
          isOn: office != nil
        ) { point in
          office = point.flatMap { try? JSONEncoder().encode($0) }
          here = point ?? here
        }
        HereRow(
          name: "Dress for the weather",
          note: Outside.shared.isMissing
            ? "The weather was not found. The body dresses for the season."
            : "Apple Weather gets the location to about 10 km. Without it the body dresses for the season.",
          isOn: dressesForWeather, source: dressesForWeather ? Outside.shared.source : nil
        ) { point in
          dressesForWeather = point != nil
          guard let point else { return Outside.shared.forget() }
          here = point
          Task { await Outside.shared.look(at: point) }
        }
      }
    }
    .listSectionSpacing(22)
    .navigationTitle("Recovery")
    .sheet(isPresented: $pain) { PainSheet() }
    .task(id: phase) {
      guard phase == .active, Shown.poses.isOn else { return }
      let found = try? await Here.find()
      guard !Task.isCancelled else { return }
      here = found ?? here
      if dressesForWeather { await Outside.shared.look(at: found) }
    }
    .task(id: phase) {
      guard phase == .active, Shown.poses.isOn, !calm else { return }
      while (try? await Task.sleep(for: .seconds(.random(in: 15...20)))) != nil {
        if !figure.isUp { figure.change(rested: store.log.ready) }
      }
    }
    .onDisappear { figure.startOver(rested: store.log.ready) }
  }
}

extension Log {
  /// How many of the muscles are rested, from none to all.
  fileprivate var ready: Double {
    let all = Muscle.trained
    return Double(all.filter { $0.hours(self) == 0 }.count) / Double(max(1, all.count))
  }
}

/// A switch that needs to know where the phone is when it is turned on.
private struct HereRow: View {
  var name: String, note: String, isOn: Bool
  var source: WeatherAttribution?
  /// Gets the place, or nil when it is turned off.
  var turn: (Spot.Point?) -> Void
  @Environment(\.openURL) private var open
  @State private var finding = false
  @State private var problem: String?
  var body: some View {
    Section {
      Toggle(name, isOn: saved).tint(.brandText).disabled(finding)
      if let source {
        Outside.Source(of: source)
        Text("The clothes are chosen from modified Apple Weather data.")
          .font(.sans(15, .subheadline)).foregroundStyle(.secondary)
      }
      if let problem {
        Button(problem) { open(URL(string: UIApplication.openSettingsURLString)!) }
      }
    } footer: {
      Text(note).foregroundStyle(.secondary)
    }
  }
  private var saved: Binding<Bool> {
    Binding {
      isOn || finding
    } set: { on in
      problem = nil
      guard on else { return turn(nil) }
      finding = true
      Task {
        do throws(Here.Problem) {
          turn(try await Here.find(asks: true))
        } catch {
          problem = error.text
        }
        finding = false
      }
    }
  }
}

/// The muscles by when they can be trained hard again.
private struct Rested: View {
  var isAtOffice: Bool, here: Spot.Point?
  @Binding var figure: Company
  private let store = Store.shared
  var body: some View {
    let log = store.log
    let all = Muscle.trained.map { (muscle: $0, hours: $0.hours(log)) }
    let tired = all.filter { $0.hours > 0 }.sorted { $0.hours < $1.hours }
    let ready = all.filter { $0.hours == 0 }.map(\.muscle.name)
    let rested = log.rested(at: .now)
    if Shown.body.isOn {
      Section {
        let isBehind = tired.first?.muscle.isBehind == true
        TimelineView(.everyMinute) { time in
          let isAlive = Shown.poses.isOn
          let resting = isAlive ? Resting.now(time.date, atOffice: isAtOffice) : nil
          let pose =
            isAlive && !figure.isUp ? resting?.pose(isBehind: isBehind) ?? figure.pose : nil
          let change = {
            if !figure.isUp { figure.isUp = true } else { figure.startOver(rested: log.ready) }
          }
          Stage(
            Dictionary(
              uniqueKeysWithValues: Muscle.all.flatMap(\.parts).map {
                ($0, Color.gray.mix(with: .recovery, by: 0.1 + rested[$0, default: 1] * 0.9))
              }), turn: pose?.turn ?? (isBehind ? 2.75 : 0.35), idle: pose,
            wear: pose == nil
              ? []
              : figure.clothes(
                for: Outfit(at: time.date, resting, here, log), inSun: isSunny(time.date)),
            hour: isAlive ? Daylight(at: time.date, here, dark: false) : nil,
            rouse: isAlive ? change : nil
          )
          .accessibilityValue(pose?.name ?? "")
          .accessibilityActions {
            if isAlive {
              Button(
                pose != nil ? "Stand up" : resting == nil ? "Strike a pose" : "Go back",
                action: change)
            }
          }
        }.frame(height: 280).padding(.horizontal, 36).padding(.vertical, 12)
          .listRowBackground(Color.clear)
      } header: {
        head(ready.count, of: all.count)
      } footer: {
        if Shown.poses.isOn, !figure.isUp {
          Text("Tap the body to see the muscles.").foregroundStyle(.secondary)
        }
      }
    }
    Section {
      if !ready.isEmpty {
        row(
          .symbol("checkmark", .recovery),
          ready.count == all.count ? "All muscles" : ready.formatted(.list(type: .and)), "Rested")
      }
      ForEach(tired, id: \.muscle.name) { one in
        row(.muscle(one.muscle.name), one.muscle.name, "Rested in \(one.hours) h", .near)
      }
    } header: {
      if !Shown.body.isOn { head(ready.count, of: all.count) }
    } footer: {
      Text("Our own estimate from the sets of the last ten days.").foregroundStyle(.secondary)
    }.listRowSeparator(.hidden)
  }
  private func isSunny(_ date: Date) -> Bool {
    here.map { Sun.height(at: date, $0) > 0 }
      ?? (7..<20 ~= Calendar.current.component(.hour, from: date))
  }
  private func head(_ rested: Int, of all: Int) -> some View {
    Head("figure", "Muscles", "\(rested) of \(all) rested")
  }
  private func row(_ mark: Mark, _ name: String, _ when: String, _ status: Status? = nil)
    -> some View
  {
    IconRow {
      Icon(mark, size: 44, status: status)
      VStack(alignment: .leading, spacing: 1) {
        Text(name).fontWeight(.medium)
        Text(when).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
      }
    }.accessibilityElement(children: .combine)
  }
}

/// What still hurts, until it is gone.
struct Hurting: View {
  /// Opens the page for a new pain. Without it, nothing is shown when nothing hurts.
  var add: (() -> Void)?
  private let store = Store.shared
  var body: some View {
    if add != nil || !store.log.hurting.isEmpty {
      Section {
        ForEach(store.log.hurting, id: \.key) { pain in
          HStack(spacing: 12) {
            Icon(pain.mark, size: 44, status: .near)
            VStack(alignment: .leading, spacing: 1) {
              Text(pain.name).fontWeight(.medium)
              Text(pain.level.name).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
            }
            Spacer()
            Button("Pain is gone") { withAnimation { store.healed(pain) } }
              .buttonStyle(.bordered).tint(.primary)
          }
        }
        if let add { Button("Add pain", systemImage: "bandage", action: add).tint(.primary) }
      } header: {
        Head("bandage.fill", "Take care")
      } footer: {
        if add != nil {
          Text("Pain lowers the weight or leaves the exercise out for up to seven days.")
            .foregroundStyle(.secondary)
        }
      }
    }
  }
}

/// Sleep, pulse and variation, as Apple Health has them.
private struct Nights: View {
  @Environment(\.dynamicTypeSize) private var size
  private let kitchen = Kitchen.shared
  /// The time of day, from the hours after six in the evening.
  private func clock(_ hours: Double) -> String {
    (Calendar.current.startOfDay(for: .now) + (hours + 18) * 3600)
      .formatted(date: .omitted, time: .shortened)
  }
  var body: some View {
    let vitals = kitchen.body
    let calendar = Calendar.current
    let today = calendar.startOfDay(for: .now)
    let first = calendar.date(byAdding: .day, value: -6, to: today)!
    let tomorrow = calendar.date(byAdding: .day, value: 1, to: today)!
    let sleep = vitals.sleep.days.filter { $0.date >= first && $0.date < tomorrow }
    let known = Set(sleep.map { calendar.startOfDay(for: $0.date) })
    let missing = (0..<7).map { calendar.date(byAdding: .day, value: $0, to: first)! }
      .filter { !known.contains($0) }
    let slept = vitals.sleep.average(7, at: .now, withToday: true)
    let pulse = vitals.pulse.average(7, at: .now)
    let variation = vitals.variation.average(7, at: .now)
    return Section {
      if !vitals.isRecoveryAsked {
        Button("Read from Apple Health", systemImage: "square.and.arrow.down") {
          Task { await kitchen.connect(.recovery) }
        }.tint(.primary)
      } else if slept == nil && pulse == nil && variation == nil && sleep.isEmpty {
        Text(
          "Apple Health gave nothing. Wear the watch at night, or see what is shared in Settings, under Privacy and Security, Health."
        ).foregroundStyle(.secondary)
      } else {
        if !sleep.isEmpty {
          Text("Line: 7 h, the least for most adults").font(.sans(13, .caption)).foregroundStyle(
            .secondary)
          Chart {
            ForEach(sleep) { night in
              BarMark(
                x: .value("Night", night.date, unit: .day), y: .value("Hours", night.value),
                width: 22
              ).foregroundStyle(
                Calendar.current.isDateInToday(night.date)
                  ? Color.recovery : Color.secondary.opacity(0.6)
              ).cornerRadius(5)
            }
            RuleMark(y: .value("Least", 7)).foregroundStyle(.primary)
              .lineStyle(.init(lineWidth: 1.5, dash: [3, 4]))
          }
          .accessibilityLabel("Sleep, hours a night")
          .dynamicTypeSize(...DynamicTypeSize.accessibility2)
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
          }
          .chartXScale(
            domain: first...tomorrow
          )
          .chartYScale(domain: 0...max(9, sleep.map(\.value).max() ?? 9))
          .chartYAxis {
            if !size.isAccessibilitySize {
              AxisMarks(values: [0, 4, 8]) {
                AxisValueLabel().font(.sans(12, .caption)).foregroundStyle(Color.grey)
              }
            }
          }.frame(height: 110)
        }
        Facts {
          if let slept {
            Fact(.topic(.sleep), slept.hours, "Sleep", slept < 7 ? .near : .good)
          }
          if let pulse {
            Fact(
              .topic(.heart), pulse.formatted(.number.precision(.fractionLength(0))), "Pulse",
              vitals.pulse.usual(at: .now).map { pulse > $0.upperBound ? .near : .good })
          }
          if let variation {
            Fact(
              .symbol("waveform.path.ecg", .heart),
              variation.formatted(.number.precision(.fractionLength(0))) + " ms", "Variation",
              vitals.variation.usual(at: .now).map { variation < $0.lowerBound ? .near : .good })
          }
        }
        if let spread = vitals.bed.spread(at: .now),
          let bed = vitals.bed.average(14, at: .now, withToday: true)
        {
          IconRow {
            Icon(
              .symbol("moon.fill", .recovery), size: 44,
              status: spread > Diary.irregular ? .near : .good)
            VStack(alignment: .leading, spacing: 1) {
              Text("Asleep at \(clock(bed))").fontWeight(.medium)
              Text("Most nights within \(Int((spread * 60).rounded())) min of that, last 14 days")
                .font(.sans(15, .subheadline)).foregroundStyle(.secondary)
            }
          }.accessibilityElement(children: .combine)
        }
      }
    } header: {
      let note = missing.isEmpty ? "7 nights" : "\(known.count) of 7 nights"
      let label =
        if !vitals.isRecoveryAsked { "Sleep and pulse" } else if missing.count == 1 {
          "Sleep and pulse, \(note), no data for \(missing[0].formatted(.dateTime.weekday(.wide)))"
        } else { "Sleep and pulse, \(note)" }
      Head("bed.double.fill", "Sleep and pulse", vitals.isRecoveryAsked ? note : nil)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
    }
  }
}
