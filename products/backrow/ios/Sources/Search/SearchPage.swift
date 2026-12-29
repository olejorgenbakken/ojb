import Media
import SwiftUI

struct SearchPage: View {
  @Environment(Model.self) private var model
  let text: String
  @State private var found = Found.nothing
  @State private var answered: Question?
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

  private var question: Question { Question(name: name, tries: tries) }

  var body: some View {
    List {
      if !name.isEmpty {
        switch found {
        case .works(let works) where !works.isEmpty:
          Section {
            // First, since Trakt has no games, and a film it does not know can have others like it.
            DisclosureGroup("Add “\(name)” by hand") { byHand }
          }
          Section {
            ForEach(works) { work in
              NavigationLink(value: Route.title(work)) {
                TitleRow(work: work, detail: detail(of: work))
              }
            }
          }
        // What was said of another text is not true of this one.
        case _ where answered != question: Text("Searching").foregroundStyle(Color.grey)
        case .nothing: EmptyView()
        case .works:
          Section {
            byHand
          } header: {
            Text("Nothing found for “\(name)”")
          } footer: {
            Text("Without a poster or facts from Trakt.").foregroundStyle(Color.grey)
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
    .task(id: question) { await search() }
  }

  @ViewBuilder private var byHand: some View {
    add(.film, "Add as a film")
    add(.series, "Add as a series")
    add(.game, "Add as a game")
  }

  /// Nothing is saved before something is said about it on its page.
  private func add(_ kind: Work.Kind, _ label: String) -> some View {
    let work = Work(id: "typed \(kind.rawValue) \(name.lowercased())", kind: kind, title: name)
    return NavigationLink(value: Route.title(work)) { Label(label, systemImage: "plus") }
  }

  private func detail(of work: Work) -> String {
    model.library.known(work)?.isSeen == true ? "\(work.detail). Seen" : work.detail
  }

  private func search() async {
    guard !name.isEmpty else {
      found = .nothing
      answered = nil
      return
    }
    let question = question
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
      answered = question
    } catch {
      if Task.isCancelled { return }
      found = .failed(Model.reason(error), isOffline: (error as? URLError)?.isOffline ?? false)
      answered = question
    }
  }
}
