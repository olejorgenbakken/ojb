import Media
import SwiftUI

/// The same page for a film, a series and a game: a wide picture, what it is, the answer, and then
/// what leads onward.
struct TitlePage: View {
  @Environment(Model.self) private var model
  @Environment(\.dynamicTypeSize) private var size
  let work: Work
  @State private var found: More?
  @State private var failure: String?
  @State private var tries = 0
  @State private var picture: UIImage?
  @State private var isWhole = false
  /// Why it was suggested, kept while the page is open so that it does not go when it changes.
  @State private var suggestion: Suggestion?
  /// How high what it is about is, whole and as shown.
  @State private var heights = (whole: 0.0, shown: 0.0)
  @State private var isPastName = false
  @State private var network: NetworkStart?
  /// The answers come where the button was, and a double tap is not one of them.
  @State private var isSettling = false
  @AccessibilityFocusState private var isOnSeen: Bool

  private var title: Title? { model.library.known(work) }
  private var known: Work { title?.work ?? work }
  /// At once when it has been open before, or was fetched ahead.
  private var more: More? { found ?? model.pages[work.id] }
  /// A list has most of what stands at the top, before the page has its own answer.
  private var details: Trakt.Details? {
    more?.details ?? (more == nil ? model.details[work.id] : nil)
  }
  private var isSeen: Bool { title?.isSeen == true }
  private var isLarge: Bool { size.isAccessibilitySize }
  private var isWaiting: Bool {
    more == nil && failure == nil && Trakt.details(of: known) != nil
  }
  /// Also while it is on its way, and when it could not be fetched, so that nothing moves.
  private var hasPicture: Bool { picture != nil || isWaiting || details?.picture != nil }

  var body: some View {
    ScrollView {
      VStack(spacing: 0) {
        if hasPicture { wide }
        VStack(alignment: .leading, spacing: 28) {
          VStack(alignment: .leading, spacing: 18) {
            name
            answer
          }
          if more != nil || details != nil { about(more ?? More(details: details)) }
          // Under what is being read, where the still shapes were.
          if let failure { missing(failure) }
          if isWaiting { waiting }
          if !isWaiting {
            groups(more?.details)
            facts(more ?? More())
            // Last, since it is found after the rest, and is not to move anything.
            if let network { NetworkCard(start: network) }
          }
        }
        .padding(.horizontal)
        .padding(.bottom, 28)
        // On a wide screen a value stays near its name.
        .frame(maxWidth: 700)
      }
      .frame(maxWidth: .infinity)
    }
    .ignoresSafeArea(.container, edges: hasPicture ? .top : [])
    .onScrollGeometryChange(for: Bool.self) { [hasPicture] page in
      page.contentOffset.y + page.contentInsets.top
        > (hasPicture ? page.containerSize.height / 3 : 0) + 60
    } action: { _, isPast in
      isPastName = isPast
    }
    .network(.title(known, leads), $network)
    .navigationTitle(known.name)
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      // It stands on the page, until that is scrolled away.
      ToolbarItem(placement: .principal) {
        Text(isPastName ? known.name : "").font(.headline).lineLimit(1)
      }
      ToolbarItemGroup(placement: .topBarTrailing) { menu }
    }
    .onAppear {
      suggestion = suggestion ?? model.taste.next.first { $0.id == work.id }
    }
    .task(id: tries) { await fetch() }
    .task(id: details?.picture) { await fetchPicture() }
    .onChange(of: model.isOnline) {
      guard model.isOnline else { return }
      if failure != nil { retry() }
      if more != nil { Task { await fetchPicture() } }
    }
  }

  private var wide: some View {
    Color(.secondarySystemFill)
      .containerRelativeFrame(.vertical) { height, _ in height / 3 }
      .overlay {
        if let picture {
          Image(uiImage: picture).resizable().scaledToFill().accessibilityIgnoresInvertColors()
        }
      }
      .clipped()
      .overlay(alignment: .top) {
        // The clock and the buttons are to be read on any picture.
        LinearGradient(
          colors: [Color(.systemBackground), Color(.systemBackground).opacity(0)],
          startPoint: .top, endPoint: .bottom
        )
        .frame(height: 110)
      }
      .accessibilityHidden(true)
  }

  private var name: some View {
    HStack(alignment: .top, spacing: 14) {
      // Half of it on the picture. The name is under that, where it can be read.
      if !isLarge { Poster(work: known, width: 108).padding(.top, hasPicture ? -76 : 0) }
      VStack(alignment: .leading) {
        Text(known.name).font(.title2.weight(.semibold)).accessibilityAddTraits(.isHeader)
        Text(detail).font(.subheadline).foregroundStyle(Color.grey)
      }
      .padding(.top, hasPicture ? 10 : 0)
    }
    .accessibilityElement(children: .combine)
  }

  /// "Film, 2017, 1 h 52 min, PG-13". The length of a series is that of an episode, under Facts.
  private var detail: String {
    let minutes = known.kind == .series ? 0 : details?.runtime ?? 0
    let hours = minutes >= 60 ? "\(minutes / 60) h" : nil
    let rest = minutes % 60 > 0 ? "\(minutes % 60) min" : nil
    let length = [hours, rest].compactMap(\.self).joined(separator: " ")
    return [known.detail, length, details?.certification ?? ""].filter { !$0.isEmpty }
      .joined(separator: ", ")
  }

  // MARK: The answer

  @ViewBuilder private var answer: some View {
    if isSeen {
      Card {
        HStack {
          Text(known.kind.seen)
          Spacer()
          RoundButton(name: known.kind.seen, symbol: "checkmark", isOn: true) {
            Task { await model.mark(known, seen: false) }
          }
          .accessibilityFocused($isOnSeen)
        }
        HStack {
          Text("Opinion").accessibilityHidden(true)
          Spacer()
          TitleThumbs(work: known)
        }
        Onward(route: .stoodOut(known, leads)) {
          VStack(alignment: .leading) {
            Text("What stood out")
            Text(stoodOut).font(.subheadline).foregroundStyle(Color.grey)
          }
        }
        .disabled(leads.isEmpty)
      }
      .allowsHitTesting(!isSettling)
    } else {
      MainButton("Mark as \(known.kind.seen.lowercased())", isWide: true) {
        isSettling = true
        Task {
          await model.mark(known, seen: true)
          isOnSeen = true
          try? await Task.sleep(for: .milliseconds(500))
          isSettling = false
        }
      }
      if let suggestion { Text(suggestion).foregroundStyle(Color.grey) }
    }
  }

  /// All that a thumb can be about. Nothing until Trakt has answered.
  private var leads: [Lead] {
    guard let more else { return [] }
    return more.names + (more.details?.genres ?? []).map { Lead(.genre, $0, $0) }
      + (more.details?.subgenres ?? []).map { Lead(.subgenre, $0, $0) }
      + (known.year.map { [Lead(decade: $0)] } ?? [])
      + (more.details?.country.map { [Lead(.country, $0, $0)] } ?? [])
      + (more.series.map { [$0] } ?? [])
  }

  /// "Ida Falk, Crime, not Drama".
  private var stoodOut: String {
    // One who did two things has one thumb.
    var said: [String] = []
    for lead in leads {
      let name =
        switch model.following[lead] {
        case .up: lead.shownName
        case .down: "not \(lead.shownName)"
        case nil: ""
        }
      if !name.isEmpty, !said.contains(name) { said.append(name) }
    }
    return said.isEmpty
      ? "\(known.kind == .series ? "Creator" : "Director"), cast, genre"
      : said.joined(separator: ", ")
  }

  @ViewBuilder private var menu: some View {
    if !isSeen {
      SaveButton(work: known, isSaved: title?.isSavedForLater == true)
    }
    Menu("More", systemImage: "ellipsis") {
      if isSeen {
        SaveButton(work: known, isSaved: title?.isSavedForLater == true)
        if title?.opinion != nil {
          Button("Remove opinion", systemImage: "minus.circle") {
            Task { await model.answer(nil, about: known) }
          }
        }
      } else {
        let isRefused = title?.isNotInterested == true
        Toggle(
          "Not interested", systemImage: "hand.thumbsdown",
          isOn: Binding(
            get: { isRefused }, set: { isOn in Task { await model.refuse(known, isOn) } }))
      }
    }
  }

  // MARK: What Trakt says

  /// Still shapes where it will be.
  private var waiting: some View {
    VStack(alignment: .leading, spacing: 28) {
      if (details?.overview ?? "").isEmpty { RoundedRectangle(cornerRadius: 8).frame(height: 88) }
      if !isLarge {
        HStack(spacing: 12) {
          ForEach(0..<3, id: \.self) { _ in
            RoundedRectangle(cornerRadius: 8).frame(width: 108, height: 162)
          }
        }
      }
      RoundedRectangle(cornerRadius: 26).frame(height: 210)
    }
    .foregroundStyle(Color(.secondarySystemFill))
    .accessibilityHidden(true)
  }

  private func missing(_ failure: String) -> some View {
    VStack(alignment: .leading) {
      Text("\(more == nil ? "The rest comes from Trakt." : "Some is missing.") \(failure)")
      if model.isOnline {
        Button("Retry", systemImage: "arrow.clockwise") { retry() }.buttonStyle(.glass)
      }
    }
  }

  /// What it is about first, and then what leads onward. A part with nothing in it is not there.
  @ViewBuilder private func about(_ more: More) -> some View {
    if !isWaiting, more.isEmpty, more.missing == nil {
      Text("Trakt has nothing more about this one.").foregroundStyle(Color.grey)
    }
    let overview = more.details?.overview ?? ""
    let trailer = more.details?.trailerPage
    if !overview.isEmpty || trailer != nil {
      VStack(alignment: .leading) {
        if !overview.isEmpty { words(overview) }
        HStack {
          if !isWhole, heights.whole > heights.shown + 1 {
            Button("More") { isWhole = true }.buttonStyle(.bordered)
          }
          if let trailer {
            Link(destination: trailer) { Label("Trailer", systemImage: "play") }
              .buttonStyle(.bordered)
          }
        }
        .buttonBorderShape(.capsule)
      }
    }
    if !more.similar.isEmpty { similar(more.similar) }
    if !more.seasons.isEmpty {
      part("Seasons") {
        Card {
          ForEach(more.seasons) { season in
            ValueRow(
              season.number == 0 ? "Specials" : "Season \(season.number)",
              counted(season.episodes, "episode", "episodes"))
          }
        }
      }
    }
    if !more.people.isEmpty {
      part("People") {
        Card {
          ForEach(more.people.prefix(4)) { credit in
            Onward(route: .titles(.person(credit.person))) { PersonWords(credit: credit) }
              .contextMenu { LeadMenu(lead: credit.lead) }
          }
          if more.people.count > 4 {
            Onward(route: .people(more.people)) {
              ValueRow("All people", more.people.count.formatted())
            }
          }
        }
      }
    }
  }

  /// Four lines at first. The whole text is measured behind them, to know if there is more.
  private func words(_ overview: String) -> some View {
    Text(overview).lineLimit(isWhole ? nil : 4)
      .onGeometryChange(for: Double.self) {
        $0.size.height
      } action: {
        heights.shown = $0
      }
      .background(alignment: .top) {
        Text(overview).fixedSize(horizontal: false, vertical: true).hidden()
          .onGeometryChange(for: Double.self) {
            $0.size.height
          } action: {
            heights.whole = $0
          }
      }
  }

  private func part(_ name: String, @ViewBuilder _ content: () -> some View) -> some View {
    VStack(alignment: .leading) {
      Text(name).font(.title3.weight(.semibold)).accessibilityAddTraits(.isHeader)
      content()
    }
  }

  private func similar(_ titles: [Trakt.Listed]) -> some View {
    VStack(alignment: .leading) {
      // At the largest text this is the way to them, since posters side by side have no room.
      Onward(route: .titles(.similar(known))) {
        Text("Similar").font(.title3.weight(.semibold)).accessibilityAddTraits(.isHeader)
      }
      if !isLarge {
        ScrollView(.horizontal, showsIndicators: false) {
          LazyHStack(spacing: 12) {
            ForEach(titles) { title in
              NavigationLink(value: Route.title(title.work)) {
                SeenPoster(work: title.work, width: 108)
              }
              .buttonStyle(.plain)
              .contextMenu { TitleMenu(work: title.work) }
            }
          }
        }
        .contentMargins(.horizontal, 16)
        .padding(.horizontal, -16)
      }
    }
  }

  @ViewBuilder private func groups(_ details: Trakt.Details?) -> some View {
    let groups =
      (details?.genres ?? []).map { Trakt.Group(genre: $0) }
      + (details?.subgenres ?? []).map { Trakt.Group(subgenre: $0) }
      + (known.year.map { [Trakt.Group(decade: $0 / 10 * 10)] } ?? [])
      + (details?.country.map { [Trakt.Group(country: $0)] } ?? [])
    if !groups.isEmpty {
      part("More like this") {
        if isLarge {
          VStack(alignment: .leading) { ForEach(groups, id: \.self, content: button) }
        } else {
          ScrollView(.horizontal, showsIndicators: false) {
            HStack { ForEach(groups, id: \.self, content: button) }
          }
          .contentMargins(.horizontal, 16)
          .padding(.horizontal, -16)
        }
      }
    }
  }

  private func button(_ group: Trakt.Group) -> some View {
    NavigationLink(group.name, value: Route.titles(.group(group)))
      .buttonStyle(.bordered).buttonBorderShape(.capsule).controlSize(.large)
      .contextMenu { if let lead = group.lead { LeadMenu(lead: lead) } }
  }

  /// These lead nowhere, since Trakt has no list of the titles of a studio or in a language.
  @ViewBuilder private func facts(_ more: More) -> some View {
    let runtime = known.kind == .series ? more.details?.runtime ?? 0 : 0
    let language = more.details?.language.flatMap {
      Locale(identifier: "en").localizedString(forLanguageCode: $0)
    }
    let rating = more.details?.rating ?? 0
    let imdb = known.numbers[.imdb].flatMap { URL(string: "https://www.imdb.com/title/\($0)/") }
    if runtime > 0 || language != nil || !more.studios.isEmpty || rating > 0 || imdb != nil
      || title?.rating != nil
    {
      part("Facts") {
        Card {
          if runtime > 0 { ValueRow("Episode length", "\(runtime.formatted()) min") }
          if let language { ValueRow("Language", language) }
          if !more.studios.isEmpty {
            ValueRow(
              more.studios.count == 1 ? "Studio" : "Studios", more.studios.joined(separator: ", "))
          }
          if rating > 0 { ValueRow("Average at Trakt", outOfTen(rating)) }
          // What an account had given it, from the first versions of the app.
          if let given = title?.rating { ValueRow("Given at Trakt", outOfTen(given)) }
          if let imdb { Link("IMDb", destination: imdb) }
        }
      }
    }
  }

  private func outOfTen(_ rating: Double) -> String {
    "\(rating.formatted(.number.precision(.fractionLength(0...1)))) of 10"
  }

  // MARK: Fetching

  private func retry() {
    failure = nil
    tries += 1
  }

  private func fetch() async {
    // Only once, also when the page is shown again after one that was opened from it.
    guard more == nil || more?.missing != nil, Trakt.details(of: known) != nil else { return }
    do {
      let more = try await More.fetch(known)
      if Task.isCancelled { return }
      model.keep(more, for: work)
      found = more
      failure = more.missing.map(Model.reason)
    } catch {
      if !Task.isCancelled { failure = Model.reason(error) }
    }
  }

  private func fetchPicture() async {
    if picture != nil { return }
    let found = await model.posters.wide(known, at: details?.picture)
    if !Task.isCancelled, let found { picture = found }
  }
}
