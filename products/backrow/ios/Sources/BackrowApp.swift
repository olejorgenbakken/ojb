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
  @State private var text = ""

  var body: some View {
    @Bindable var model = model
    TabView(selection: $model.tab) {
      Tab("Home", systemImage: "house", value: .home) { HomePage().inStack($model.homePath) }
      Tab("Library", systemImage: "books.vertical", value: .library) {
        LibraryPage().inStack($model.libraryPath)
      }
      Tab(value: Model.Tab.search, role: .search) {
        SearchPage(text: text).inStack($model.searchPath)
      }
    }
    .task { await model.watchNetwork() }
    .searchable(text: $text, prompt: "Film or series")
    .tabViewSearchActivation(.searchTabSelection)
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
  case following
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
      case .following: FollowingPage()
      case .settings: SettingsPage()
      }
    }
  }
}
