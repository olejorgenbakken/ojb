import OJBTokens
import Supabase
import SwiftUI

@main
struct SubscriptionsApp: App {
  var body: some Scene {
    WindowGroup {
      Home().tasteRoot()
    }
  }
}

/// `Supabase.plist` is written by the build from `.env.local`.
private struct Connection: Decodable {
  // Not a `URL`: a property list decodes that from a dictionary.
  let url: String
  let anonKey: String

  static func load() throws -> Connection {
    guard let file = Bundle.main.url(forResource: "Supabase", withExtension: "plist") else {
      throw CocoaError(.fileNoSuchFile)
    }
    return try PropertyListDecoder().decode(Connection.self, from: Data(contentsOf: file))
  }
}

let supabase: SupabaseClient = {
  do {
    let connection = try Connection.load()
    guard let url = URL(string: connection.url) else {
      throw URLError(.badURL)
    }
    return try SupabaseClient(supabaseURL: url, supabaseKey: connection.anonKey)
  } catch {
    preconditionFailure("Supabase.plist cannot be used: \(error)")
  }
}()

func describe(_ operation: String, _ error: any Error) -> String {
  let code =
    switch error {
    case let error as PostgrestError: error.code?.rawValue
    case let error as AuthError: error.code?.rawValue
    default: String?.none
    }
  return "\(operation) failed: \(error.localizedDescription) (\(code ?? "no code"))"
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
          Page("Personal") {
            failure
            Button("Sign in with GitHub") { signIn(.github) }
            Button("Sign in with Google") { signIn(.google) }
          }
        }
      case .signedIn:
        NavigationStack {
          Page("Personal") {
            failure
            Section {
              NavigationLink("Subscriptions") { SubscriptionsPage() }
              NavigationLink("Music") { MusicPage() }
            }
            Section {
              Button("Sign out", action: signOut)
            }
          }
        }
      }
    }
    .task {
      for await change in supabase.auth.events() {
        status = change.status
      }
    }
  }

  @ViewBuilder private var failure: some View {
    if let authError {
      Text(authError)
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
