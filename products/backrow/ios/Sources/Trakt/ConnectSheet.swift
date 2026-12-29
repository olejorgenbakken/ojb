import AuthenticationServices
import Media
import OJBTokens
import SwiftUI

struct ConnectSheet: View {
  @Environment(Model.self) private var model
  @Environment(\.dismiss) private var dismiss
  @Environment(\.webAuthenticationSession) private var web
  @State private var problem: String?
  @State private var isWorking = false

  var body: some View {
    NavigationStack {
      List {
        Section {
          Row("Fetched", "Films and episodes watched, ratings, and the watchlist")
          Row("Changed on Trakt", "Nothing")
          Row("Kept", "On this \(UIDevice.current.model)")
        } footer: {
          if let problem {
            Text("Sign-in failed. \(problem)").foregroundStyle(Color("danger", bundle: .tokens))
          }
        }
      }
      .navigationTitle("Connect Trakt")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button("Cancel") { dismiss() }.disabled(isWorking)
        }
      }
      .safeAreaBar(edge: .bottom) {
        MainButton(problem == nil ? "Continue to Trakt" : "Retry") { Task { await signIn() } }
          .disabled(isWorking)
          .padding()
      }
    }
    .interactiveDismissDisabled(isWorking)
  }

  private func signIn() async {
    isWorking = true
    defer { isWorking = false }
    problem = nil
    let signIn = Trakt.SignIn()
    do {
      try model.checkCanConnect()
      let answer = try await web.authenticate(
        using: signIn.address, callback: .customScheme(Trakt.returnScheme),
        additionalHeaderFields: [:])
      try await model.connectTrakt(signIn.request(from: answer))
      model.tab = .home
      dismiss()
    } catch ASWebAuthenticationSessionError.canceledLogin {
      // Not an error.
    } catch Trakt.SignIn.Failure.declined {
      // The person said no at Trakt.
    } catch Trakt.SignIn.Failure.failed {
      problem = "Something went wrong at Trakt."
    } catch Trakt.SignIn.Failure.notOurs {
      problem = "The answer from Trakt belongs to another sign-in."
    } catch {
      problem = Model.reason(error)
    }
  }

  private struct Row: View {
    let name: String, text: String

    init(_ name: String, _ text: String) {
      self.name = name
      self.text = text
    }

    var body: some View {
      VStack(alignment: .leading) {
        Text(name).font(.subheadline).foregroundStyle(Color.grey)
        Text(text)
      }
      .accessibilityElement(children: .combine)
    }
  }
}
