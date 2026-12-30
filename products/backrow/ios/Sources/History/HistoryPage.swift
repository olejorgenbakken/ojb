import Media
import SwiftUI

/// All that is seen, in one list.
struct HistoryPage: View {
  @Environment(Model.self) private var model
  @State private var order = Library.Order.lastChanged
  @State private var isFiltering = false

  private var isFiltered: Bool { model.chosen != Narrowing() }

  var body: some View {
    @Bindable var model = model
    let all = model.library.history(model.allGroups, order)
    let titles = found(in: all)
    Group {
      if all.isEmpty {
        EmptyPage(sentence: "Films and series marked as seen are listed here.")
      } else {
        List {
          if left > 0 {
            // Without it the list looks whole.
            Text("\(counted(left, "title", "titles")) not looked up yet")
              .foregroundStyle(Color.grey)
            Button("Open filter") { isFiltering = true }
          }
          ForEach(titles, content: row)
          if titles.isEmpty {
            Text("No titles match.")
            if isFiltered { Button("Clear filters") { model.chosen = Narrowing() } }
          }
        }
        .searchable(
          text: $model.historyText, placement: .navigationBarDrawer(displayMode: .always),
          prompt: "Search history")
      }
    }
    .navigationTitle("History")
    .navigationSubtitle(
      all.isEmpty
        ? ""
        : titles.count == all.count
          ? all.count.formatted()
          : "\(titles.count.formatted()) of \(all.count.formatted())"
    )
    .toolbar {
      if !all.isEmpty {
        ToolbarItem(placement: .topBarTrailing) { sorting }
        // The system draws a round behind one that is on, as in Mail.
        ToolbarItem(placement: .topBarTrailing) { filter }
        ToolbarItem(placement: .topBarTrailing) {
          Button("Add titles", systemImage: "plus") { model.showChoices() }
        }
      }
    }
    .sheet(isPresented: $isFiltering) { HistoryFilter() }
  }

  /// Titles that can be missing, since their genres, countries and the like are not known.
  private var left: Int {
    model.chosen.genre == nil && model.chosen.subgenre == nil && model.chosen.country == nil
      && model.chosen.channel == nil && model.chosen.language == nil
      ? 0 : model.library.groupsToAsk(model.allGroups).count
  }

  private func found(in all: [Trakt.Listed]) -> [Trakt.Listed] {
    let words = model.historyText.trimmingCharacters(in: .whitespacesAndNewlines)
    return model.chosen.titles(in: all, model.library).filter {
      words.isEmpty || $0.work.name.localizedStandardContains(words)
    }
  }

  private func row(_ title: Trakt.Listed) -> some View {
    let thumb = model.library[title.id]?.opinion?.thumb
    return NavigationLink(value: Route.title(title.work)) {
      HStack {
        TitleRow(work: title.work, detail: title.work.detail)
        Spacer(minLength: 0)
        if let thumb {
          Image(systemName: thumb == .up ? "hand.thumbsup.fill" : "hand.thumbsdown.fill")
            .accessibilityHidden(true)
        }
      }
    }
    .accessibilityValue(thumb.map { $0 == .up ? "Liked" : "Disliked" } ?? "")
    .contextMenu { TitleMenu(work: title.work) }
    // To the same sides as when they are gone through one at a time.
    .swipeActions(edge: .leading) {
      Button("Liked", systemImage: "hand.thumbsup") { say(.like, title.work) }
        .tint(Color(.darkGray))
    }
    .swipeActions(edge: .trailing) {
      Button("Disliked", systemImage: "hand.thumbsdown") { say(.dislike, title.work) }
        .tint(Color(.darkGray))
    }
  }

  private func say(_ opinion: Fact.Opinion, _ work: Work) {
    Task { await model.answer(opinion, about: work) }
  }

  private var sorting: some View {
    Menu("Sort", systemImage: "arrow.up.arrow.down") {
      Picker("Sort", selection: $order) {
        Text("Last changed").tag(Library.Order.lastChanged)
        Text("Title").tag(Library.Order.name)
        Text("Newest").tag(Library.Order.newest)
        Text("Oldest").tag(Library.Order.oldest)
      }
    }
  }

  @ViewBuilder private var filter: some View {
    if isFiltered {
      Button {
        isFiltering = true
      } label: {
        // White on the white of dark mode otherwise.
        Label("Filter", systemImage: "line.3.horizontal.decrease")
          .foregroundStyle(Color(.systemBackground))
      }
      .buttonStyle(.glassProminent)
      .accessibilityValue("On")
    } else {
      Button("Filter", systemImage: "line.3.horizontal.decrease") { isFiltering = true }
        .accessibilityValue("Off")
    }
  }
}

private struct HistoryFilter: View {
  @Environment(Model.self) private var model
  @Environment(\.dismiss) private var dismiss

  var body: some View {
    let options = options
    NavigationStack {
      Form {
        choice(
          "Opinion", "hand.thumbsup", \.state,
          [.liked, .disliked, .unanswered].filter { options.states.contains($0) }
        ) { $0.name }
        choice("Kind", "movieclapper", \.kind, options.kinds.sorted { $0.name < $1.name }) {
          $0 == .film ? "Films" : $0 == .game ? "Games" : $0.name
        }
        choice("Decade", Lead.Kind.decade.symbol, \.decade, options.decades.sorted(by: >)) {
          "\($0)s"
        }
        group("Genre", Lead.Kind.genre.symbol, \.genre, Trakt.Group.name(ofSlug:), \.genres)
        group(
          "Subgenre", Lead.Kind.subgenre.symbol, \.subgenre, Trakt.Group.name(ofSlug:),
          \.subgenres)
        group(
          "Country", Lead.Kind.country.symbol, \.country, Trakt.Group.name(ofCountry:), \.countries)
        group(
          "Language", Lead.Kind.language.symbol, \.language, Trakt.Group.name(ofLanguage:),
          \.languages)
        group("Channel", Lead.Kind.channel.symbol, \.channel, { $0 }, \.channels)
        if model.chosen != Narrowing() {
          Button("Clear filters") { model.chosen = Narrowing() }
        }
      }
      .navigationTitle("Filter")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .confirmationAction) {
          Button("Done", systemImage: "checkmark") { dismiss() }
        }
      }
    }
    .presentationDetents([.medium, .large])
  }

  private var options: Narrowing.Options {
    model.chosen.options(in: model.library.history(model.allGroups), model.library)
  }

  private func choice<Value: Hashable>(
    _ name: String, _ symbol: String, _ part: WritableKeyPath<Narrowing, Value?>, _ values: [Value],
    _ word: @escaping (Value) -> String
  ) -> some View {
    @Bindable var model = model
    return Picker(name, systemImage: symbol, selection: $model.chosen[dynamicMember: part]) {
      Text("Any").tag(Value?.none)
      // What is chosen is always there, so that it can be read.
      ForEach(values, id: \.self) { Text(word($0)).tag(Optional($0)) }
    }
  }

  private func group(
    _ name: String, _ symbol: String, _ part: WritableKeyPath<Narrowing, String?>,
    _ word: @escaping (String) -> String, _ values: KeyPath<Narrowing.Options, Set<String>>
  ) -> some View {
    NavigationLink {
      GroupChoice(name: name, part: part, word: word, values: values)
    } label: {
      ValueRow(name, model.chosen[keyPath: part].map(word) ?? "Any", symbol: symbol)
    }
  }
}

/// Genres, countries and the like. They are not known for all titles, so the rest is asked for while this is
/// open, and only then.
private struct GroupChoice: View {
  @Environment(Model.self) private var model
  @Environment(\.dismiss) private var dismiss
  @State private var tries = 0
  let name: String
  let part: WritableKeyPath<Narrowing, String?>
  let word: (String) -> String
  let values: KeyPath<Narrowing.Options, Set<String>>

  var body: some View {
    let options = model.chosen.options(
      in: model.library.history(model.allGroups), model.library)
    let left = model.library.groupsToAsk(model.allGroups).count
    List {
      if model.groupsLeft > 0 {
        Text("\(counted(model.groupsLeft, "title", "titles")) left to look up")
          .foregroundStyle(Color.grey)
      } else if let reason = model.groupsFailed {
        Text("Some titles are missing. \(reason)")
        if model.isOnline {
          Button("Retry", systemImage: "arrow.clockwise") { tries += 1 }
        }
      } else if left > 0 {
        Text("\(counted(left, "title", "titles")) not looked up yet")
          .foregroundStyle(Color.grey)
        Button("Look up \(min(left, 300).formatted()) more") { tries += 1 }
      }
      line("Any", nil)
      ForEach(options[keyPath: values].sorted { word($0) < word($1) }, id: \.self) {
        line(word($0), $0)
      }
    }
    .navigationTitle(name)
    .navigationBarTitleDisplayMode(.inline)
    .task(id: tries) { await model.fetchGroups() }
  }

  private func line(_ name: String, _ value: String?) -> some View {
    let isChosen = model.chosen[keyPath: part] == value
    return Button {
      model.chosen[keyPath: part] = value
      // Leaving ends the look-up, and then titles would be missing.
      if model.groupsLeft == 0 { dismiss() }
    } label: {
      HStack {
        Text(name)
        Spacer()
        if isChosen { Image(systemName: "checkmark").accessibilityHidden(true) }
      }
      .contentShape(.rect)
    }
    .buttonStyle(.plain)
    .accessibilityAddTraits(isChosen ? .isSelected : [])
  }
}
