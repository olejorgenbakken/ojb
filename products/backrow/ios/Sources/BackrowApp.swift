import Media
import SwiftUI

@main
struct BackrowApp: App {
  @State private var model = Model()
  @Environment(\.scenePhase) private var phase

  var body: some Scene {
    WindowGroup {
      Pages().environment(model).tint(.primary)
        // From the share sheet, when the app is in front already.
        .onOpenURL { _ in model.takeOver() }
    }
    .onChange(of: phase, initial: true) { _, phase in
      if phase == .active {
        Task {
          await model.open()
          model.takeOver()
        }
      }
    }
  }
}

/// The three tabs.
private struct Pages: View {
  @Environment(Model.self) private var model
  @Environment(\.accessibilityReduceMotion) private var isStill
  /// From the field in Search is closed until the tab has followed.
  @State private var isClosing = false

  private var mode: String { UserDefaults.standard.string(forKey: "mode") ?? "open" }

  private var isSearching: Binding<Bool> {
    Binding {
      model.isSearching
    } set: {
      isClosing = model.isSearching && !$0
      model.isSearching = $0
    }
  }

  var body: some View {
    @Bindable var model = model
    TabView(selection: Binding { self.model.tab } set: {
      if mode == "refuse", self.model.tab == .search, self.model.isSearching { return }
      self.model.tab = $0
    }) {
      Tab("Taste", systemImage: "hand.thumbsup", value: .taste) {
        TastePage().inStack($model.tastePath)
      }
      Tab("History", systemImage: "clock.arrow.circlepath", value: .history) {
        HistoryPage().inStack($model.historyPath)
      }
      Tab(value: Model.Tab.search, role: .search) {
        SearchPage().inStack($model.searchPath)
          // On this tab alone. On the tabs together the field comes along to the others.
          .searchable(
            text: $model.searched, isPresented: isSearching, prompt: "Titles, people, genres"
          )
          .onSubmit(of: .search) { model.isFromSharing = false }
      }
    }
    // The button by itself at the end grows into the field.
    .tabViewSearchActivation(mode == "automatic" ? .automatic : .searchTabSelection)
    // The system also goes back to the tab before when the field is closed. Search is a page to stay on.
    .onChange(of: model.tab) { old, _ in
      guard old == .search, model.isSearching else { return }
      if mode == "open" { model.tab = .search }
      if mode == "late" {
        Task {
          try? await Task.sleep(for: .milliseconds(50))
          model.tab = .search
        }
      }
    }
    .onChange(of: model.isSearching) { isClosing = false }
    .task { await model.watchNetwork() }
    .modifier(
      NetworkZooming(
        zoom: model.networkZoom.flatMap { $0.isInNetwork ? nil : $0 }, isStill: isStill)
    )
    .modifier(InFront(isInFront: !model.isAnswering && model.networkStart == nil))
    .fullScreenCover(isPresented: $model.isAnswering) {
      NavigationStack { OpinionsPage() }.modifier(InFront(isInFront: true))
    }
    .fullScreenCover(item: $model.networkStart) { start in
      NetworkStack(start: start).modifier(InFront(isInFront: true))
    }
  }
}

/// The network lies over the tabs, since a drag to the right goes back on a page in a stack.
private struct NetworkStack: View {
  @Environment(Model.self) private var model
  @Environment(\.accessibilityReduceMotion) private var isStill
  let start: NetworkStart
  @State private var path: [Route] = []

  var body: some View {
    NavigationStack(path: $path) {
      NetworkPage(start: start, path: $path).withPages()
    }
    // A new one for each start.
    .id(start.turn)
    .modifier(
      NetworkZooming(
        zoom: model.networkZoom.flatMap { $0.isInNetwork ? $0 : nil }, isStill: isStill)
    )
    // A page that was opened from here can show the network around itself.
    .onChange(of: start.turn) { path = [] }
  }
}

/// What the page in front does for the whole app: says what went wrong, and gives the haptics.
private struct InFront: ViewModifier {
  @Environment(Model.self) private var model
  let isInFront: Bool

  func body(content: Content) -> some View {
    content
      .alert(
        "Not done",
        isPresented: Binding {
          isInFront && model.problem != nil
        } set: {
          if !$0 { model.problem = nil }
        }
      ) {
      } message: {
        Text(model.problem ?? "")
      }
      .sensoryFeedback(trigger: model.felt) { _, felt in
        guard isInFront, let felt else { return nil }
        return switch felt.haptic {
        case .letsGo: .impact(weight: .light)
        case .like: .impact(flexibility: .rigid)
        case .dislike: .impact(flexibility: .soft)
        case .done: .success
        case .choose: .selection
        case .enter: .impact(weight: .medium)
        }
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
  case describe
  case likes
  case names(NameGroup)
  /// What a title is made of, each with a thumb.
  case stoodOut(Work, [Lead])
  /// The same parts, each with its titles.
  case alike(Work, [Lead])
  case settings
  /// The whole text, or a part of it.
  case privacy(PrivacyText)
}

extension View {
  fileprivate func inStack(_ path: Binding<[Route]>) -> some View {
    NavigationStack(path: path) { withPages() }
  }

  fileprivate func withPages() -> some View {
    navigationDestination(for: Route.self) { route in
      switch route {
      case .title(let work): TitlePage(work: work)
      case .titles(let listing): TitlesPage(listing: listing)
      case .people(let people): PeoplePage(people: people)
      case .shelf(let shelf): ShelfPage(shelf: shelf)
      case .choose: ChoosePage()
      case .describe: DescribePage()
      case .likes: LikesPage()
      case .names(let group): NamesPage(group: group)
      case .stoodOut(let work, let leads): PartsPage(work: work, leads: leads, isAnswering: true)
      case .alike(let work, let leads): PartsPage(work: work, leads: leads, isAnswering: false)
      case .settings: SettingsPage()
      case .privacy(let text): PrivacyPage(text: text)
      }
    }
  }
}
