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
    case failed(String)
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
            ForEach(works) { work in
              NavigationLink(value: Route.title(work)) {
                TitleRow(work: work, detail: detail(of: work))
              }
            }
          }
        // What was said of another text is not true of this one.
        case _ where answered != question: Text("Searching").foregroundStyle(Color.grey)
        case .nothing: EmptyView()
        case .works: Text("Nothing found for “\(name)”")
        case .failed(let reason):
          Text("Search failed. \(reason)")
          Button("Retry", systemImage: "arrow.clockwise") { tries += 1 }
        }
      }
    }
    .navigationTitle("Search")
    .task(id: question) { await search() }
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
      let titles = try Trakt.listed(in: await Web.data(for: Trakt.search(for: name)))
        .compactMap(\.self)
      if Task.isCancelled { return }
      model.posters.remember(titles)
      found = .works(titles.map(\.work))
      answered = question
    } catch {
      if Task.isCancelled { return }
      found = .failed(Model.reason(error))
      answered = question
    }
  }
}
