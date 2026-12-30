import Media
import SwiftUI

/// What somebody remembers of a film or a series, and the ones that fit best.
struct DescribePage: View {
  @Environment(Model.self) private var model
  @State private var text = ""
  @State private var found: [Work]?
  @State private var isFinding = false
  @State private var problem: String?
  @FocusState private var isWriting: Bool

  var body: some View {
    List {
      switch model.finder.state {
      case .unknown: EmptyView()
      case .missing:
        Section {
          Button("Download", systemImage: "arrow.down.circle", action: download)
        } header: {
          Text("Describe a film or series, and find its name").textCase(nil)
        } footer: {
          Text(
            """
            The search happens on this \(UIDevice.current.model). It needs \
            \(Finder.size.formatted(.byteCount(style: .file))), fetched once from GitHub.
            """
          )
          .foregroundStyle(Color.grey)
        }
      case .fetching(let progress):
        ProgressView(progress)
      case .ready(let reader):
        Section {
          TextField("Such as: a rat wants to be a chef in Paris", text: $text, axis: .vertical)
            .lineLimit(3...8)
            .focused($isWriting)
            // It has more than one line, and a description has no use for a new one.
            .onChange(of: text) {
              guard text.contains("\n") else { return }
              text = words.replacing("\n", with: " ")
              find(in: reader)
            }
            .submitLabel(.search)
          Button("Find", systemImage: "sparkle.magnifyingglass") { find(in: reader) }
            .disabled(words.isEmpty || isFinding)
        } footer: {
          Text("In English. What is written stays on this \(UIDevice.current.model).")
            .foregroundStyle(Color.grey)
        }
        .onAppear { isWriting = found == nil }
        if isFinding {
          Text("Searching").foregroundStyle(Color.grey)
        } else if let found {
          titles(found)
        }
      }
      if let problem { Text(problem) }
    }
    .navigationTitle("Describe")
    .task { await model.finder.open() }
  }

  private var words: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

  @ViewBuilder private func titles(_ works: [Work]) -> some View {
    Section("Closest first") {
      ForEach(works) { work in
        NavigationLink(value: Route.title(work)) { TitleRow(work: work, detail: work.detail) }
          .contextMenu { TitleMenu(work: work) }
      }
    }
  }

  private func download() {
    problem = nil
    Task {
      do {
        try await model.finder.fetch()
      } catch {
        problem = "Not downloaded. \(Model.reason(error))"
      }
    }
  }

  private func find(in reader: StoryReader) {
    guard !words.isEmpty, !isFinding else { return }
    (isFinding, isWriting, problem) = (true, false, nil)
    Task {
      defer { isFinding = false }
      do {
        // Two articles can have the same number.
        var numbers: [String] = []
        for title in try await reader.titles(for: words) where !numbers.contains(title.number) {
          numbers.append(title.number)
        }
        // Trakt knows the rest about them. It is told which ones, and not what was written.
        let (titles, _, failure) = await Listing.fetch(numbers[...])
        if let failure, titles.isEmpty { throw failure }
        model.remember(titles)
        found = titles.map(\.work)
      } catch {
        problem = "Search failed. \(Model.reason(error))"
      }
    }
  }
}
