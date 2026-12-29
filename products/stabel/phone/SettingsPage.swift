import StoreKit
import SwiftUI

/// What can be left out of the app, for whatever reason a person has, and what the body in Recovery may use.
struct SettingsPage: View {
  @Environment(\.dismiss) private var dismiss
  var body: some View {
    NavigationStack {
      ShownList()
        .navigationTitle("Settings").navigationBarTitleDisplayMode(.inline)
        .toolbar {
          ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
        }
    }
  }
}
/// The switches, for this page and the welcome. What is part of food waits there until food is set up.
struct ShownList: View {
  var isWelcome = false
  var body: some View {
    List {
      Section {
        Shown.Switches(isWelcome ? [.food, .weight, .recovery, .body] : Shown.allCases)
      } header: {
        if !isWelcome { Head("eye", "Shown") }
      } footer: {
        Text(
          isWelcome
            ? "What is on is set up where it is first used. Training can be logged with all of these off, and the choice can be changed later."
            : "What is off is gone from every page and not read from Apple Health. Nothing is deleted. Sets without reps left use completed reps for weight suggestions."
        ).foregroundStyle(.secondary)
      }
      if !isWelcome, Shown.poses.isOn { Surroundings() }
      Section {
        NavigationLink("Privacy") { PrivacyPage() }
        if !isWelcome {
          Link(destination: URL(string: "https://stabel.app/support")!) {
            LabeledContent("Support") { Sign("arrow.up.right") }
          }.foregroundStyle(.primary)
        }
      } footer: {
        Text(
          "This is general advice on training and food, not medical advice. Ask a doctor before starting when ill, injured or pregnant."
        ).foregroundStyle(.secondary)
      }
      // Payments can be turned off, such as in Screen Time.
      if !isWelcome, AppStore.canMakePayments {
        Section {
          NavigationLink("Tip the developer") { TipPage() }
        } footer: {
          Text("Everything in the app is free. A tip unlocks nothing.").foregroundStyle(.secondary)
        }
      }
    }
  }
}

/// What the body in Recovery does at the office and wears in the weather. Both need the location.
private struct Surroundings: View {
  /// Where the office is, as a `Spot.Point`. It is no place to train, so it is not one of those.
  @AppStorage("office") private var office: Data?
  @AppStorage("dressesForWeather") private var dressesForWeather = false
  var body: some View {
    HereRow(
      name: "Sit at a desk at the office", note: "The office is where this is turned on.",
      isOn: office != nil
    ) { point in
      office = point.flatMap { try? JSONEncoder().encode($0) }
    }
    HereRow(
      name: "Dress for the weather",
      note: Outside.shared.isMissing
        ? "The weather was not found. The body dresses for the season."
        : "Apple Weather gets the location to about 10 km. Without it the body dresses for the season.",
      isOn: dressesForWeather
    ) { point in
      dressesForWeather = point != nil
      guard let point else { return Outside.shared.forget() }
      Task { await Outside.shared.look(at: point) }
    }
  }
}

/// A switch that needs to know where the phone is when it is turned on.
private struct HereRow: View {
  var name: String, note: String, isOn: Bool
  /// Gets the place, or nil when it is turned off.
  var turn: (Spot.Point?) -> Void
  @Environment(\.openURL) private var open
  @State private var finding = false
  @State private var problem: String?
  var body: some View {
    Section {
      Toggle(name, isOn: saved).tint(.brandText).disabled(finding)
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
