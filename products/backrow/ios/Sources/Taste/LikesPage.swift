import Media
import SwiftUI

/// Every name with a thumb, and the titles that are not to be suggested.
struct LikesPage: View {
  @Environment(Model.self) private var model
  /// Those that were here when the page was opened, so that no row goes when it is changed.
  @State private var rows: [Following.Change]?

  var body: some View {
    let refused = Shelf.notInterested.works(in: model.library)
    List {
      names("Liked", .up)
      names("Disliked", .down)
      if !refused.isEmpty {
        Section(Shelf.notInterested.name) {
          ForEach(refused) { work in
            NavigationLink(value: Route.title(work)) { TitleRow(work: work, detail: work.detail) }
              .contextMenu { TitleMenu(work: work) }
          }
        }
      }
    }
    .overlay {
      if rows?.isEmpty == true, refused.isEmpty {
        ContentUnavailableView { Text("No likes or dislikes yet.").font(.body) }
      }
    }
    .navigationTitle("Likes and dislikes")
    .navigationBarTitleDisplayMode(.inline)
    .onAppear { rows = rows ?? model.library.counting(model.following).changes }
  }

  @ViewBuilder private func names(_ title: String, _ thumb: Thumb) -> some View {
    let rows = (rows ?? []).filter { $0.thumb == thumb }
    if !rows.isEmpty {
      Section(title) {
        ForEach(rows) { LeadRow(lead: $0.lead) }
      }
    }
  }
}

extension Text {
  /// The reason, with the name that it follows in bold.
  init(_ suggestion: Suggestion) {
    let reason = suggestion.reason
    let name = Text(reason.name).bold().foregroundStyle(Color.primary)
    self.init("\(reason.before)\(name)\(reason.after)")
  }
}
