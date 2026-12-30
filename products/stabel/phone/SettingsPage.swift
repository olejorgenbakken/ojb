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
        Shown.Switches(
          isWelcome ? [.food, .weight, .recovery, .body] : Shown.allCases.filter { $0 != .haptics })
      } header: {
        if !isWelcome { Head("eye", "Shown") }
      } footer: {
        Text(
          isWelcome
            ? "What is on is set up where it is first used. Training can be logged with all of these off, and the choice can be changed later."
            : "What is off is gone from every page and not read from Apple Health. Nothing is deleted. Sets without reps left use completed reps for weight suggestions."
        ).foregroundStyle(.secondary)
      }
      if !isWelcome { Section { Shown.Switches([.haptics]) } }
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
