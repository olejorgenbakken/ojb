import Media
import SwiftUI

@main
struct BackrowApp: App {
  @State private var model = Model()
  @Environment(\.scenePhase) private var phase

  var body: some Scene {
    WindowGroup {
      Pages().environment(model).tint(.primary)
    }
    .onChange(of: phase, initial: true) { _, phase in
      if phase == .active { Task { await model.open() } }
    }
  }
}

/// The three tabs.
private struct Pages: View {
  @Environment(Model.self) private var model

  var body: some View {
    @Bindable var model = model
    TabView(selection: $model.tab) {
      Tab("Taste", systemImage: "hand.thumbsup", value: .taste) {
        TastePage().inStack($model.tastePath)
      }
      Tab("History", systemImage: "clock.arrow.circlepath", value: .history) {
        HistoryPage().inStack($model.historyPath)
      }
      Tab(value: Model.Tab.search, role: .search) {
        SearchPage().inStack($model.searchPath)
      }
    }
    .task { await model.watchNetwork() }
    .alert("Not done", isPresented: $model.hasProblem) {
    } message: {
      Text(model.problem ?? "")
    }
  }
}

/// A page that is opened from another one.
nonisolated enum Route: Hashable {
  case title(Work)
  case titles(Listing)
  case people([Trakt.Credit])
  case shelf(Shelf)
  case choose
  case opinions
  case likes
  /// What a title is made of, each with a thumb.
  case stoodOut(Work, [Lead])
  case settings
}

extension View {
  fileprivate func inStack(_ path: Binding<[Route]>) -> some View {
    NavigationStack(path: path) { withPages() }
  }

  private func withPages() -> some View {
    navigationDestination(for: Route.self) { route in
      switch route {
      case .title(let work): TitlePage(work: work)
      case .titles(let listing): TitlesPage(listing: listing)
      case .people(let people): PeoplePage(people: people)
      case .shelf(let shelf): ShelfPage(shelf: shelf)
      case .choose: ChoosePage()
      case .opinions: OpinionsPage()
      case .likes: LikesPage()
      case .stoodOut(let work, let leads): StoodOutPage(work: work, leads: leads)
      case .settings: SettingsPage()
      }
    }
  }
}
