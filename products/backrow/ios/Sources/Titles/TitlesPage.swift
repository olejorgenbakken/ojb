import Media
import SwiftUI

/// The titles of a person, of a genre, a decade or a country, or like another one. A tap opens the
/// title, and after "Mark" it means seen.
struct TitlesPage: View {
  @Environment(Model.self) private var model
  @Environment(\.dynamicTypeSize) private var size
  let listing: Listing
  @State private var found: [Trakt.Listed]?
  @State private var failure: String?
  /// Those at IMDb that Trakt is not asked about yet.
  @State private var numbers: [String] = []
  @State private var isNearEnd = true
  @State private var tries = 0
  @State private var links: [Trakt.Link]?
  @State private var chosen = Narrowing()
  @State private var network: NetworkStart?
  /// How it was when "Mark" was chosen, so that nothing moves while it is on.
  @State private var before: Library?

  private nonisolated struct Need: Equatable {
    let isNearEnd: Bool, left: Int, tries: Int
  }

  /// At once when it has been open before.
  private var titles: [Trakt.Listed]? { found ?? model.listings[listing] }

  var body: some View {
    let library = before ?? model.library
    let all = titles ?? []
    let left = chosen.titles(in: all, library)
    let seen = left.filter { library.known($0.work)?.isSeen == true }
    let rest = left.filter { library.known($0.work)?.isSeen != true }
    ScrollView {
      if let lead = listing.lead {
        if lead.isPerson, !size.isAccessibilitySize {
          Portrait(person: lead.number, width: 120).padding(.top)
        }
        Card {
          LeadRow(lead: lead, place: .ownPage)
          if listing.lead != nil, model.isSuggesting { NetworkRow(start: network) }
          if case .person = listing { LinksRow(links: links) }
          if case .studio(let studio) = listing,
            let page = model.openFacts.page(ofStudio: studio.name)
          {
            LinksRow(links: [page])
          }
        }
        .padding([.horizontal, .top])
      }
      LazyVGrid(columns: .posters(size), alignment: .leading, spacing: 8) {
        if titles == nil, failure == nil { waiting(12) }
        section("Seen", seen)
        section("Not seen", rest, waiting: failure == nil ? min(12, numbers.count) : 0)
      }
      .padding(.horizontal)
      words(all, hasLeft: !left.isEmpty || !numbers.isEmpty)
    }
    // Two screens before the end, so that it is seldom seen.
    .onScrollGeometryChange(for: Bool.self) { page in
      page.visibleRect.maxY > page.contentSize.height - 2 * page.containerSize.height
    } action: { _, isNear in
      isNearEnd = isNear
    }
    .network(listing.lead.map { .name($0) }, $network)
    .navigationTitle(listing.name)
    .navigationSubtitle(titles == nil ? "" : count(all))
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      ToolbarItemGroup(placement: .topBarTrailing) {
        if !all.isEmpty {
          // It only has what is there, so it waits until all are.
          if numbers.isEmpty { filter(chosen.options(in: all, library)) }
          if before == nil {
            Button("Mark") { before = model.library }
          } else {
            Button("Done") { before = nil }
          }
        }
      }
    }
    .task(id: tries) { await fetch() }
    .task(id: Need(isNearEnd: isNearEnd, left: numbers.count, tries: tries)) { await fetchMore() }
    .task(id: model.isOnline) { await fetchLinks() }
    .onChange(of: model.isOnline) { if model.isOnline, failure != nil { retry() } }
  }

  @ViewBuilder private func section(
    _ name: String, _ titles: [Trakt.Listed], waiting count: Int = 0
  ) -> some View {
    if !titles.isEmpty || count > 0 {
      Section {
        ForEach(titles) { title in
          if before != nil {
            ChoiceCell(work: title.work)
          } else {
            NavigationLink(value: Route.title(title.work)) { SeenPoster(work: title.work) }
              .buttonStyle(.plain)
              .contextMenu { TitleMenu(work: title.work) }
          }
        }
        waiting(count)
      } header: {
        Text(name).font(.title2.weight(.semibold)).padding(.top)
          .accessibilityAddTraits(.isHeader)
      }
    }
  }

  /// Still shapes where the posters will be.
  private func waiting(_ count: Int) -> some View {
    ForEach(0..<count, id: \.self) { _ in
      RoundedRectangle(cornerRadius: 8).fill(Color(.secondarySystemFill))
        .aspectRatio(size.isAccessibilitySize ? 5 : 2 / 3, contentMode: .fit)
        .accessibilityHidden(true)
    }
  }

  @ViewBuilder private func words(_ all: [Trakt.Listed], hasLeft: Bool) -> some View {
    VStack(alignment: .leading) {
      if let failure {
        Text("The titles come from Trakt. \(failure)")
        // Without a connection they come by themselves when it is back.
        if model.isOnline { Button("Retry") { retry() }.buttonStyle(.glass) }
      } else if titles?.isEmpty == true, numbers.isEmpty {
        Text("Trakt has no titles here.")
      } else if !all.isEmpty, !hasLeft {
        // The last one was marked while the filter was on.
        Text("No titles match.")
        Button("Clear filters") { chosen = Narrowing() }.buttonStyle(.glass)
      } else if listing.isMostWatched, !all.isEmpty {
        Text("The most watched at Trakt. There can be more.").foregroundStyle(Color.grey)
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding()
  }

  private func count(_ all: [Trakt.Listed]) -> String {
    let seen = all.count { model.library.known($0.work)?.isSeen == true }
    return "\(seen.formatted()) of \((all.count + numbers.count).formatted()) seen"
  }

  private func filter(_ options: Narrowing.Options) -> some View {
    Menu {
      choice("Kind", "movieclapper", \.kind, options.kinds.sorted { $0.name < $1.name }) {
        $0 == .film ? "Films" : $0.name
      }
      choice("Seen", "checkmark", \.state, Narrowing.State.allCases.filter(options.states.contains))
      {
        $0.name
      }
      choice("Role", "person", \.role, options.roles.sorted()) { $0.localizedCapitalized }
      choice("Genre", Lead.Kind.genre.symbol, \.genre, options.genres.sorted()) {
        Trakt.Group.name(ofSlug: $0)
      }
      choice("Subgenre", Lead.Kind.subgenre.symbol, \.subgenre, options.subgenres.sorted()) {
        Trakt.Group.name(ofSlug: $0)
      }
      choice("Decade", Lead.Kind.decade.symbol, \.decade, options.decades.sorted(by: >)) {
        "\($0)s"
      }
      choice(
        "Country", Lead.Kind.country.symbol, \.country,
        options.countries.sorted {
          Trakt.Group.name(ofCountry: $0) < Trakt.Group.name(ofCountry: $1)
        }
      ) { Trakt.Group.name(ofCountry: $0) }
      choice(
        "Language", Lead.Kind.language.symbol, \.language,
        options.languages.sorted {
          Trakt.Group.name(ofLanguage: $0) < Trakt.Group.name(ofLanguage: $1)
        }
      ) { Trakt.Group.name(ofLanguage: $0) }
      choice("Channel", Lead.Kind.channel.symbol, \.channel, options.channels.sorted()) { $0 }
      if isFiltered {
        Button("Clear filters", systemImage: "xmark") { chosen = Narrowing() }
      }
    } label: {
      Label(
        "Filter",
        systemImage: isFiltered
          ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease")
    }
    .accessibilityValue(isFiltered ? "On" : "Off")
  }

  private var isFiltered: Bool { chosen != Narrowing() }

  /// Left out when there is nothing to choose between.
  @ViewBuilder private func choice<Value: Hashable>(
    _ name: String, _ symbol: String, _ part: WritableKeyPath<Narrowing, Value?>, _ values: [Value],
    _ word: @escaping (Value) -> String
  ) -> some View {
    if values.count > 1 || chosen[keyPath: part] != nil {
      Picker(
        name, systemImage: symbol,
        selection: Binding(get: { chosen[keyPath: part] }, set: { chosen[keyPath: part] = $0 })
      ) {
        Text("Any").tag(Value?.none)
        ForEach(values, id: \.self) { Text(word($0)).tag(Optional($0)) }
      }
      .pickerStyle(.menu)
    }
  }

  private func retry() {
    failure = nil
    tries += 1
  }

  private func fetchLinks() async {
    guard case .person(let person) = listing, links == nil else { return }
    let found = await Web.page(Trakt.about(person), Trakt.links(ofPersonIn:))
    // Not there without a connection, and asked for again when it is back.
    if case .success(let found) = found, !Task.isCancelled { links = found ?? [] }
  }

  /// The next ones of a place, a subject and so on. One that fails is asked for again with "Retry".
  private func fetchMore() async {
    guard isNearEnd, failure == nil, !numbers.isEmpty else { return }
    let more = await Listing.fetch(numbers.prefix(24))
    if Task.isCancelled { return }
    model.remember(more.titles)
    let all = (found ?? []) + more.titles
    found = all
    model.listings[listing] = all
    failure = more.failure.map(Model.reason)
    numbers.removeAll(where: more.answered.contains)
  }

  private func fetch() async {
    if case .open(let lead) = listing {
      if found != nil { return }
      let old = model.listings[listing] ?? []
      let had = Set(old.compactMap { $0.work.numbers[.imdb] })
      let isNew = { (title: Trakt.Listed) in title.work.numbers[.imdb].map(had.contains) != true }
      // What is seen is in the library, so it is there at once and nothing comes before it later.
      let (known, rest) = model.library.titles(of: lead)
      numbers = rest.filter { !had.contains($0) }
      found = known.filter(isNew) + old
      return
    }
    // The page is shown again when one that was opened from it is closed.
    guard titles == nil else { return }
    do {
      let titles = try await listing.fetch()
      if Task.isCancelled { return }
      model.remember(titles)
      model.listings[listing] = titles
      found = titles
      failure = nil
    } catch {
      if !Task.isCancelled { failure = Model.reason(error) }
    }
  }
}

/// Everybody who worked on a title.
struct PeoplePage: View {
  let people: [Trakt.Credit]

  var body: some View {
    List(people) { PersonRow(credit: $0) }
      .navigationTitle("People")
      .navigationSubtitle(people.count.formatted())
  }
}

struct PersonRow: View {
  let credit: Trakt.Credit

  var body: some View {
    NavigationLink(value: Route.titles(.person(credit.person))) { PersonWords(credit: credit) }
      .contextMenu { LeadMenu(lead: credit.lead) }
  }
}

extension Trakt.Credit {
  var lead: Lead { Lead(.person, String(person.id), person.name) }
}

extension Narrowing.State {
  var name: String {
    switch self {
    case .seen: "Seen"
    case .notSeen: "Not seen"
    case .liked: "Liked"
    case .disliked: "Disliked"
    case .unanswered: "No opinion"
    }
  }
}

struct PersonWords: View {
  let credit: Trakt.Credit

  var body: some View {
    HStack {
      LeadPicture(lead: credit.lead)
      VStack(alignment: .leading) {
        Text(credit.person.name)
        if !credit.work.isEmpty {
          Text(credit.work.joined(separator: ", ")).font(.subheadline).foregroundStyle(Color.grey)
            .lineLimit(2)
        }
      }
    }
    .accessibilityElement(children: .combine)
  }
}
