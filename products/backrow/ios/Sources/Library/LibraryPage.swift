import Media
import SwiftUI

/// In the order they stand.
nonisolated enum Shelf: CaseIterable {
  /// Games are from the first builds, where one could be typed in.
  case savedForLater, films, series, games, notInterested

  var name: String {
    switch self {
    case .savedForLater: "Saved for later"
    case .films: "Films"
    case .series: "Series"
    case .games: "Games"
    case .notInterested: "Not interested"
    }
  }

  func works(in library: Library) -> [Work] {
    library.titles.filter { title in
      switch self {
      case .savedForLater: title.isSavedForLater
      case .films: title.isSeen && title.work.kind == .film
      case .series: title.isSeen && title.work.kind == .series
      case .games: title.isSeen && title.work.kind == .game
      case .notInterested: title.isNotInterested
      }
    }
    .map(\.work)
  }
}

struct LibraryPage: View {
  @Environment(Model.self) private var model

  var body: some View {
    let shelves = Shelf.allCases.map { (shelf: $0, works: $0.works(in: model.library)) }
      .filter { !$0.works.isEmpty }
    Group {
      if shelves.isEmpty {
        EmptyPage(
          sentence: "Films and series that are seen or saved for later are found here.")
      } else {
        ScrollView {
          LazyVStack(alignment: .leading, spacing: 32) {
            ForEach(shelves, id: \.shelf) { ShelfRow(shelf: $0.shelf, works: $0.works) }
          }
          .padding(.vertical)
        }
      }
    }
    .navigationTitle("Library")
  }
}

private struct ShelfRow: View {
  @Environment(\.dynamicTypeSize) private var size
  let shelf: Shelf
  let works: [Work]

  var body: some View {
    VStack(alignment: .leading) {
      NavigationLink(value: Route.shelf(shelf)) {
        HStack {
          Text(shelf.name).font(.title2.weight(.semibold)).accessibilityAddTraits(.isHeader)
          Spacer()
          Text(works.count.formatted()).foregroundStyle(Color.grey)
          Image(systemName: "chevron.forward").foregroundStyle(Color.grey)
            .accessibilityHidden(true)
        }
        .frame(minHeight: 44)
        .contentShape(.rect)
      }
      .buttonStyle(.plain)
      .padding(.horizontal)
      // Posters side by side have no room for the largest text.
      if !size.isAccessibilitySize {
        ScrollView(.horizontal, showsIndicators: false) {
          LazyHStack(spacing: 12) {
            ForEach(works.prefix(20)) { work in
              NavigationLink(value: Route.title(work)) {
                Poster(work: work, width: 92, isOnShelf: true)
              }
              .buttonStyle(.plain)
            }
          }
          .padding(.horizontal)
        }
      }
    }
  }
}

struct ShelfPage: View {
  @Environment(Model.self) private var model
  @Environment(\.dynamicTypeSize) private var size
  let shelf: Shelf
  /// What was here when "Mark" was chosen, so that nothing moves while it is corrected.
  @State private var marking: [Work]?

  var body: some View {
    let works = marking ?? shelf.works(in: model.library)
    Group {
      if let marking {
        ScrollView {
          LazyVGrid(columns: .posters(size), alignment: .leading, spacing: 8) {
            ForEach(marking) { ChoiceCell(work: $0) }
          }
          .padding(.horizontal)
        }
      } else {
        List(works) { work in
          NavigationLink(value: Route.title(work)) {
            TitleRow(work: work, detail: work.detail)
          }
        }
      }
    }
    .navigationTitle(shelf.name)
    .toolbar {
      ToolbarItem(placement: .topBarTrailing) {
        if marking != nil {
          Button("Done") { marking = nil }
        } else if !works.isEmpty {
          Button("Mark") { marking = works }
        }
      }
    }
    .overlay {
      // It does not close, since the page of the last title can be open on top of it.
      if works.isEmpty {
        ContentUnavailableView { Text("Nothing here any more.").font(.body) }
      }
    }
  }
}
