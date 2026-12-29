import Media
import SwiftUI

struct SearchPage: View {
  @Environment(Model.self) private var model
  @State private var text = ""
  @State private var genres: [Trakt.Genre] = []
  @State private var found = Found.nothing
  @State private var answered: Question?
  @State private var tries = 0

  private enum Found {
    case nothing
    case all(leads: [Lead], works: [Work])
    case failed(String)
  }

  private nonisolated struct Question: Equatable {
    let name: String, tries: Int
  }

  private var name: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

  private var question: Question { Question(name: name, tries: tries) }

  var body: some View {
    List {
      if name.isEmpty {
        groups("Genres", genres.map { Lead(.genre, $0.slug, $0.name) })
        groups("Decades", decades)
      } else {
        let known = matching
        groups("Genres, decades and countries", known)
        switch found {
        case .all(let leads, let works) where !(leads.isEmpty && works.isEmpty):
          groups("People", leads.filter { $0.kind == .person })
          groups("Series of films", leads.filter { $0.kind == .series })
          titles(works)
        // What was said of another text is not true of this one.
        case _ where answered != question: Text("Searching").foregroundStyle(Color.grey)
        case .nothing: EmptyView()
        case .all: if known.isEmpty { Text("Nothing found for “\(name)”") }
        case .failed(let reason):
          Text("Search failed. \(reason)")
          // Without a connection it is searched for again when it is back.
          if model.isOnline {
            Button("Retry", systemImage: "arrow.clockwise") { tries += 1 }
          }
        }
      }
    }
    // On this page alone. On the tabs together it lies over the others too.
    .searchable(text: $text, prompt: "Titles, people, genres")
    .navigationTitle("Search")
    .task(id: question) { await search() }
    .task(id: model.isOnline) { await fetchGenres() }
    .onChange(of: model.isOnline) {
      if model.isOnline, case .failed = found { tries += 1 }
    }
  }

  @ViewBuilder private func groups(_ name: String, _ leads: [Lead]) -> some View {
    if !leads.isEmpty {
      Section(name) {
        ForEach(leads) { lead in
          if let listing = lead.listing(in: model.library) {
            NavigationLink(lead.shownName, value: Route.titles(listing))
              .contextMenu { LeadMenu(lead: lead) }
          }
        }
      }
    }
  }

  @ViewBuilder private func titles(_ works: [Work]) -> some View {
    if !works.isEmpty {
      Section("Films and series") {
        ForEach(works) { work in
          NavigationLink(value: Route.title(work)) {
            HStack {
              TitleRow(work: work, detail: work.detail)
              Spacer(minLength: 0)
              check(work)
            }
          }
          .accessibilityValue(isSeen(work) ? "Seen" : "")
          .contextMenu { TitleMenu(work: work) }
          // The check is a button in a button, which VoiceOver cannot reach.
          .accessibilityAction(named: isSeen(work) ? "Not seen" : "Mark as seen") { mark(work) }
        }
      }
    }
  }

  private var decades: [Lead] {
    let last = Calendar(identifier: .gregorian).component(.year, from: .now)
    return stride(from: last, through: 1920, by: -10).map { Lead(decade: $0) }
  }

  /// What the device knows by itself. At most five, so that they do not push the rest away.
  private var matching: [Lead] {
    let countries = Locale.Region.isoRegions.map(\.identifier).filter { $0.count == 2 }
      .map { Lead(.country, $0.lowercased(), $0.lowercased()) }
    let all = genres.map { Lead(.genre, $0.slug, $0.name) } + decades + countries
    // From the start of a word. One letter is in too many.
    return name.count < 2
      ? []
      : Array(
        all.filter { lead in
          " \(lead.shownName)".localizedStandardContains(" \(name)")
        }.prefix(5))
  }

  private func fetchGenres() async {
    guard genres.isEmpty else { return }
    async let films = Web.part(Trakt.genres(of: .film), Trakt.genres(in:))
    async let series = Web.part(Trakt.genres(of: .series), Trakt.genres(in:))
    let all = [await films, await series].compactMap { try? $0.get() }.flatMap(\.self)
    genres = Set(all).filter { $0.slug != "none" }.sorted { $0.name < $1.name }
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
      async let people = Web.part(Trakt.searchPeople(name), Trakt.leads(in:))
      async let series = Web.part(Trakt.searchSeriesOfFilms(name), Trakt.leads(in:))
      let titles = try Trakt.listed(in: await Web.data(for: Trakt.search(for: name)))
        .compactMap(\.self)
      // The titles are shown also when the others fail.
      let leads = [await people, await series].flatMap { part in
        ((try? part.get()) ?? []).prefix(4)
      }
      if Task.isCancelled { return }
      model.posters.remember(titles)
      found = .all(leads: leads, works: titles.map(\.work))
      answered = question
    } catch {
      if Task.isCancelled { return }
      found = .failed(Model.reason(error))
      answered = question
    }
  }
}
