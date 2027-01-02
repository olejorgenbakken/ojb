import StoreKit
import SwiftUI

/// What the app has in it, how a workout goes, and who made it.
struct SettingsPage: View {
  private var fileActions:some View {
    Section {
      Button("Save to file",systemImage:"square.and.arrow.up") {}
      Button("Open file",systemImage:"folder") {}
    } header: {
      Head("dumbbell","Training log")
    } footer: {
      Text("Includes sessions, weights, goals and places. Pain and food are not included.")
    }
  }
  private let store = Store.shared
  @AppStorage("pictures") private var pictures = false
  @Environment(\.dismiss) private var dismiss
  var body: some View {
    NavigationStack {
      List {
        Section {
          NavigationLink {
            FeaturesPage()
          } label: {
            SettingRow(
              .symbol("square.grid.2x2.fill", .brand), "Features", "What the app has in it")
          }
          Shown.Switches([.haptics])
          Toggle(isOn: $pictures) {
            SettingRow(.symbol("photo.fill", .brand), "Pictures", "On widgets and the Lock Screen")
          }.tint(.brandText)
          .onChange(of: pictures) { Surfaces.shared.update(.current) }
        }
        if drawing == "508B" {
          Section {
            Picker("Figure",selection:.constant(1)) {
              Text("Woman").tag(0)
              Text("Man").tag(1)
            }
          } footer: { Text("Changing the figure does not change the plan.") }
        }
        if drawing == "152A" || drawing == "152detail" {
          Section {
            NavigationLink {
              List { fileActions }.navigationTitle("Training log")
            } label: {
              SettingRow(.symbol("folder",.brand),"Training log","Save or open a file")
            }
          }
        } else if drawing == "152B" { fileActions }
        Section {
          Picker(selection: Bindable(store).options.rest) {
            ForEach(Options.Rest.allCases, id: \.self) { Text($0.name) }
          } label: {
            SettingRow(.symbol("timer", .brand), "Rest", "Between sets")
          }.tint(.secondary)
          Toggle(isOn: Bindable(store).options.warmsUp) {
            SettingRow(.symbol("flame", .brand), "Warm-up sets", "Before heavy lifts")
          }.tint(.brandText)
          Shown.Switches([.repsLeft, .counting])
        } header: {
          Head("dumbbell.fill", "Workout")
        } footer: {
          Text(
            "When reps left is not recorded, weight suggestions use completed reps. With warm-up sets off, heavy lifts start at the working weight, so a few lighter reps first are advised."
          ).foregroundStyle(.secondary)
        }
        Section {
          Link(destination: URL(string: "https://stabel.app/support")!) {
            LabeledContent("Support") { Sign("arrow.up.right") }
          }.foregroundStyle(.primary)
          NavigationLink("Privacy") { PrivacyPage { dismiss() } }
          // Payments can be turned off, such as in Screen Time.
          if AppStore.canMakePayments {
            NavigationLink("Tip the developer") { TipPage() }
          }
        }
        Section {
          NavigationLink("Reset") { ResetPage { dismiss() } }
        } footer: {
          DoctorNote()
        }
      }
      .navigationTitle("Settings").navigationBarTitleDisplayMode(.inline)
      .navigationDestination(isPresented:.constant(drawing == "152detail")) {
        List { fileActions }.navigationTitle("Training log")
      }
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
      }
    }
  }
}
extension Options.Rest {
  fileprivate var name: String {
    switch self {
    case .shorter: "Shorter"
    case .planned: "As planned"
    case .longer: "Longer"
    }
  }
}
/// What can be left out of the app, for whatever reason a person has.
struct FeaturesPage: View {
  var body: some View {
    List {
      Section { Shown.Switches([.food, .calories, .nutrients]) }
      Section {
        Shown.Switches([.weight, .recovery, .body])
      } footer: {
        Text(
          "What is off is gone from every page, on iPhone and Apple Watch, and is not read from Apple Health. Nothing is deleted."
        ).foregroundStyle(.secondary)
      }
    }
    .navigationTitle("Features").navigationBarTitleDisplayMode(.inline)
  }
}
/// The same switches in the welcome. What is part of food waits until food is set up.
struct WelcomeFeatures: View {
  var body: some View {
    List {
      Section {
        Shown.Switches([.food, .weight, .recovery, .body])
      } footer: {
        Text(
          "What is off is gone from every page. Training works with all of these off. The choice can be changed later under Settings."
        ).foregroundStyle(.secondary)
      }
      Section {
        NavigationLink("Privacy") { PrivacyPage() }
      } footer: {
        DoctorNote()
      }
    }
  }
}
private struct DoctorNote: View {
  var body: some View {
    Text(
      "General advice on training and food, not medical advice. Ask a doctor before starting when ill, injured or pregnant."
    ).foregroundStyle(.secondary)
  }
}
