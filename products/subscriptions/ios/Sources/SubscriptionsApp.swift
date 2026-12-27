import OJBTokens
import Supabase
import SwiftUI

@main
struct SubscriptionsApp: App {
  #if os(macOS)
    @Environment(\.openWindow) private var openWindow
  #endif

  init() {
    Cache.keepPictures()
    Preferences.shared.start()
    #if os(macOS)
      Notifier.shared.start()
    #endif
  }

  var body: some Scene {
    WindowGroup(id: "main") {
      Home().tasteRoot().chosenScheme()
    }
    .defaultSize(width: 1100, height: 700)
    .commands { MenuBar() }
    #if os(macOS)
      .onChange(of: Notifier.shared.opened) { _, opened in
        // The app also runs, and tells what is new, with every window closed.
        if opened != nil, !NSApp.windows.contains(where: { $0.isVisible && $0.canBecomeMain }) {
          openWindow(id: "main")
        }
      }
    #endif

    #if os(macOS)
      Settings { SettingsWindow().tasteRoot().chosenScheme() }
    #endif
  }
}

/// `Supabase.plist` is written by the build from `.env.local`.
private struct Connection: Decodable {
  // Not a `URL`: a property list decodes that from a dictionary.
  let url: String
  let anonKey: String

  static let own: Connection = {
    do {
      guard let file = Bundle.main.url(forResource: "Supabase", withExtension: "plist") else {
        throw CocoaError(.fileNoSuchFile)
      }
      return try PropertyListDecoder().decode(Connection.self, from: Data(contentsOf: file))
    } catch {
      preconditionFailure("Supabase.plist cannot be used: \(error)")
    }
  }()
}

/// Where Google and Trakt send him back, which they have to be told first.
var callbackAddress: String { "\(Connection.own.url)/functions/v1/service-callback" }

let supabase: SupabaseClient = {
  do {
    let connection = Connection.own
    guard let url = URL(string: connection.url) else {
      throw URLError(.badURL)
    }
    var configuration = SupabaseClient.Configuration()
    #if DEBUG && os(macOS)
      configuration.auth.storage = SessionFile()
    #endif
    return try SupabaseClient(
      supabaseURL: url, supabaseKey: connection.anonKey, configuration: configuration)
  } catch {
    preconditionFailure("Supabase.plist cannot be used: \(error)")
  }
}()

func describe(_ operation: String, _ error: any Error) -> String {
  var message = error.localizedDescription
  var code: String?
  switch error {
  case let error as PostgrestError: code = error.code?.rawValue
  case let error as AuthError: code = error.code?.rawValue
  case let error as FunctionsError:
    code = error.response.map { String($0.status.code) }
    // The function says why it said no.
    let answer = error.response.flatMap {
      try? JSONDecoder().decode([String: String].self, from: $0.body)
    }
    message = answer?["error"] ?? message
  default: break
  }
  return "\(operation) failed: \(message)\(code.map { " (\($0))" } ?? "")"
}

struct Home: View {
  @State private var status = AuthStatus.loading
  @State private var authError: String?

  var body: some View {
    Group {
      switch status {
      case .loading:
        Color("bg", bundle: .tokens).ignoresSafeArea()
      case .signedOut:
        NavigationStack {
          Page("Media") {
            if let authError {
              Text(authError)
            }
            Button("Sign in with GitHub") { signIn(.github) }
            Button("Sign in with Google") { signIn(.google) }
          }
        }
      case .signedIn:
        Navigation(authError: authError).focusedSceneValue(\.signOut, signOut)
      }
    }
    .task {
      for await change in supabase.auth.events() {
        status = change.status
        if case .signedOut = status { Cache.clear() }
      }
    }
  }

  private func signIn(_ provider: Provider) {
    authError = nil
    Task {
      do {
        try await supabase.auth.signInWithOAuth(
          provider,
          options: OAuthOptions(redirectTo: URL(string: "party.lmfaole.subscriptions://sign-in"))
        )
      } catch is CancellationError {
        // The sheet was closed, which is an answer and not a failure.
      } catch {
        authError = describe("Sign-in", error)
      }
    }
  }

  private func signOut() {
    authError = nil
    Task {
      do {
        try await supabase.auth.signOut()
      } catch {
        authError = describe("Sign-out", error)
      }
    }
  }
}
