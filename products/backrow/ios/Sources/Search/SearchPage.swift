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
                HStack {
                  TitleRow(work: work, detail: work.detail)
                  Spacer(minLength: 0)
                  check(work)
                }
              }
              .accessibilityValue(isSeen(work) ? "Seen" : "")
              // The check is a button in a button, which VoiceOver cannot reach.
              .accessibilityAction(named: isSeen(work) ? "Not seen" : "Mark as seen") {
                mark(work)
              }
            }
          }
        // What was said of another text is not true of this one.
        case _ where answered != question: Text("Searching").foregroundStyle(Color.grey)
        case .nothing: EmptyView()
        case .works: Text("Nothing found for “\(name)”")
        case .failed(let reason):
          Text("Search failed. \(reason)")
          // Without a connection it is searched for again when it is back.
          if model.isOnline {
            Button("Retry", systemImage: "arrow.clockwise") { tries += 1 }
          }
        }
      }
    }
    .navigationTitle("Search")
    .task(id: question) { await search() }
    .onChange(of: model.isOnline) {
      if model.isOnline, case .failed = found { tries += 1 }
    }
  }

  private func check(_ work: Work) -> some View {
    Button {
      mark(work)
    } label: {
      Image(systemName: isSeen(work) ? "checkmark.circle.fill" : "circle")
        .font(.title2)
        .frame(minWidth: 44, minHeight: 44)
        .contentShape(.rect)
    }
    // Then a tap on it does not open the row.
    .buttonStyle(.borderless)
    .accessibilityHidden(true)
  }

  private func isSeen(_ work: Work) -> Bool { model.library.known(work)?.isSeen == true }

  private func mark(_ work: Work) {
    Task { await model.mark(work, seen: !isSeen(work)) }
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
