import Media
import SwiftUI

/// The same page for a film, a series and a game.
struct TitlePage: View {
  @Environment(Model.self) private var model
  @Environment(\.dynamicTypeSize) private var size
  @State private var isAdding = false
  @State private var isStillAtTrakt = false
  let work: Work

  private var known: Work { model.library.known(work) ?? work }

  var body: some View {
    let lines = model.library.lines(of: work)
    let undated = model.library.undated(work)
    let isInDiary = !lines.isEmpty || undated > 0
    List {
      Section {
        HStack(alignment: .top) {
          if !size.isAccessibilitySize { Poster(work: known, width: 84) }
          VStack(alignment: .leading) {
            Text(known.name).font(.title2.weight(.semibold))
            let detail = model.library.detail(of: known)
            Text(isInDiary ? detail : "\(detail). Not in the diary")
              .font(.subheadline).foregroundStyle(Color.grey)
          }
        }
        .accessibilityElement(children: .combine)
        if isStillAtTrakt { Text("Removed here. Still on the watchlist at Trakt.") }
        if size.isAccessibilitySize { actions(isInDiary: isInDiary) }
      }
      if isInDiary {
        Section {
          ForEach(lines.prefix(2), id: \.entry.id) { LineRow(line: $0, kind: known.kind) }
          if lines.count > 2 || undated > 0 {
            NavigationLink("Show all", value: Route.days(known))
          }
        } header: {
          Text("In the diary")
        } footer: {
          if lines.prefix(2).contains(where: { $0.entry.byHand.isEmpty }) {
            Text("What comes from Trakt is removed there.").foregroundStyle(Color.grey)
          }
        }
      }
      if let rating = model.library.rating(of: known) {
        ValueRow("Rating at Trakt", "\(rating.formatted()) of 10")
      }
      if let series = known.episode.flatMap({ model.library[$0.series] }) {
        NavigationLink(series.name, value: Route.title(series))
      }
      if let number = known.numbers[.imdb],
        let address = URL(string: "https://www.imdb.com/title/\(number)/")
      {
        // `Media` has a `Link` too.
        Section("Links") { SwiftUI.Link("IMDb", destination: address) }
      }
    }
    .navigationTitle(known.name)
    .navigationBarTitleDisplayMode(.inline)
    // It stands on the page, and is here for the way back.
    .toolbar(removing: .title)
    .safeAreaBar(edge: .bottom) {
      if !size.isAccessibilitySize {
        ViewThatFits {
          HStack { actions(isInDiary: isInDiary) }
          VStack { actions(isInDiary: isInDiary) }
        }
        .padding()
      }
    }
    .sheet(isPresented: $isAdding) { AddSheet(work: known) }
  }

  /// At most two.
  @ViewBuilder private func actions(isInDiary: Bool) -> some View {
    let isSaved = model.library.isSavedForLater(known)
    if isInDiary {
      Button(again) { isAdding = true }.buttonStyle(.glass).controlSize(.large)
    } else {
      MainButton("Add to the diary") { isAdding = true }
    }
    if isSaved || !isInDiary {
      Button(
        isSaved ? "Saved for later" : "Save for later",
        systemImage: isSaved ? "bookmark.fill" : "bookmark"
      ) {
        Task { await save(!isSaved) }
      }
      .buttonStyle(.glass).controlSize(.large)
      .accessibilityAddTraits(isSaved ? .isSelected : [])
    }
  }

  private var again: String {
    switch known.kind {
    case .series: "Add an episode"
    case .game: "Played again"
    default: "Watched again"
    }
  }

  private func save(_ isSaved: Bool) async {
    guard await model.add(isSaved ? .wanted : .unwanted, to: known) else { return }
    isStillAtTrakt = !isSaved && model.library.isWantedAtService(known)
  }
}

private struct LineRow: View {
  @Environment(Model.self) private var model
  @State private var isAsking = false
  let line: (day: Day, entry: Diary.Entry)
  let kind: Work.Kind

  var body: some View {
    ValueRow(
      line.day.title(today: .now),
      kind == .film || kind == .episode ? "Watched" : line.entry.detail
    )
    .swipeActions {
      // What Trakt tells of is taken away at Trakt.
      if !line.entry.byHand.isEmpty {
        Button("Remove", systemImage: "trash") { isAsking = true }.tint(.red)
      }
    }
    .confirmationDialog(
      "Remove from \(line.day.title(today: .now))", isPresented: $isAsking,
      titleVisibility: .visible
    ) {
      ForEach(line.entry.byHand) { fact in
        Button(name(of: fact), role: .destructive) { Task { await model.remove(fact) } }
      }
    } message: {
      if line.entry.isAtService { Text("Trakt has this day too, so the line stays.") }
    }
  }

  /// There can be more than one behind a line.
  private func name(of fact: Fact) -> String {
    if case .played(let minutes?) = fact.event { return "Remove \(duration(minutes))" }
    guard let episode = model.library[fact.work]?.episode else { return "Remove" }
    return "Remove season \(episode.season), episode \(episode.number)"
  }
}

/// Every day of one title.
struct DaysPage: View {
  @Environment(Model.self) private var model
  @Environment(\.dismiss) private var dismiss
  let work: Work

  var body: some View {
    let undated = model.library.undated(work)
    let lines = model.library.lines(of: work)
    List {
      Section {
        ForEach(lines, id: \.entry.id) { LineRow(line: $0, kind: work.kind) }
      } footer: {
        if lines.contains(where: { $0.entry.byHand.isEmpty }) {
          Text("What comes from Trakt is removed there.").foregroundStyle(Color.grey)
        }
      }
      if undated > 0 {
        Section {
          Text(
            work.kind == .series
              ? counted(undated, "episode", "episodes") : counted(undated, "time", "times"))
        } header: {
          Text("Without a date")
        } footer: {
          Text("Trakt has no date for it").foregroundStyle(Color.grey)
        }
      }
    }
    .navigationTitle(work.name)
    .onChange(of: lines.isEmpty && undated == 0) { _, isEmpty in if isEmpty { dismiss() } }
  }
}
