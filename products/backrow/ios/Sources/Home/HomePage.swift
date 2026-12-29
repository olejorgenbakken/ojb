import Media
import SwiftUI

struct HomePage: View {
  @Environment(Model.self) private var model
  @State private var isConnecting = false

  var body: some View {
    let diary = model.library.diary
    Group {
      if diary.pages.isEmpty, model.unread.isEmpty, model.unreadLines == 0 {
        EmptyPage(sentence: "The diary starts with the first film, series or game.")
      } else {
        List {
          if hasNews {
            Section {
              if hasTraktNews { TraktRow(isConnecting: $isConnecting) }
              if model.unreadLines > 0 {
                VStack(alignment: .leading) {
                  Text(
                    "\(counted(model.unreadLines, "saved line", "saved lines")) could not be read")
                  Text("Nothing is deleted. The export is without this.")
                    .foregroundStyle(Color.grey)
                }
              }
              if !model.unread.isEmpty {
                NavigationLink(value: Route.unread) {
                  Text(
                    "\(counted(model.unread.count, "title", "titles")) from Trakt could not be read"
                  )
                }
              }
            }
          }
          if !diary.week.isEmpty { Section { WeekRow(week: diary.week) } }
          ForEach(diary.pages) { DaySection(page: $0) }
          if model.trakt == .off { connect }
        }
      }
    }
    .navigationTitle(diary.week.isEmpty ? "Home" : "Last 7 days")
    .toolbar {
      ToolbarItem(placement: .topBarTrailing) {
        NavigationLink(value: Route.settings) { Label("Settings", systemImage: "gearshape") }
      }
    }
    .sheet(isPresented: $isConnecting) { ConnectSheet() }
  }

  private var hasNews: Bool {
    hasTraktNews || !model.unread.isEmpty || model.unreadLines > 0
  }

  /// The daily fetch is not news, and neither is being offline.
  private var hasTraktNews: Bool {
    switch model.trakt {
    case .off, .connected: false
    case .fetching, .stopped(reason: _, isOffline: true, fetched: _): !model.hasFetchedTrakt
    case .stopped, .ended, .leaving: true
    }
  }

  private var connect: some View {
    Section {
      VStack(alignment: .leading) {
        Text("Trakt").font(.headline)
        Text("Fetch films and episodes already watched there").foregroundStyle(Color.grey)
        Button("Connect", systemImage: "link") { isConnecting = true }
      }
    }
  }
}

/// A column for each kind there is something of.
private struct WeekRow: View {
  @Environment(\.dynamicTypeSize) private var size
  let week: Diary.Week

  private var parts: [(symbol: String, number: String, word: String)] {
    var parts: [(String, String, String)] = []
    if week.films > 0 {
      parts.append(("movieclapper", week.films.formatted(), week.films == 1 ? "Film" : "Films"))
    }
    if week.episodes > 0 {
      parts.append(("tv", week.episodes.formatted(), week.episodes == 1 ? "Episode" : "Episodes"))
    }
    if let minutes = week.minutes {
      parts.append(("gamecontroller", duration(minutes), "Games"))
    } else if week.games > 0 {
      parts.append(
        ("gamecontroller", week.games.formatted(), week.games == 1 ? "Game" : "Games"))
    }
    return parts
  }

  var body: some View {
    if size.isAccessibilitySize {
      ForEach(parts, id: \.symbol) { part in
        Label("\(part.number) \(part.word)", systemImage: part.symbol)
      }
    } else {
      HStack(alignment: .top, spacing: 24) {
        ForEach(parts, id: \.symbol) { part in
          VStack(alignment: .leading) {
            Image(systemName: part.symbol).foregroundStyle(Color.grey).accessibilityHidden(true)
            Text(part.number).font(.title2.weight(.semibold))
            Text(part.word).font(.subheadline).foregroundStyle(Color.grey)
          }
          .accessibilityElement(children: .combine)
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
    }
  }
}

private struct DaySection: View {
  let page: Diary.Page

  var body: some View {
    Section(page.day.title(today: .now)) {
      ForEach(page.entries) { EntryRow(entry: $0) }
      if !page.moreSeries.isEmpty {
        let episodes = page.moreSeries.reduce(0) { sum, entry in
          if case .episodes(let count) = entry.event { sum + count } else { sum }
        }
        NavigationLink(value: Route.moreSeries(page.day)) {
          Text(
            "\(page.moreSeries.count.formatted()) more series, \(counted(episodes, "episode", "episodes"))"
          )
        }
      }
    }
  }
}

private struct EntryRow: View {
  @Environment(Model.self) private var model
  let entry: Diary.Entry

  var body: some View {
    if let work = model.library[entry.work] {
      NavigationLink(value: Route.title(work)) { TitleRow(work: work, detail: entry.detail) }
    }
  }
}

/// The series of a day that Home has no room for.
struct MoreSeriesPage: View {
  @Environment(Model.self) private var model
  let day: Day

  var body: some View {
    List(model.library.diary.pages.first { $0.day == day }?.moreSeries ?? []) {
      EntryRow(entry: $0)
    }
    .navigationTitle(day.title(today: .now))
  }
}
