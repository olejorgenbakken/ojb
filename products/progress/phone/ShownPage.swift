import SwiftUI

/// Everything that can be left out of the app, for whatever reason a person has.
struct ShownPage: View {
  @Environment(\.dismiss) private var dismiss
  var body: some View {
    NavigationStack {
      List {
        Section {
          Shown.Switches()
        } footer: {
          Text("What is off is gone from every page. An exercise still shows how it is done.")
        }
        Section {
          NavigationLink("Privacy") { PrivacyPage() }
        } footer: {
          Text(
            "This is general advice on training and food, not medical advice. Ask a doctor before starting when ill, injured or pregnant."
          )
        }
      }
      .navigationTitle("Shown").navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
      }
    }
  }
}
