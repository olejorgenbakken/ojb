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
        if ["plain", "drawer", "bottom"].contains(UserDefaults.standard.string(forKey: "mode") ?? "") {
          PlainSearch()
        } else {
          SearchPage().inStack($model.searchPath)
        }
      }
    }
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

/// As in Stabel, with nothing else, or with the field in another place.
private struct PlainSearch: View {
  @State private var text = ""
  private let mode = UserDefaults.standard.string(forKey: "mode") ?? ""
  var body: some View {
    NavigationStack {
      let list = List { ForEach(0..<30, id: \.self) { Text("Plain \($0) \(text)") } }.navigationTitle("Search")
      switch mode {
      case "drawer":
        list.searchable(
          text: $text, placement: .navigationBarDrawer(displayMode: .always), prompt: "Exercise or food")
      case "bottom":
        list.searchable(text: $text, prompt: "Exercise or food")
          .toolbar { DefaultToolbarItem(kind: .search, placement: .bottomBar) }
      default: list.searchable(text: $text, prompt: "Exercise or food")
      }
    }
  }
}
