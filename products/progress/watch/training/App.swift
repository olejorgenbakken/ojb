import SwiftUI
import WatchKit

/// Training on the watch. Food is an app of its own, so each opens where it is used.
@main struct TrainingWatch: App {
  @State private var training = UserDefaults.standard.string(forKey: "show") == "session"
  @State private var page = UserDefaults.standard.integer(forKey: "top")
  init() { Look.ready }
  var body: some Scene {
    WindowGroup {
      NavigationStack {
        TabView(selection: $page) {
          Ready { training = true }.tag(0)
          Rested().tag(1)
        }.tabViewStyle(.verticalPage)
          .defaultScrollAnchor(.top)
          .navigationDestination(isPresented: $training) { Workout { training = false } }
      }.tint(.go)
    }
  }
}
struct Ready: View {
  var start: () -> Void
  var body: some View {
    HStack(spacing: 4) {
      VStack(alignment: .leading, spacing: 6) {
        Text("Chest and arms").font(.title3.weight(.semibold)).fixedSize(
          horizontal: false, vertical: true)
        Label("58 min", systemImage: "timer").labelIconToTitleSpacing(4).foregroundStyle(
          .secondary)
      }
      Spacer(minLength: 0)
      Image(uiImage: Picture.named("ready")).resizable().scaledToFit().frame(width: 100)
        .mask {
          LinearGradient(
            stops: [.init(color: .black, location: 0.65), .init(color: .clear, location: 1)],
            startPoint: .top, endPoint: .bottom)
        }
        .accessibilityHidden(true)
    }
    .padding(.horizontal, 8).frame(maxHeight: .infinity, alignment: .top)
    .containerBackground(Color.go.gradient.opacity(0.35), for: .tabView)
    .toolbar {
      ToolbarItemGroup(placement: .bottomBar) {
        HStack(spacing: 5) {
          Icon(.muscle("Chest"), size: 34, status: .good)
          Text("98%").font(.body.weight(.semibold)).fixedSize()
        }.accessibilityElement(children: .ignore).accessibilityLabel("Muscles 98% rested")
        Spacer()
        Button("Start", systemImage: "play.fill", action: start).labelStyle(.iconOnly)
          .controlSize(.large).buttonStyle(.borderedProminent).foregroundStyle(Color.onGo)
          .handGestureShortcut(.primaryAction)
      }
    }
    .navigationTitle("Today")
  }
}
/// Which muscles can be trained now, and which have to wait.
struct Rested: View {
  private let muscles: [(String, Int)] = [
    ("Chest", 98), ("Arms", 96), ("Core", 91), ("Back", 72), ("Shoulders", 64), ("Legs", 41),
  ]
  var body: some View {
    Grid(horizontalSpacing: 6, verticalSpacing: 8) {
      ForEach([0, 3], id: \.self) { first in
        GridRow {
          ForEach(muscles[first..<first + 3], id: \.0) { name, rested in
            VStack(spacing: 2) {
              Icon(.muscle(name), size: 46, status: rested > 80 ? .good : .near)
              Text("\(rested)%").font(.body.weight(.semibold)).monospacedDigit()
            }
            .frame(maxWidth: .infinity).accessibilityElement(children: .ignore)
            .accessibilityLabel("\(name) \(rested)% rested")
          }
        }
      }
    }
    .containerBackground(Color.go.gradient.opacity(0.35), for: .tabView)
    .navigationTitle("Rested")
  }
}
/// Controls to the left and the set in the middle, as in Workout.
struct Workout: View {
  var end: () -> Void
  @State private var kg = 82.5
  @State private var page =
    UserDefaults.standard.integer(forKey: "page") == 9
    ? -1 : UserDefaults.standard.integer(forKey: "page")
  @State private var until: Date? = UserDefaults.standard.bool(forKey: "rest") ? .now + 108 : nil
  var body: some View {
    TabView(selection: $page) {
      Grid(horizontalSpacing: 12, verticalSpacing: 10) {
        GridRow {
          control("End", "xmark", .primary, end)
          control("Pause", "pause.fill", .yellow) {}
        }
        GridRow {
          control("Swap", "arrow.left.arrow.right", .primary) {}
          control("Pain", "bandage.fill", .red) {}
        }
      }.tag(-1)
      Lift(until: $until, kg: $kg).tag(0)
      Stage(.bench, kg: kg).padding(.horizontal, 8).padding(.bottom, 14).tag(1).navigationTitle(
        "Bench press")
    }
    .tabViewStyle(.page).navigationBarBackButtonHidden()
  }
  private func control(
    _ name: String, _ icon: String, _ tint: Color, _ action: @escaping () -> Void
  ) -> some View {
    VStack(spacing: 2) {
      Button(name, systemImage: icon, action: action).labelStyle(.iconOnly).tint(tint).font(.title3)
      Text(name).font(.caption)
    }
  }
}
struct Lift: View {
  @Binding var until: Date?
  @Binding var kg: Double
  @State private var reps = 8.0
  @FocusState private var field: String?
  @Environment(\.isLuminanceReduced) private var asleep
  var body: some View {
    Group {
      if let end = until {
        VStack(spacing: 6) {
          Text(timerInterval: .now...end, countsDown: true).font(.sans(60, .largeTitle, bold: true))
            .monospacedDigit().multilineTextAlignment(.center)
          ProgressView(timerInterval: (end - 150)...end, countsDown: true) {
            EmptyView()
          } currentValueLabel: {
            EmptyView()
          }
          Label("\(kg.formatted()) kg × \(Int(reps))", systemImage: "dumbbell.fill")
            .labelIconToTitleSpacing(6)
          // With the wrist down only the time matters.
          HStack {
            Button {
              until = end + 30
            } label: {
              Label("30", systemImage: "plus")
            }
            Button("Skip", systemImage: "forward.fill") { until = nil }.labelStyle(.iconOnly)
              .buttonStyle(.borderedProminent).foregroundStyle(Color.onGo)
              .handGestureShortcut(.primaryAction)
          }.opacity(asleep ? 0 : 1)
        }
        .task(id: end) {
          try? await Task.sleep(for: .seconds(end.timeIntervalSinceNow))
          guard !Task.isCancelled else { return }
          WKInterfaceDevice.current().play(.notification)
          until = nil
        }
      } else {
        VStack(spacing: 8) {
          HStack(spacing: 6) {
            number(kg.formatted(), "kg", "kg")
            number("\(Int(reps))", "reps", "reps")
          }
          HStack(spacing: 4) {
            ForEach(["0", "1", "2", "3", "4+"], id: \.self) { left in
              Button {
                WKInterfaceDevice.current().play(.success)
                until = .now + 150
              } label: {
                Text(left).font(.sans(19, .title3, bold: true)).frame(
                  maxWidth: .infinity, minHeight: 46
                ).background(
                  left == "2" ? Color.go : Color(white: 0.2), in: .rect(cornerRadius: 14)
                ).foregroundStyle(left == "2" ? Color.onGo : .white)
              }
              .buttonStyle(.plain).accessibilityLabel("\(left) reps left").modifier(
                DoubleTap(on: left == "2"))
            }
          }
          Text("Reps left").font(.sans(13, .caption)).foregroundStyle(.secondary)
        }
      }
    }
    .navigationTitle("Bench 3/4")
    .onAppear { field = "kg" }
  }
  private func number(_ value: String, _ unit: String, _ id: String) -> some View {
    VStack(spacing: 0) {
      Text(value).font(.sans(38, .title, bold: true)).monospacedDigit().minimumScaleFactor(0.7)
        .lineLimit(1)
      Text(unit).font(.sans(13, .caption)).foregroundStyle(.secondary)
    }
    .frame(maxWidth: .infinity).padding(.vertical, 8).background(
      Color(white: field == id ? 0.22 : 0.1), in: .rect(cornerRadius: 18)
    )
    .focusable().focused($field, equals: id)
    .digitalCrownRotation(
      id == "kg" ? $kg : $reps, from: 0, through: id == "kg" ? 300 : 30, by: id == "kg" ? 2.5 : 1,
      sensitivity: .low
    )
    .onTapGesture { field = id }
  }
}
struct DoubleTap: ViewModifier {
  var on: Bool
  func body(content: Content) -> some View {
    if on { content.handGestureShortcut(.primaryAction) } else { content }
  }
}
