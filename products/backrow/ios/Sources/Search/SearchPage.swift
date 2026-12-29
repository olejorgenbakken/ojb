import Media
import SwiftUI

struct SearchPage: View {
  @Environment(Model.self) private var model
  let text: String
  @State private var found = Found.nothing
  @State private var chosen: Work?
  @State private var tries = 0

  private enum Found {
    case nothing
    case works([Work])
    case failed(String, isOffline: Bool)
  }

  private nonisolated struct Question: Equatable {
    let name: String, tries: Int
  }

  private var name: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

  var body: some View {
    List {
      if !name.isEmpty {
        switch found {
        case .nothing: EmptyView()
        case .works(let works):
          Section {
            ForEach(works) { work in
              Button {
                chosen = work
              } label: {
                TitleRow(work: work, detail: work.detail)
              }
            }
            if !works.isEmpty { add(.game, "Add “\(name)” as a game") }
          }
          if works.isEmpty {
            Section {
              byHand
            } header: {
              Text("Nothing found for “\(name)”")
            } footer: {
              Text("Without a poster or facts from Trakt.").foregroundStyle(Color.grey)
            }
          }
        case .failed(let reason, let isOffline):
          Section {
            if isOffline {
              Text("Offline. Titles can still be added by hand.")
            } else {
              Text("Search failed. \(reason)")
              Button("Retry", systemImage: "arrow.clockwise") { tries += 1 }
            }
          }
          Section { byHand }
        }
      }
    }
    .navigationTitle("Search")
    .task(id: Question(name: name, tries: tries)) { await search() }
    .sheet(item: $chosen) { AddSheet(work: $0) }
  }

  @ViewBuilder private var byHand: some View {
    add(.film, "Add as a film")
    add(.series, "Add as a series")
    add(.game, "Add as a game")
  }

  private func add(_ kind: Work.Kind, _ label: String) -> some View {
    Button(label, systemImage: "plus") {
      chosen = Work(id: UUID().uuidString, kind: kind, title: name)
    }
  }

  private func search() async {
    guard !name.isEmpty else {
      found = .nothing
      return
    }
    do {
      // Not for each letter. A new letter ends this and begins again.
      try await Task.sleep(for: .milliseconds(300))
      let answer = try await Web.ask(Trakt.search(for: name))
      guard answer.status == 200 else {
        throw Trakt.Access.Failure.refused(status: answer.status)
      }
      let works = try Trakt.found(in: answer.body)
      if Task.isCancelled { return }
      // A search is good without pictures too.
      model.posters.remember((try? Trakt.posters(in: answer.body)) ?? [:], of: works)
      found = .works(works)
    } catch {
      if Task.isCancelled { return }
      found = .failed(Model.reason(error), isOffline: (error as? URLError)?.isOffline ?? false)
    }
  }
}
