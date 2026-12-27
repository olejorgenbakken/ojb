import SwiftUI

struct Session: View {
  @Environment(Model.self) private var model
  @State private var kg = 82.5
  @State private var reps = 8
  @State private var done: [(Double, Int, String)] = [(82.5, 8, "2"), (82.5, 8, "2")]
  @State private var taken = false
  @State private var place = "Bench press"
  @State private var search = ""
  /// The two that fit best, until something else is asked for.
  private var swaps: [Move] {
    search.isEmpty
      ? [.dumbbells, .incline]
      : Move.all.filter { $0.name.localizedStandardContains(search) }
  }

  var body: some View {
    NavigationStack {
      VStack(spacing: 0) {
        Stage(.named(place), kg: kg).frame(minHeight: 150, maxHeight: .infinity)
        HStack {
          VStack(alignment: .leading, spacing: 4) {
            Text(place).font(.sans(28, .title, bold: true))
            HStack(spacing: 14) {
              HStack(spacing: 5) {
                ForEach(0..<4, id: \.self) { set in
                  Capsule().fill(set < done.count ? Color.go : .primary.opacity(0.22)).frame(
                    width: 20, height: 7)
                }
              }
              .accessibilityElement(children: .ignore).accessibilityLabel(
                "\(done.count) of 4 sets done")
              Label("+\(2.5.formatted()) kg", systemImage: "arrow.up.right").foregroundStyle(
                Color.go)
            }
            .labelIconToTitleSpacing(6).foregroundStyle(.secondary)
          }
          Spacer()
        }
        Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 10) {
          ForEach(Array(done.enumerated()), id: \.offset) { index, set in
            GridRow {
              Image(systemName: "checkmark").foregroundStyle(Color.go).accessibilityLabel(
                "Set \(index + 1) done")
              Text("\(set.0, format: .number) kg")
              Text("\(set.1) reps")
              Text("\(set.2) left").foregroundStyle(.secondary).frame(
                maxWidth: .infinity, alignment: .trailing)
            }
          }
        }.monospacedDigit().padding(.top, 8)
        Spacer().frame(height: 12)
        if let until = model.restUntil {
          Text(timerInterval: .now...until, countsDown: true).font(
            .sans(88, .largeTitle, bold: true)
          ).monospacedDigit().multilineTextAlignment(.center)
          Label("\(kg.formatted()) kg × \(reps)", systemImage: "dumbbell.fill")
            .labelIconToTitleSpacing(8).font(.sans(24, .title2, bold: true))
          Spacer().frame(height: 14)
          HStack {
            Button {
              model.restUntil = until + 30
            } label: {
              Label("30 s", systemImage: "plus").frame(maxWidth: .infinity).padding(.vertical, 8)
            }.buttonStyle(.bordered).tint(.primary)
            Button {
              withAnimation { model.restUntil = nil }
            } label: {
              Label("Skip", systemImage: "forward.fill").fontWeight(.medium).frame(
                maxWidth: .infinity
              ).padding(.vertical, 8)
            }.buttonStyle(.borderedProminent).foregroundStyle(Color.onGo)
          }
        } else {
          number(kg.formatted(), "kg", down: { kg -= 2.5 }, up: { kg += 2.5 })
          number("\(reps)", "reps", down: { reps -= 1 }, up: { reps += 1 })
          Spacer().frame(height: 12)
          Text("Reps left").font(.sans(20, .title3, bold: true)).frame(
            maxWidth: .infinity, alignment: .leading)
          HStack(spacing: 8) {
            ForEach(["0", "1", "2", "3", "4+"], id: \.self) { left in
              let button = Button {
                log(left)
              } label: {
                Text(left).font(.sans(24, .title2, bold: true)).frame(
                  maxWidth: .infinity, minHeight: 56)
              }.buttonBorderShape(.roundedRectangle(radius: 20))
              if left == "2" {
                button.buttonStyle(.borderedProminent).foregroundStyle(Color.onGo)
              } else {
                button.buttonStyle(.bordered).tint(.primary)
              }
            }
          }
        }
      }
      .padding(.horizontal, 20).padding(.bottom, 12)
      .sensoryFeedback(.success, trigger: done.count)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button("Hide", systemImage: "chevron.down") { model.training = false }.tint(.primary)
        }
        ToolbarItem(placement: .principal) {
          HStack(spacing: 6) {
            ForEach(
              Array(["Chest", "Chest", "Arms", "Triceps", "Shoulders", "Arms"].enumerated()),
              id: \.offset
            ) { index, name in
              Icon(.muscle(name), size: index == 0 ? 36 : 26).opacity(index == 0 ? 1 : 0.6)
            }
          }
          .accessibilityElement(children: .ignore).accessibilityLabel("Exercise 1 of 6")
        }
        ToolbarItem(placement: .primaryAction) {
          Button("Taken", systemImage: "arrow.left.arrow.right") { taken = true }.tint(.primary)
        }
      }
      .sheet(isPresented: $taken) {
        NavigationStack {
          List {
            ForEach(swaps, id: \.name) { move in
              Button {
                withAnimation {
                  place = move.name
                  kg = move.kg
                }
                taken = false
              } label: {
                HStack(spacing: 14) {
                  Still(name: move.name, width: 76)
                  Text(move.name).fontWeight(.medium)
                  Spacer()
                  Text("\(move.kg.formatted()) kg").foregroundStyle(.secondary)
                }
              }.foregroundStyle(.primary)
            }
            if search.isEmpty {
              Button("Do it later", systemImage: "arrow.uturn.down") { taken = false }
            }
          }
          .searchable(text: $search, prompt: "Exercises")
          .navigationTitle("Bench is taken").navigationBarTitleDisplayMode(.inline)
          .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button(role: .close) { taken = false } }
          }
        }.presentationDetents([.medium, .large])
      }
      .onAppear {
        if ProcessInfo.processInfo.arguments.contains("-rest") { log("2") }
        if ProcessInfo.processInfo.arguments.contains("-taken") { taken = true }
        if let start = UserDefaults.standard.string(forKey: "kg").flatMap(Double.init) {
          kg = start
        }
      }
    }
  }
  private func log(_ left: String) {
    withAnimation {
      done.append((kg, reps, left))
      model.restUntil = .now + 150
    }
    if left == "0" { kg -= 2.5 }
    if left == "4+" { kg += 2.5 }
  }
  private func number(
    _ value: String, _ unit: String, down: @escaping () -> Void, up: @escaping () -> Void
  ) -> some View {
    HStack {
      Button("Less", systemImage: "minus", action: down).buttonStyle(Round())
      HStack(alignment: .firstTextBaseline, spacing: 6) {
        Text(value).font(.sans(60, .largeTitle, bold: true)).monospacedDigit().contentTransition(
          .numericText())
        Text(unit).foregroundStyle(.secondary)
      }.frame(maxWidth: .infinity)
      Button("More", systemImage: "plus", action: up).buttonStyle(Round())
    }
  }
}

struct Round: ButtonStyle {
  func makeBody(configuration: Configuration) -> some View {
    configuration.label.labelStyle(.iconOnly).font(.title2.weight(.medium)).frame(
      width: 60, height: 60
    )
    .background(.fill.tertiary, in: .circle).contentShape(.circle).opacity(
      configuration.isPressed ? 0.5 : 1)
  }
}
/// The session while it is out of the way, where Music keeps its player.
struct Running: View {
  @Environment(Model.self) private var model
  var body: some View {
    Button {
      model.training = true
    } label: {
      HStack(spacing: 12) {
        Icon(.muscle("Chest"), size: 32)
        Text("Bench press").fontWeight(.medium)
        Spacer()
        if let until = model.restUntil {
          Text(timerInterval: .now...until, countsDown: true).monospacedDigit()
            .multilineTextAlignment(.trailing).frame(width: 60)
        } else {
          Text("3 of 4").foregroundStyle(.secondary)
        }
      }.padding(.horizontal, 18).contentShape(.rect)
    }.buttonStyle(.plain)
  }
}
