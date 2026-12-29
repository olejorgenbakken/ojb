import Media
import SwiftUI

/// All that is seen, in one list.
struct HistoryPage: View {
  @Environment(Model.self) private var model
  @State private var text = ""
  @State private var order = Library.Order.lastChanged
  @State private var isFiltering = false

  private var isFiltered: Bool { model.chosen != Narrowing() }

  var body: some View {
    let all = model.library.history(model.allGroups, order)
    let titles = found(in: all)
    Group {
      if all.isEmpty {
        EmptyPage(sentence: "Films and series marked as seen are listed here.")
      } else {
        List {
          ForEach(titles, content: row)
          if titles.isEmpty {
            Text("No titles match.")
            if isFiltered { Button("Clear filters") { model.chosen = Narrowing() } }
          }
        }
        .searchable(
          text: $text, placement: .navigationBarDrawer(displayMode: .always),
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

  private func found(in all: [Trakt.Listed]) -> [Trakt.Listed] {
    let words = text.trimmingCharacters(in: .whitespacesAndNewlines)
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
          "Opinion", \.state,
          [.liked, .disliked, .unanswered].filter { options.states.contains($0) }
        ) { $0.name }
        choice("Kind", \.kind, options.kinds.sorted { $0.name < $1.name }) {
          $0 == .film ? "Films" : $0 == .game ? "Games" : $0.name
        }
        choice("Decade", \.decade, options.decades.sorted(by: >)) { "\($0)s" }
        group("Genre", \.genre, Trakt.Group.name(ofSlug:), \.genres)
        group("Country", \.country, Trakt.Group.name(ofCountry:), \.countries)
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
    _ name: String, _ part: WritableKeyPath<Narrowing, Value?>, _ values: [Value],
    _ word: @escaping (Value) -> String
  ) -> some View {
    @Bindable var model = model
    return Picker(name, selection: $model.chosen[dynamicMember: part]) {
      Text("Any").tag(Value?.none)
      // What is chosen is always there, so that it can be read.
      ForEach(values, id: \.self) { Text(word($0)).tag(Optional($0)) }
    }
  }

  private func group(
    _ name: String, _ part: WritableKeyPath<Narrowing, String?>,
    _ word: @escaping (String) -> String, _ values: KeyPath<Narrowing.Options, Set<String>>
  ) -> some View {
    NavigationLink {
      GroupChoice(name: name, part: part, word: word, values: values)
    } label: {
      ValueRow(name, model.chosen[keyPath: part].map(word) ?? "Any")
    }
  }
}

/// Genres or countries. They are not known for all titles, so the rest is asked for while this is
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
    List {
      if model.groupsLeft > 0 {
        Text("\(counted(model.groupsLeft, "title", "titles")) left to look up")
          .foregroundStyle(Color.grey)
      } else if let reason = model.groupsFailed {
        Text("Some titles are missing. \(reason)")
        if model.isOnline {
          Button("Retry", systemImage: "arrow.clockwise") { tries += 1 }
        }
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
      dismiss()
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
