import Media
import SwiftUI

/// What Home and Library show while they have nothing: why, and the way on.
struct EmptyPage: View {
  @Environment(Model.self) private var model
  @State private var isConnecting = false
  let sentence: String

  var body: some View {
    Group {
      if let reason = model.couldNotOpen {
        ContentUnavailableView {
          Text("What is saved could not be opened.").font(.body)
        } description: {
          Text(reason).foregroundStyle(Color.grey)
        } actions: {
          MainButton("Retry") { Task { await model.open() } }
        }
      } else if model.isOpen {
        switch model.trakt {
        case .off, .connected: nothing
        case .fetching(let count):
          ContentUnavailableView {
            Text("Fetching from Trakt").font(.body)
          } description: {
            Text("\(count.formatted()) so far").foregroundStyle(Color.grey)
          }
        case .stopped, .ended, .leaving: List { TraktRow(isConnecting: $isConnecting) }
        }
      }
    }
    .sheet(isPresented: $isConnecting) { ConnectSheet() }
  }

  private var nothing: some View {
    ContentUnavailableView {
      Text(sentence).font(.body)
    } actions: {
      MainButton("Choose from posters") { model.showChoices() }
      if model.trakt == .off {
        Button("Connect Trakt") { isConnecting = true }.buttonStyle(.glass).controlSize(.large)
      }
    }
  }
}
