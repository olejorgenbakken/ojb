import Media
import SwiftUI

/// What is kept beside the history.
nonisolated enum Shelf {
  case savedForLater, notInterested

  var name: String {
    switch self {
    case .savedForLater: "Saved for later"
    case .notInterested: "Not interested"
    }
  }

  func works(in library: Library) -> [Work] {
    library.titles.filter { title in
      switch self {
      case .savedForLater: title.isSavedForLater
      case .notInterested: title.isNotInterested
      }
    }
    .map(\.work)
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
          .contextMenu { TitleMenu(work: work) }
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
