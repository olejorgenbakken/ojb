import Media
import SwiftUI

struct SearchPage: View {
  /// Changes with each tap on the tab while the page is open.
  let taps: Int
  @Environment(Model.self) private var model
  @State private var genres: [Trakt.Genre] = []
  /// More than two hundred, so they are only searched in.
  @State private var subgenres: [Trakt.Genre] = []
  @State private var found = Found.nothing
  @State private var answered: Question?
  @State private var isAsking = false
  @FocusState private var isTyping: Bool

  private enum Found {
    case nothing
    case all(leads: [Lead], works: [Work])
    case failed(String)
  }

  private nonisolated struct Question: Equatable {
    let name: String, turn: Int, isWaiting: Bool
  }

  private var name: String { model.searched.trimmingCharacters(in: .whitespacesAndNewlines) }

  private var question: Question {
    Question(name: name, turn: model.searchTurn, isWaiting: isWaiting)
  }

  /// Words from another app can be private, and are not sent before it is allowed. The address of a title is looked up.
  private var isWaiting: Bool {
    model.isFromSharing && model.maySearchShared != true && !Shared.isAddress(name)
  }

  var body: some View {
    @Bindable var model = model
    List {
      if name.isEmpty {
        Section {
          describe
        } header: {
          if let origin = model.sharedWithoutTitle {
            Text("No title found in the \(origin)")
              .font(.body).foregroundStyle(Color.primary).textCase(nil)
          }
        }
        groups("Genres", genres.map { Lead(.genre, $0.slug, $0.name) })
        groups("Decades", decades)
      } else if isWaiting {
        describe
      } else {
        let known = matching
        groups("Genres, places and more", known)
        switch found {
        case .all(let leads, let works) where !(leads.isEmpty && works.isEmpty):
          groups("People", leads.filter { $0.kind == .person })
          groups("Series of films", leads.filter { $0.kind == .series })
          titles(works)
        // What was said of another text is not true of this one.
        case _ where answered != question: Text("Searching").foregroundStyle(Color.grey)
        case .nothing: EmptyView()
        case .all:
          if known.isEmpty { Text("Nothing found for “\(name)”") }
          describe
        case .failed(let reason):
          Text("Search failed. \(reason)")
          // Without a connection it is searched for again when it is back.
          if model.isOnline {
            Button("Retry", systemImage: "arrow.clockwise") { model.searchTurn += 1 }
          }
        }
      }
    }
    // Inside the stack, and without activation on the tabs. Then the × closes the keyboard, and Search stays.
    .searchable(
      text: $model.searched, isPresented: $model.isSearching,
      placement: .navigationBarDrawer(displayMode: .always), prompt: "Titles, people, genres"
    )
    .searchFocused($isTyping)
    // The system has gone back to this page before it comes here.
    .onChange(of: taps) { isTyping = true }
    .onSubmit(of: .search) { model.isFromSharing = false }
    .navigationTitle("Search")
    // It is small when the page opens in any case, and would be large after the ×, with the field further down.
    .navigationBarTitleDisplayMode(.inline)
    .alert("Search Trakt for what you share?", isPresented: $isAsking) {
      Button("Allow") { model.maySearchShared = true }
      Button("Don't Allow", role: .cancel) { model.maySearchShared = false }
    } message: {
      Text("Backrow sends the words to Trakt to find the film or series, each time you share.")
    }
    .onDisappear { model.sharedWithoutTitle = nil }
    .task(id: question) { await search() }
    .task(id: model.isOnline) { await fetchGenres() }
    .onChange(of: model.isOnline) {
      if model.isOnline, case .failed = found { model.searchTurn += 1 }
    }
  }

  private var describe: some View {
    NavigationLink(value: Route.describe) {
      Label("Describe a film or series", systemImage: "sparkle.magnifyingglass")
    }
  }

  @ViewBuilder private func groups(_ name: String, _ leads: [Lead]) -> some View {
    if let first = leads.first {
      // Where all are the same, the symbol stands once.
      let isSame = !first.isPerson && leads.allSatisfy { $0.symbol == first.symbol }
      Section {
        ForEach(leads) { lead in
          if let listing = lead.listing(in: model.library) {
            NavigationLink(value: Route.titles(listing)) {
              HStack {
                if !isSame { LeadPicture(lead: lead) }
                Text(lead.shownName)
              }
            }
            .contextMenu { LeadMenu(lead: lead) }
          }
        }
      } header: {
        if isSame { Label(name, systemImage: first.symbol) } else { Text(name) }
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
    // Trakt has Norwegian under one code, and not under its two written forms.
    let languages = Locale.LanguageCode.isoLanguageCodes.map(\.identifier)
      .filter { $0.count == 2 && !["nb", "nn"].contains($0) }.map { Lead(.language, $0, $0) }
    var all = genres.map { Lead(.genre, $0.slug, $0.name) }
    all += subgenres.map { Lead(.subgenre, $0.slug, $0.name) }
    all += decades + countries + languages + model.openFacts.leads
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
    let read: @Sendable (Data) throws -> (genres: [Trakt.Genre], subgenres: [Trakt.Genre]) = {
      (try Trakt.genres(in: $0), try Trakt.subgenres(in: $0))
    }
    async let films = Web.part(Trakt.genres(of: .film), read)
    async let series = Web.part(Trakt.genres(of: .series), read)
    let all = [await films, await series].compactMap { try? $0.get() }
    let sorted = { (some: [Trakt.Genre]) in
      Set(some).filter { $0.slug != "none" }.sorted { $0.name < $1.name }
    }
    genres = sorted(all.flatMap(\.genres))
    subgenres = sorted(all.flatMap(\.subgenres))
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
    if isWaiting {
      guard model.maySearchShared == nil else { return }
      // One that could not be shown would else count as shown.
      isAsking = false
      // A page that lay over the tabs is on its way out, and then the field opens. Nothing can be shown until both are
      // done. After 0.7 seconds the question never came.
      try? await Task.sleep(for: .milliseconds(1500))
      if !Task.isCancelled, isWaiting, model.maySearchShared == nil { isAsking = true }
      return
    }
    // What was asked, since something else can be shared or written before the answer.
    let question = question
    let isAddress = Shared.isAddress(question.name)
    let shared = isAddress ? Shared(typed: question.name) : nil
    // A link can have only a name in it.
    let words: String? =
      switch shared {
      case .words(let name), .article(let name): name
      default: isAddress ? nil : question.name
      }
    // What was found for the one that was shared before is not true of this one.
    if answered?.turn != question.turn { found = .nothing }
    do {
      // Not for each letter. A new letter ends this and begins again.
      try await Task.sleep(for: .milliseconds(300))
      guard let words else {
        // An address that says nothing of a title or a person is not sent anywhere.
        var titles: [Trakt.Listed] = []
        var people: (leads: [Lead], portraits: [String: URL?]) = ([], [:])
        if let shared {
          (titles, people) =
            try await Web.ask(shared.request) {
              (try shared.titles(in: $0), try shared.people(in: $0))
            } ?? (titles, people)
        }
        guard !Task.isCancelled, question == self.question else { return }
        model.posters.remember(people.portraits)
        model.remember(titles)
        found = .all(leads: people.leads, works: titles.map(\.work))
        answered = question
        if model.isFromSharing {
          model.isFromSharing = false
          if titles.count == 1 { model.searchPath = [.title(titles[0].work)] }
        }
        return
      }
      async let people = Web.part(Trakt.searchPeople(words)) {
        (leads: try Trakt.leads(in: $0), portraits: try Trakt.portraits(in: $0))
      }
      async let series = Web.part(Trakt.searchSeriesOfFilms(words), Trakt.leads(in:))
      let titles = try Trakt.listed(in: await Web.data(for: Trakt.search(for: words)))
        .compactMap(\.self)
      // The titles are shown also when the others fail.
      let known = try? await people.get()
      let leads = [known?.leads, try? await series.get()].flatMap { ($0 ?? []).prefix(4) }
      guard !Task.isCancelled, question == self.question else { return }
      model.posters.remember(known?.portraits ?? [:])
      model.remember(titles)
      found = .all(leads: leads, works: titles.map(\.work))
      answered = question
    } catch {
      guard !Task.isCancelled, question == self.question else { return }
      found = .failed(Model.reason(error))
      answered = question
    }
  }
}
