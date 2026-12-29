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
      Tab("Library", systemImage: "books.vertical", value: .library) { LibraryPage().inStack() }
      Tab(value: Model.Tab.search, role: .search) { SearchPage(text: text).inStack() }
    }
    .searchable(text: $text, prompt: "Film, series or game")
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
  case days(Work)
  case shelf(Shelf)
  case moreSeries(Day)
  case unread
  case settings
  case trakt
}

extension View {
  fileprivate func inStack() -> some View {
    NavigationStack { withPages() }
  }

  fileprivate func inStack(_ path: Binding<[Route]>) -> some View {
    NavigationStack(path: path) { withPages() }
  }

  private func withPages() -> some View {
    navigationDestination(for: Route.self) { route in
      switch route {
      case .title(let work): TitlePage(work: work)
      case .days(let work): DaysPage(work: work)
      case .shelf(let shelf): ShelfPage(shelf: shelf)
      case .moreSeries(let day): MoreSeriesPage(day: day)
      case .unread: UnreadPage()
      case .settings: SettingsPage()
      case .trakt: TraktPage()
      }
    }
  }
}
