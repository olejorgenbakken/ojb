import Charts
import SwiftUI

@main struct ProgressWatch: App {
  @State private var training = UserDefaults.standard.string(forKey: "show") == "session"
  init() { Look.ready }
  var body: some Scene {
    WindowGroup {
      NavigationStack {
        TabView {
          Ready { training = true }
          Left()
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
    if UserDefaults.standard.string(forKey: "show") == "food" {
      Left()
    } else {
      HStack(spacing: 4) {
        VStack(alignment: .leading, spacing: 6) {
          Text("Chest and arms").font(.title3.weight(.semibold)).fixedSize(
            horizontal: false, vertical: true)
          Label("58 min", systemImage: "timer").labelIconToTitleSpacing(4).foregroundStyle(
            .secondary)
        }
        Spacer(minLength: 0)
        Image(uiImage: Picture.named("ready")).resizable().scaledToFit().frame(width: 100)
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
}
/// Controls to the left and the set in the middle, as in Workout.
struct Workout: View {
  var end: () -> Void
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
      Lift(until: $until).tag(0)
      Stage(.bench).ignoresSafeArea().tag(1).navigationTitle("Bench press")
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
  @State private var kg = 82.5
  @State private var reps = 8.0
  @FocusState private var field: String?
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
          HStack {
            Button {
              until = end + 30
            } label: {
              Label("30", systemImage: "plus")
            }
            Button("Skip", systemImage: "forward.fill") { until = nil }.labelStyle(.iconOnly)
              .buttonStyle(.borderedProminent).foregroundStyle(Color.onGo)
          }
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
struct Left: View {
  @State private var left = 1140
  @State private var favourites = [
    ("Skyr", 160, "cup.and.saucer.fill"), ("Banana", 105, "carrot.fill"),
    ("Shake", 220, "waterbottle.fill"),
  ]
  var body: some View {
    VStack(spacing: 10) {
      HStack(alignment: .firstTextBaseline, spacing: 5) {
        Text(left, format: .number).font(.sans(44, .largeTitle, bold: true)).contentTransition(
          .numericText())
        Text("kcal").foregroundStyle(.secondary)
      }
      Gauge(value: Double(2480 - left), in: 0...2480) {}.gaugeStyle(.accessoryLinearCapacity).tint(
        .orange)
      HStack(spacing: 6) {
        ForEach(favourites, id: \.0) { name, kcal, icon in
          Button {
            withAnimation { left -= kcal }
          } label: {
            VStack(spacing: 4) {
              Icon(.symbol(icon, .orange), size: 34)
              Text("\(kcal)").font(.sans(14, .caption, bold: true))
            }
            .frame(maxWidth: .infinity, minHeight: 56).background(
              Color(white: 0.2), in: .rect(cornerRadius: 16))
          }.buttonStyle(.plain).accessibilityLabel("Log \(name), \(kcal) kcal")
        }
      }
    }.navigationTitle("Food").containerBackground(
      Color.orange.gradient.opacity(0.35), for: .tabView)
  }
}

struct DoubleTap: ViewModifier {
  var on: Bool
  func body(content: Content) -> some View {
    if on { content.handGestureShortcut(.primaryAction) } else { content }
  }
}
