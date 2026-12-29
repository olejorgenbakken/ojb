import Media
import SwiftUI

/// The same page for a film, a series and a game.
struct TitlePage: View {
  @Environment(Model.self) private var model
  @Environment(\.dynamicTypeSize) private var size
  let work: Work
  @State private var more: More?
  @State private var failure: String?
  @State private var tries = 0

  private var title: Title? { model.library.known(work) }
  private var known: Work { title?.work ?? work }
  private var isSeen: Bool { title?.isSeen == true }

  var body: some View {
    List {
      Section {
        HStack(alignment: .top) {
          if !size.isAccessibilitySize { Poster(work: known, width: 84) }
          VStack(alignment: .leading) {
            Text(known.name).font(.title2.weight(.semibold))
            Text(isSeen ? "\(known.detail). \(known.kind.seen)" : known.detail)
              .font(.subheadline).foregroundStyle(Color.grey)
          }
        }
        .accessibilityElement(children: .combine)
        // In the page, so that nothing lies over the tab bar.
        if size.isAccessibilitySize {
          actions
        } else {
          ViewThatFits(in: .horizontal) {
            HStack { actions }
            VStack(alignment: .leading) { actions }
          }
        }
      }
      if isSeen {
        Section("Opinion") {
          answer(.like, "Liked", "hand.thumbsup")
          answer(.dislike, "Did not like", "hand.thumbsdown")
          answer(.pass, "No opinion", "minus")
        }
      }
      if !isSeen {
        let isRefused = title?.isNotInterested == true
        Section("Suggestions") {
          choice("Not interested", "eye.slash", isChosen: isRefused) {
            await model.refuse(known, !isRefused)
          }
        }
      }
      if let more {
        about(more)
      }
      if let failure {
        Section {
          Text("\(more == nil ? "The rest comes from Trakt." : "Some is missing.") \(failure)")
          if model.isOnline {
            Button("Retry", systemImage: "arrow.clockwise") { retry() }
          }
        }
      }
      if let rating = title?.rating {
        ValueRow("Rating at Trakt", "\(rating.formatted()) of 10")
      }
      let imdb = known.numbers[.imdb].flatMap { URL(string: "https://www.imdb.com/title/\($0)/") }
      if imdb != nil || more?.details?.trailerPage != nil {
        Section("Links") {
          // `Media` has a `Link` too.
          if let page = more?.details?.trailerPage { SwiftUI.Link("Trailer", destination: page) }
          if let imdb { SwiftUI.Link("IMDb", destination: imdb) }
        }
      }
    }
    .navigationTitle(known.name)
    .navigationBarTitleDisplayMode(.inline)
    // It stands on the page, and is here for the way back.
    .toolbar(removing: .title)
    .task(id: tries) { await fetch() }
    .onChange(of: model.isOnline) { if model.isOnline, failure != nil { retry() } }
  }

  /// What it is about first, and then what leads onward. A part with nothing in it is not there.
  @ViewBuilder private func about(_ more: More) -> some View {
    if more.isEmpty, more.missing == nil {
      Text("Trakt has nothing more about this one.").foregroundStyle(Color.grey)
    }
    if let overview = more.details?.overview, !overview.isEmpty { Text(overview) }
    if !more.similar.isEmpty {
      Section("Similar") {
        // Posters side by side have no room for the largest text.
        if !size.isAccessibilitySize {
          ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(spacing: 12) {
              ForEach(more.similar) { title in
                // Several links in one row of a list can open together.
                Button {
                  model.open(title.work)
                } label: {
                  SeenPoster(work: title.work, width: 92)
                }
                .buttonStyle(.plain)
              }
            }
          }
        }
        NavigationLink("All similar", value: Route.titles(.similar(known)))
      }
    }
    if !more.people.isEmpty {
      Section("People") {
        ForEach(more.people.prefix(6)) { PersonRow(credit: $0) }
        if more.people.count > 6 {
          NavigationLink(value: Route.people(more.people)) {
            ValueRow("All people", more.people.count.formatted())
          }
        }
      }
    }
    if !more.seasons.isEmpty {
      Section("Seasons") {
        ForEach(more.seasons) { season in
          ValueRow(
            season.number == 0 ? "Specials" : "Season \(season.number)",
            counted(season.episodes, "episode", "episodes"))
        }
      }
    }
    if known.year != nil || more.details?.genres?.isEmpty == false || more.details?.country != nil {
      Section("More like this") {
        ForEach(more.details?.genres ?? [], id: \.self) { link("Genre", Trakt.Group(genre: $0)) }
        if let year = known.year { link("Decade", Trakt.Group(decade: year / 10 * 10)) }
        if let country = more.details?.country { link("Country", Trakt.Group(country: country)) }
      }
    }
    facts(more)
  }

  private func link(_ name: String, _ group: Trakt.Group) -> some View {
    NavigationLink(value: Route.titles(.group(group))) { ValueRow(name, group.name) }
  }

  /// These lead nowhere, since Trakt has no list of the titles of a studio or in a language.
  @ViewBuilder private func facts(_ more: More) -> some View {
    let runtime = more.details?.runtime ?? 0
    let language = more.details?.language.flatMap {
      Locale(identifier: "en").localizedString(forLanguageCode: $0)
    }
    if runtime > 0 || language != nil || !more.studios.isEmpty {
      Section("Facts") {
        if runtime > 0 {
          ValueRow(
            known.kind == .series ? "Episode length" : "Length", "\(runtime.formatted()) min")
        }
        if let language { ValueRow("Language", language) }
        if !more.studios.isEmpty {
          ValueRow(
            more.studios.count == 1 ? "Studio" : "Studios", more.studios.joined(separator: ", "))
        }
      }
    }
  }

  private func retry() {
    failure = nil
    tries += 1
  }

  private func fetch() async {
    // Only once, also when the page is shown again after one that was opened from it.
    guard more == nil || more?.missing != nil, Trakt.details(of: known) != nil else { return }
    do {
      let found = try await More.fetch(known)
      if Task.isCancelled { return }
      model.posters.remember(found.similar)
      more = found
      failure = found.missing.map(Model.reason)
    } catch {
      if !Task.isCancelled { failure = Model.reason(error) }
    }
  }

  /// A tap on the one that is chosen takes it back.
  private func answer(_ opinion: Fact.Opinion, _ name: String, _ symbol: String) -> some View {
    let isChosen = title?.opinion == opinion
    return choice(name, symbol, isChosen: isChosen) {
      await model.answer(isChosen ? nil : opinion, about: known)
    }
  }

  private func choice(
    _ name: String, _ symbol: String, isChosen: Bool, _ change: @escaping () async -> Bool
  ) -> some View {
    Button {
      Task { _ = await change() }
    } label: {
      HStack {
        Label(name, systemImage: symbol)
        Spacer()
        if isChosen { Image(systemName: "checkmark").accessibilityHidden(true) }
      }
    }
    .accessibilityAddTraits(isChosen ? .isSelected : [])
  }

  /// At most two.
  @ViewBuilder private var actions: some View {
    let isSaved = title?.isSavedForLater == true
    if isSeen {
      Button("Not \(known.kind.seen.lowercased())") {
        Task { await model.mark(known, seen: false) }
      }
      .buttonStyle(.glass).controlSize(.large)
    } else {
      MainButton("Mark as \(known.kind.seen.lowercased())") {
        Task { await model.mark(known, seen: true) }
      }
    }
    if isSaved || !isSeen {
      SaveButton(work: known, isSaved: isSaved)
        .buttonStyle(.glass).controlSize(.large)
    }
  }
}
