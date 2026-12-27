import OJBTokens
import Supabase
import SwiftUI

/// A form on the page colour.
struct Panel<Content: View>: View {
  let title: String
  @ViewBuilder let content: Content

  var body: some View {
    Form {
      #if os(macOS)
        content
      #else
        content.listRowBackground(Color("surface", bundle: .tokens))
      #endif
    }
    .formStyle(.grouped)
    .scrollContentBackground(.hidden)
    .background(Color("bg", bundle: .tokens))
    .navigationTitle(title)
  }
}

/// What is chosen for this device only.
enum Scheme: String, CaseIterable {
  case system, light, dark

  var title: String { self == .system ? "As the system" : rawValue.capitalized }
  var colorScheme: ColorScheme? {
    switch self {
    case .system: nil
    case .light: .light
    case .dark: .dark
    }
  }
}

private struct ChosenScheme: ViewModifier {
  @AppStorage("scheme") private var scheme = Scheme.system

  func body(content: Content) -> some View { content.preferredColorScheme(scheme.colorScheme) }
}

extension View {
  func chosenScheme() -> some View { modifier(ChosenScheme()) }
}

#if os(macOS)
  /// The Settings window, where a Mac keeps its choices.
  struct SettingsWindow: View {
    var body: some View {
      TabView {
        Tab("Account", systemImage: "person.crop.circle") {
          Panel(title: "Account") { AccountSettings() }
        }
        Tab("Media", systemImage: "square.stack") {
          Panel(title: "Media") {
            PreferencesError()
            MediaSettings()
            DetailSettings()
          }
        }
        Tab("Notifications", systemImage: "bell") {
          Panel(title: "Notifications") {
            PreferencesError()
            NotificationSettings()
          }
        }
        Tab("This Mac", systemImage: "desktopcomputer") {
          Panel(title: "This Mac") { DeviceSettings() }
        }
      }
      .frame(width: 480, height: 560)
    }
  }
#else
  struct SettingsPage: View {
    var body: some View {
      Panel(title: "Settings") {
        AccountSettings()
        PreferencesError()
        MediaSettings()
        DetailSettings()
        DeviceSettings()
      }
    }
  }
#endif

/// Who he is signed in as, and the way out.
private struct AccountSettings: View {
  @State private var error: String?

  var body: some View {
    Section {
      if let email = supabase.auth.currentSession?.user.email {
        LabeledContent("Signed in as", value: email)
      }
      Button("Sign out", systemImage: "rectangle.portrait.and.arrow.right") {
        Task {
          do {
            try await supabase.auth.signOut()
          } catch {
            self.error = describe("Sign-out", error)
          }
        }
      }
      if let error {
        Text(error)
      }
    } header: {
      #if !os(macOS)
        Text("Account")
      #endif
    }
  }
}

private struct PreferencesError: View {
  var body: some View {
    if let error = Preferences.shared.error {
      Text(error)
    }
  }
}

extension Preferences {
  /// On for as long as `name` is not among those chosen away.
  fileprivate func isKept(
    _ name: String, in path: WritableKeyPath<Choices, [String]>, _ column: Choices.CodingKeys
  ) -> Binding<Bool> {
    Binding {
      !self.value[keyPath: path].contains(name)
    } set: { isOn in
      let others = self.value[keyPath: path].filter { $0 != name }
      self.save(path, column, isOn ? others : others + [name])
    }
  }

  fileprivate func binding<Value: Encodable & Sendable>(
    _ path: WritableKeyPath<Choices, Value>, _ column: Choices.CodingKeys
  ) -> Binding<Value> {
    Binding {
      self.value[keyPath: path]
    } set: {
      self.save(path, column, $0)
    }
  }
}

nonisolated private struct SectionChoice: Decodable {
  let slug: String
  let title: String
}

private struct MediaSettings: View {
  @State private var live = Live<[SectionChoice]>()

  var body: some View {
    Section {
      Fetched(live, "sections") { choices in
        ForEach(choices, id: \.slug) { choice in
          Toggle(
            choice.title, systemImage: RecordIcon(section: choice.slug).symbol,
            isOn: Preferences.shared.isKept(choice.slug, in: \.hiddenSections, .hiddenSections))
        }
      } placeholder: {
        ForEach(0..<7, id: \.self) { _ in Text("A section") }
      }
    } header: {
      Text("Media")
    } footer: {
      Text("Shown in the menu and in Latest")
    }
    .task {
      await live.follow(
        ["section_lists"],
        Query(view: "section_choices", columns: "slug, title", order: "position"))
    }
  }
}

private struct DetailSettings: View {
  var body: some View {
    let preferences = Preferences.shared
    Section("Details") {
      Toggle(isOn: preferences.binding(\.showsDetails, .showsDetails)) {
        Text("Show extra details on pages")
        Text("Concerts by an artist, songs on an album, episodes of a podcast and more")
          .foregroundStyle(Color("fg-muted", bundle: .tokens))
      }
      Toggle(isOn: preferences.binding(\.fetchesDetails, .fetchesDetails)) {
        Text("Fetch what is missing")
        Text("Every hour, from Deezer, Apple, TVmaze and TMDB")
          .foregroundStyle(Color("fg-muted", bundle: .tokens))
      }
    }
  }
}

#if os(macOS)
  private struct NotificationSettings: View {
    private static let kinds = [
      ("event", "Events coming up"),
      ("price", "Lower prices on the wishlist"),
      ("import", "Services that fail"),
    ]

    private let notifier = Notifier.shared

    var body: some View {
      let preferences = Preferences.shared
      Section {
        Toggle(
          "Notifications on this Mac",
          isOn: Binding(get: { notifier.isOn }, set: { on in Task { await notifier.set(on) } }))
        if let error = notifier.error {
          Text(error)
        }
      }
      Section {
        ForEach(Self.kinds, id: \.0) { kind, label in
          Toggle(label, isOn: preferences.isKept(kind, in: \.muted, .muted))
        }
        Picker(
          "Summary of everything else", selection: preferences.binding(\.summaryHour, .summaryHour)
        ) {
          Text("Never").tag(Int?.none)
          ForEach(0..<24, id: \.self) { hour in
            Text(verbatim: "\(hour < 10 ? "0" : "")\(hour):00").tag(Optional(hour))
          }
        }
      } footer: {
        Text("The same on every device")
      }
    }
  }
#endif

private struct DeviceSettings: View {
  @AppStorage("scheme") private var scheme = Scheme.system
  @AppStorage("tone") private var hasTone = true
  @State private var isCleared = false

  var body: some View {
    Section {
      Picker("Appearance", selection: $scheme) {
        ForEach(Scheme.allCases, id: \.self) { Text($0.title) }
      }
      Toggle(isOn: $hasTone) {
        Text("Colour from the picture")
        Text("Behind the page about one thing")
          .foregroundStyle(Color("fg-muted", bundle: .tokens))
      }
      Button("Delete stored answers") {
        Cache.clear()
        isCleared = true
      }
      .disabled(isCleared)
    } header: {
      #if !os(macOS)
        Text("This \(UIDevice.current.model)")
      #endif
    } footer: {
      if isCleared {
        Text("Deleted. Pages are read again when they open")
      }
    }
  }
}
