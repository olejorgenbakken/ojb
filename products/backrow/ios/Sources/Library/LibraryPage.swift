import Media
import SwiftUI

/// In the order they stand.
nonisolated enum Shelf: CaseIterable {
  case savedForLater, films, series, games

  var name: String {
    switch self {
    case .savedForLater: "Saved for later"
    case .films: "Films"
    case .series: "Series"
    case .games: "Games"
    }
  }

  func works(in library: Library) -> [Work] {
    let shelves = library.shelves
    let ids =
      switch self {
      case .savedForLater: shelves.savedForLater
      case .films: shelves.films
      case .series: shelves.series
      case .games: shelves.games
      }
    return ids.compactMap { library[$0] }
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
          sentence: "Films, series and games in the diary or saved for later are found here.")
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
  let shelf: Shelf

  var body: some View {
    let works = shelf.works(in: model.library)
    List(works) { work in
      NavigationLink(value: Route.title(work)) {
        TitleRow(work: work, detail: model.library.detail(of: work))
      }
    }
    .navigationTitle(shelf.name)
    .overlay {
      // It does not close, since the page of the last title can be open on top of it.
      if works.isEmpty {
        ContentUnavailableView { Text("Nothing here any more.").font(.body) }
      }
    }
  }
}
