import Media
import SwiftUI

/// What Home says about Trakt, when there is something to say.
struct TraktRow: View {
  @Environment(Model.self) private var model
  @Binding var isConnecting: Bool

  var body: some View {
    switch model.trakt {
    case .off, .connected: EmptyView()
    case .fetching(let count):
      ValueRow("Fetching from Trakt", "\(count.formatted()) so far")
    case .stopped(let reason, let isOffline, let fetched):
      VStack(alignment: .leading) {
        Text(
          fetched == 0
            ? "\(reason) Nothing new is saved yet." : "\(reason) \(fetched.formatted()) fetched.")
        if isOffline {
          Text("The rest is fetched when online.").foregroundStyle(Color.grey)
        } else {
          Button("Retry", systemImage: "arrow.clockwise") { model.fetchTrakt() }
        }
      }
    case .leaving: Text("Disconnecting from Trakt")
    case .ended:
      VStack(alignment: .leading) {
        Text("Trakt has ended the sign-in").font(.headline)
        Text("Nothing is deleted.").foregroundStyle(Color.grey)
        Button("Sign in", systemImage: "person.crop.circle") { isConnecting = true }
      }
    }
  }
}

/// The titles Trakt has that could not be read.
struct UnreadPage: View {
  @Environment(Model.self) private var model

  var body: some View {
    let names = model.unread.compactMap(\.self)
    let nameless = model.unread.count - names.count
    List {
      ForEach(Array(names.enumerated()), id: \.offset) { Text($0.element) }
      if nameless > 0 {
        Text(
          names.isEmpty
            ? "\(counted(nameless, "title", "titles")) without a name"
            : "\(nameless.formatted()) more without a name")
      }
    }
    .navigationTitle("Could not be read")
    .navigationBarTitleDisplayMode(.inline)
  }
}

struct TraktPage: View {
  @Environment(Model.self) private var model
  @Environment(\.dismiss) private var dismiss
  @State private var isAsking = false
  @State private var isConnecting = false

  var body: some View {
    Form {
      Section {
        TraktRow(isConnecting: $isConnecting)
        if case .connected(let last) = model.trakt {
          ValueRow("Fetched", last.map(day) ?? "Not yet")
          Button("Fetch now", systemImage: "arrow.clockwise") { model.fetchTrakt() }
        }
      }
      Section {
        Button("Disconnect", role: .destructive) { isAsking = true }
          .disabled(model.isChangingAccount)
          .confirmationDialog("Disconnect Trakt", isPresented: $isAsking, titleVisibility: .visible)
        {
          Button("Keep what was fetched") { disconnect(deleting: false) }
          Button("Delete what was fetched", role: .destructive) { disconnect(deleting: true) }
        } message: {
          Text("When deleted, a title with something added by hand stays, with its year.")
        }
      }
    }
    .navigationTitle("Trakt")
    .sheet(isPresented: $isConnecting) { ConnectSheet() }
  }

  private func day(_ date: Date) -> String {
    Day(date, in: .current).title(today: .now)
  }

  private func disconnect(deleting: Bool) {
    Task {
      await model.disconnectTrakt(deleting: deleting)
      dismiss()
    }
  }
}
