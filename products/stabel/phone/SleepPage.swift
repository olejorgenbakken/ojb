import Charts
import SwiftUI

/// The way to the figures for sleep and pulse, with how long the nights were.
struct SleepRow: View {
  private let kitchen = Kitchen.shared
  var body: some View {
    let slept = kitchen.body.sleep.average(7, at: .now, withToday: true)
    NavigationLink(value: Place.sleep) {
      IconRow {
        Icon(.topic(.sleep), size: 44)
        VStack(alignment: .leading, spacing: 1) {
          if let slept {
            Text("\(slept.hours) of sleep a night").fontWeight(.medium)
            Text("Sleep and pulse").font(.sans(15, .subheadline)).foregroundStyle(.secondary)
          } else {
            Text("Sleep and pulse").fontWeight(.medium)
          }
        }
      }.accessibilityElement(children: .combine)
    }
  }
}
struct SleepPage: View {
  private let kitchen = Kitchen.shared
  var body: some View {
    List {
      if let problem = kitchen.problem {
        Label(problem, systemImage: "exclamationmark.triangle.fill")
      }
      Nights().listRowSeparator(.hidden)
    }
    .navigationTitle("Sleep and pulse")
  }
}

/// What still hurts, until it is gone.
struct Hurting: View {
  private let store = Store.shared
  var body: some View {
    #if OWN
      PainFollowUp()
      // It is told above.
      let pained = store.active == nil && store.pained?.note == nil ? store.pained : nil
    #else
      // Pain can end the session, and what it did is then said here.
      let pained = store.active == nil ? store.pained : nil
    #endif
    if pained != nil || !store.log.hurting.isEmpty {
      Section {
        if let pained { Told(pained.what) }
        ForEach(store.log.hurting, id: \.key) { PainRow(pain: $0) }
      } header: {
        Head("bandage.fill", "Take care")
      }
    }
  }
}
struct PainRow: View {
  var pain: Pain
  private let store = Store.shared
  var body: some View {
    if UserDefaults.standard.bool(forKey: "oldrow") { old } else { new }
  }
  private var old: some View {
    HStack(spacing: 12) {
      Icon(pain.mark, size: 44, status: .muscle(.pain))
      VStack(alignment: .leading, spacing: 1) {
        Text(pain.name).fontWeight(.medium)
        Text(pain.level.name).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
      }
      Spacer()
      Button("Pain is gone") {}.buttonStyle(.bordered).tint(.primary)
    }
  }
  private var new: some View {
    IconRow(spacing: 12) {
      Icon(pain.mark, size: 44, status: .muscle(.pain))
      Ends {
        VStack(alignment: .leading, spacing: 1) {
          Text(pain.name).fontWeight(.medium)
          Text(pain.level.name).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
          #if OWN
            if let advice = pain.advice(at: .now) {
              Text(PainWords.text(advice)).fixedSize(horizontal: false, vertical: true)
            }
          #endif
        }
      } end: {
        Button("Pain is gone") {
          withAnimation {
            #if OWN
              store.gone(pain)
            #else
              store.healed(pain)
            #endif
          }
        }.buttonStyle(.bordered).tint(.primary)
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
          "Apple Health gave nothing. Wear the watch at night, or see what is shared in iPhone Settings, under Privacy and Security, Health."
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
      Head("bed.double.fill", "Sleep", vitals.isRecoveryAsked ? note : nil)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
    }
  }
}
