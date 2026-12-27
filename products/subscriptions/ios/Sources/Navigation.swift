import OJBTokens
import Supabase
import SwiftUI

/// A part of the app and the lists in it, as the database describes it.
nonisolated struct ListSection: Decodable, Hashable {
  let slug: String
  let title: String
  let lists: [String]
  /// What to watch to know that a list has changed.
  let tables: [String]
}

/// What the database has pages for, and what to watch for each.
nonisolated private struct PageType: Decodable, Hashable {
  let name: String
  let tables: [String]
}

nonisolated private struct Contents: Hashable {
  let sections: [ListSection]
  let types: [PageType]

  /// Every section that is not a place of its own is a kind of media.
  var media: [ListSection] { sections.filter { Place(rawValue: $0.slug) == nil } }

  func section(_ slug: String) -> ListSection? { sections.first { $0.slug == slug } }
}

/// The three places in the app. They are known without asking the database, so
/// there is always a way around.
enum Place: String, CaseIterable {
  case home, updates, profiles

  var title: String { self == .profiles ? "Profile" : rawValue.capitalized }
  var symbol: String { RecordIcon(section: rawValue).symbol }
  var destination: Destination { self == .home ? .home : .section(rawValue) }
}

/// The front page, a section, or a list in one, and what is under Profile.
/// Written as `games/Library` where it is remembered.
enum Destination: Hashable, RawRepresentable {
  case home
  case section(String)
  case list(section: String, title: String)
  case services
  /// The services of one kind of media.
  case medium(String)
  case service(String)
  case settings

  init?(rawValue: String) {
    let parts = rawValue.split(separator: "/", maxSplits: 1).map(String.init)
    switch parts.count {
    case 1:
      self =
        switch rawValue {
        case "home": .home
        case "services": .services
        case "settings": .settings
        default: .section(rawValue)
        }
    case 2:
      self =
        switch parts[0] {
        case "services": .service(parts[1])
        case "medium": .medium(parts[1])
        default: .list(section: parts[0], title: parts[1])
        }
    default: return nil
    }
  }

  var rawValue: String {
    switch self {
    case .home: "home"
    case .section(let slug): slug
    case .list(let section, let title): "\(section)/\(title)"
    case .services: "services"
    case .medium(let slug): "medium/\(slug)"
    case .service(let key): "services/\(key)"
    case .settings: "settings"
    }
  }

  var section: String? {
    switch self {
    case .home, .services, .medium, .service, .settings: nil
    case .section(let slug), .list(let slug, _): slug
    }
  }
}

/// What a link opens over the screen it is on.
enum Step: Hashable {
  case screen(Destination)
  case page(Visit)
}

/// Everything after sign-in. A Mac has a sidebar beside the page. An iPhone has
/// a tab bar with the three places. In a kind of media with several lists the bar
/// is split: the kind by itself, and its lists beside it. An iPad can open the
/// places to a sidebar.
struct Navigation: View {
  let authError: String?

  @State private var live = Live<Contents>()
  #if os(macOS)
    @SceneStorage("destination") private var destination: Destination?
    /// The section whose lists are shown.
    @State private var open: String?
  #else
    @Environment(\.horizontalSizeClass) private var widthClass
    @SceneStorage("place") private var place = Place.home
    /// The list that is shown in the kind of media that is open.
    @State private var chosen: String?
    /// What is open in each place.
    @State private var paths: [Place: [Step]] = [:]
  #endif

  var body: some View {
    content
      .task {
        await live.follow(
          // What he has hidden is not among the sections.
          ["section_lists", "settings"],
          [
            Query(view: "sections", columns: "slug, title, lists, tables", order: "position"),
            Query(view: "record_pages", columns: "name, tables", order: "name"),
          ]
        ) {
          let decoder = JSONDecoder()
          return try Contents(
            sections: decoder.decode([ListSection].self, from: $0[0]),
            types: decoder.decode([PageType].self, from: $0[1]))
        }
      }
  }

  #if os(macOS)
    private var content: some View {
      NavigationSplitView {
        List(selection: $destination) {
          if let authError {
            Text(authError)
          }
          ForEach(Place.allCases, id: \.self) { place in
            if place != .home, let section = live.value?.section(place.rawValue) {
              SidebarSection(section: section, open: $open)
            } else {
              NavigationLink(value: place.destination) {
                SidebarLabel(place.title, symbol: place.symbol)
              }
            }
          }
          Section("Media") {
            Fetched(live, "sections") { contents in
              ForEach(contents.media, id: \.slug) { SidebarSection(section: $0, open: $open) }
            } placeholder: {
              VStack(alignment: .leading) {
                ForEach(0..<8, id: \.self) { _ in Text("A section") }
              }
            }
          }
        }
        .listItemTint(.monochrome)
        // Room for the longest name.
        .navigationSplitViewColumnWidth(min: 180, ideal: 210)
        .navigationTitle("Media")
        .onChange(of: destination, initial: true) {
          if let section = destination?.section { open = section }
          if destination == .services { open = Place.profiles.rawValue }
        }
      } detail: {
        // A place in the sidebar starts a trail of its own.
        Trail(isLog: destination == Place.updates.destination) {
          screen(destination ?? .home)
        } screen: {
          screen($0)
        } page: {
          page($0)
        }
        .id(destination)
      }
      .focusedSceneValue(\.shortcuts, shortcuts)
      .focusedSceneValue(\.destination, $destination)
      .onChange(of: Notifier.shared.opened, initial: true) { showOpened() }
      .onChange(of: live.value, initial: true) {
        // A window is never empty, also when the list it remembers is gone.
        if destination == nil || !exists(destination) { destination = .home }
      }
    }

    /// A notification leads to the log, and from there to its page.
    private func showOpened() {
      guard let opened = Notifier.shared.opened else { return }
      destination = Place.updates.destination
      if opened == .log { Notifier.shared.opened = nil }
    }

    private func exists(_ destination: Destination?) -> Bool {
      guard let contents = live.value, let slug = destination?.section else { return true }
      if case .list(_, let title) = destination {
        // The only list in a section is the section.
        let lists = contents.section(slug)?.lists ?? []
        return lists.count > 1 && lists.contains(title)
      }
      return Place(rawValue: slug) != nil || contents.section(slug) != nil
    }

    private var shortcuts: [Shortcut] {
      (live.value?.media ?? []).map {
        Shortcut(
          title: $0.title, icon: RecordIcon(section: $0.slug), destination: .section($0.slug))
      }
    }

    private func go(to destination: Destination) { self.destination = destination }
    private func refresh() async {}

    /// The sidebar says what is wrong with the sections.
    private var top: some View { EmptyView() }
    private var notices: some View { EmptyView() }
  #else
    private var content: some View {
      TabView(selection: $place) {
        ForEach(Place.allCases, id: \.self) { place in
          Tab(place.title, systemImage: place.symbol, value: place) {
            Trail(path: path(in: place), room: hasBar ? PlaceBar.height : 0) {
              screen(place.destination)
            } screen: { destination in
              if let kind = kind(destination), let chosen {
                screen(.list(section: kind.slug, title: chosen))
              } else {
                screen(destination)
              }
            } page: {
              page($0)
            }
            .toolbarVisibility(isWide ? .automatic : .hidden, for: .tabBar)
          }
        }
      }
      .tabViewStyle(.sidebarAdaptable)
      .environment(\.listsInBar, listsInBar)
      // Around the pages and not in them, so it stands still while they slide.
      .safeAreaBar(edge: .bottom) {
        if hasBar {
          PlaceBar(
            kind: openKind, hasPlaces: !isWide, place: $place, chosen: choice,
            backToStart: { paths[place] = [] })
        }
      }
    }

    /// Where there is room, the system shows the places at the top.
    private var isWide: Bool { widthClass == .regular }

    private var hasBar: Bool { !isWide || openKind != nil }

    /// The kind of media that is open where the reader is.
    private var openKind: ListSection? {
      guard case .screen(let destination) = paths[place]?.first else { return nil }
      return kind(destination)
    }

    /// Only a kind of media with several lists has something to fill a bar with.
    private func kind(_ destination: Destination) -> ListSection? {
      guard case .section(let slug) = destination else { return nil }
      return live.value?.media.first { $0.slug == slug && $0.lists.count > 1 }
    }

    private var listsInBar: Set<Destination> {
      Set(
        (live.value?.media ?? []).filter { $0.lists.count > 1 }.flatMap { section in
          section.lists.map { .list(section: section.slug, title: $0) }
        })
    }

    private func path(in place: Place) -> Binding<[Step]> {
      Binding {
        paths[place] ?? []
      } set: {
        if $0.first != paths[place]?.first { chosen = nil }
        paths[place] = $0
      }
    }

    /// From a page, the bar leads back to the list.
    private var choice: Binding<String?> {
      Binding {
        chosen
      } set: {
        chosen = $0
        paths[place] = paths[place].map { Array($0.prefix(1)) }
      }
    }

    private func go(to destination: Destination) {
      guard case .list(let slug, let title) = destination, kind(.section(slug)) != nil else {
        path(in: place).wrappedValue.append(.screen(destination))
        return
      }
      // A list in the bar is a choice in its kind.
      let start = Step.screen(.section(slug))
      if paths[place]?.first != start { path(in: place).wrappedValue = [start] }
      chosen = title
    }
    private func refresh() async { await live.refresh() }

    /// What is wrong, for a page that has placeholders of its own.
    @ViewBuilder private var notices: some View {
      if let authError {
        Text(authError)
      }
      if live.value == nil || live.error != nil {
        Fetched(live, "sections") { _ in
        } placeholder: {
          EmptyView()
        }
      }
    }

    @ViewBuilder private var top: some View {
      if let authError {
        Text(authError)
      }
      if live.value == nil || live.error != nil {
        Fetched(live, "sections") { _ in
        } placeholder: {
          ShelfPlaceholders()
        }
      }
    }
  #endif

  @ViewBuilder private func screen(_ destination: Destination) -> some View {
    switch destination {
    case .services: ServicesPage()
    case .medium(let slug): MediumServicesPage(kind: slug).id(slug)
    case .service(let key): ServicePage(key: key).id(key)
    case .settings:
      #if !os(macOS)
        SettingsPage()
      #endif
    case Place.profiles.destination:
      ProfilePage(
        section: live.value?.section(Place.profiles.rawValue), media: live.value?.media ?? [],
        isWaiting: live.value == nil && live.error == nil, open: go, refresh: refresh
      ) {
        notices
      }
    default: listed(destination)
    }
  }

  @ViewBuilder private func listed(_ destination: Destination) -> some View {
    if let contents = live.value {
      switch destination {
      case .home:
        let sections =
          [contents.section(Place.home.rawValue)].compactMap(\.self) + contents.media
        overview(Place.home.title, .first, of: sections)
      case .section(let slug):
        if let section = contents.section(slug) {
          if section.lists.count == 1, let list = section.lists.first {
            RecordsPage(section: section, title: list, tables: tables)
          } else {
            overview(section.title, .all, of: [section])
          }
        } else {
          missing(slug)
        }
      case .list(let slug, let title):
        if let section = contents.section(slug), section.lists.contains(title) {
          RecordsPage(section: section, title: title, tables: tables)
        } else {
          missing(slug)
        }
      case .services, .medium, .service, .settings: EmptyView()
      }
    } else {
      waiting(destination)
    }
  }

  private func overview(
    _ title: String, _ extent: Extent, of sections: [ListSection]
  ) -> some View {
    Overview(title, extent, of: sections, open: go, refresh: refresh) {
      top
    }
    .id(sections)
  }

  /// A section without rows is not among the sections.
  private func missing(_ slug: String) -> some View {
    Page(Place(rawValue: slug)?.title ?? "") {
      top
      Text("No rows")
    }
  }

  private func waiting(_ destination: Destination) -> some View {
    Page(Place.allCases.first { $0.destination == destination }?.title ?? "") {
      top
    }
  }

  private func page(_ page: RecordPage) -> some View {
    DetailPage(page: page, tables: tables(page)).id(page)
  }

  private func tables(_ page: RecordPage) -> [String] {
    live.value?.types.first { $0.name == page.type }?.tables ?? []
  }
}

extension EnvironmentValues {
  /// The lists the bar switches between. The others open over the screen that is
  /// shown.
  @Entry var listsInBar: Set<Destination> = []

  /// Opens a page from where a link does not fit, such as a row in a table.
  @Entry var openPage: (RecordPage) -> Void = { _ in }
}

#if !os(macOS)
  /// The tab bar. In a kind of media it changes: the kind stands by itself where
  /// the places were, and its lists come out beside it. The system's own bar
  /// cannot change like that, so this is drawn here.
  private struct PlaceBar: View {
    static let height: CGFloat = 58

    let kind: ListSection?
    let hasPlaces: Bool
    @Binding var place: Place
    @Binding var chosen: String?
    let backToStart: () -> Void

    @State private var isTyping = false
    @Namespace private var mark
    @Namespace private var glass
    @Environment(\.accessibilityReduceMotion) private var isStill

    var body: some View {
      GlassEffectContainer(spacing: 4) {
        HStack(spacing: 8) {
          group {
            if let kind {
              tab(kind.title, RecordIcon(section: kind.slug), isOpen: chosen == nil, width: 50) {
                chosen = nil
              }
            } else if hasPlaces {
              ForEach(Place.allCases, id: \.self) { item in
                tab(item.title, RecordIcon(section: item.rawValue), isOpen: place == item) {
                  if place == item { backToStart() } else { place = item }
                }
              }
            }
          }
          .glassEffectID("first", in: glass)
          if let kind {
            ViewThatFits(in: .horizontal) {
              lists(kind, width: 72)
              lists(kind, width: 50)
              ScrollViewReader { reader in
                ScrollView(.horizontal) { lists(kind, width: 50) }
                  .scrollIndicators(.hidden)
                  .onChange(of: chosen, initial: true) { reader.scrollTo(chosen) }
              }
            }
            .clipShape(.capsule)
            .glassEffect(.regular.interactive())
            .glassEffectID("lists", in: glass)
          }
        }
      }
      .padding(.horizontal)
      // As in the system's bar: holding a name shows it large instead.
      .dynamicTypeSize(.large)
      .animation(isStill ? nil : .smooth, value: kind)
      .animation(isStill ? nil : .snappy, value: chosen)
      .animation(isStill ? nil : .snappy, value: place)
      // The keyboard covers the system's bar too.
      .frame(height: isTyping ? 0 : nil)
      .opacity(isTyping ? 0 : 1)
      .accessibilityHidden(isTyping)
      .task { await follow(UIResponder.keyboardWillShowNotification, isTyping: true) }
      .task { await follow(UIResponder.keyboardWillHideNotification, isTyping: false) }
      .accessibilityElement(children: .contain)
      .accessibilityAddTraits(.isTabBar)
    }

    private func follow(_ name: Notification.Name, isTyping: Bool) async {
      for await _ in NotificationCenter.default.notifications(named: name).map({ _ in () }) {
        self.isTyping = isTyping
      }
    }

    private func group(@ViewBuilder _ tabs: () -> some View) -> some View {
      HStack(spacing: 0) { tabs() }.padding(4).glassEffect(.regular.interactive())
    }

    private func lists(_ kind: ListSection, width: CGFloat) -> some View {
      HStack(spacing: 0) {
        ForEach(kind.lists, id: \.self) { list in
          tab(list, RecordIcon(list: list), isOpen: chosen == list, width: width) { chosen = list }
            .id(Optional(list))
        }
      }
      .padding(4)
    }

    private func tab(
      _ title: String, _ icon: RecordIcon, isOpen: Bool, width: CGFloat = 72,
      open: @escaping () -> Void
    ) -> some View {
      Button(action: open) {
        VStack(spacing: 2) {
          Image(systemName: icon.symbol)
            .symbolVariant(.fill)
            .font(.title3)
            .frame(height: 26)
          Text(title).font(.caption2.weight(.medium)).lineLimit(1).fixedSize()
        }
        .padding(.horizontal, 12)
        .frame(minWidth: width, minHeight: 50)
        .background {
          if isOpen {
            Capsule().fill(.fill.tertiary).matchedGeometryEffect(id: "mark", in: mark)
          }
        }
        .contentShape(.capsule)
      }
      .buttonStyle(.plain)
      .accessibilityAddTraits(isOpen ? .isSelected : [])
      .accessibilityShowsLargeContentViewer { Label(title, systemImage: icon.symbol) }
    }
  }

  /// A place and what is opened from it. Each tab remembers its own.
  private struct Trail<Root: View, Listed: View, Next: View>: View {
    @Binding var path: [Step]
    /// What the bar covers. The system's tabs and stacks do not pass it on.
    let room: CGFloat
    @ViewBuilder let root: Root
    @ViewBuilder let screen: (Destination) -> Listed
    @ViewBuilder let page: (RecordPage) -> Next
    @Namespace private var pictures
    @State private var next: Step?

    var body: some View {
      NavigationStack(path: $path) {
        root.safeAreaPadding(.bottom, room).navigationDestination(for: Step.self) { step in
          Group {
            switch step {
            case .screen(let destination):
              screen(destination)
            case .page(let visit):
              if let source = visit.source {
                page(visit.page).navigationTransition(.zoom(sourceID: source, in: pictures))
              } else {
                page(visit.page)
              }
            }
          }
          .safeAreaPadding(.bottom, room)
        }
      }
      .environment(\.pictures, pictures)
      .environment(\.next, $next)
      .onChange(of: next) { _, step in
        guard let step else { return }
        path.append(step)
        next = nil
      }
    }
  }
#endif

#if os(macOS)
  /// A screen and the pages opened from it, with a way back.
  private struct Trail<Root: View, Over: View, Next: View>: View {
    /// The log is where a notification opens its page from.
    let isLog: Bool
    @ViewBuilder let root: Root
    @ViewBuilder let screen: (Destination) -> Over
    @ViewBuilder let page: (RecordPage) -> Next
    @State private var path: [Step] = []
    @State private var next: Step?

    var body: some View {
      NavigationStack(path: $path) {
        root.navigationDestination(for: Step.self) { step in
          switch step {
          case .screen(let destination): screen(destination)
          case .page(let visit): page(visit.page)
          }
        }
      }
      .environment(\.openPage) { path.append(.page(Visit(page: $0))) }
      .environment(\.next, $next)
      .onChange(of: next) { _, step in
        guard let step else { return }
        path.append(step)
        next = nil
      }
      .onChange(of: Notifier.shared.opened, initial: true) { _, opened in
        guard isLog, case .page(let page) = opened else { return }
        path = [.page(Visit(page: page))]
        Notifier.shared.opened = nil
      }
    }
  }

  /// The sidebar would draw the icon a good deal larger than the text.
  private struct SidebarLabel: View {
    let title: String
    let symbol: String

    init(_ title: String, symbol: String) { (self.title, self.symbol) = (title, symbol) }

    var body: some View {
      Label {
        Text(title)
      } icon: {
        Image(systemName: symbol).font(.body).imageScale(.small)
      }
    }
  }

  private struct SidebarSection: View {
    let section: ListSection
    @Binding var open: String?

    var body: some View {
      let link = NavigationLink(value: Destination.section(section.slug)) {
        SidebarLabel(
          Place(rawValue: section.slug)?.title ?? section.title,
          symbol: RecordIcon(section: section.slug).symbol)
      }
      if section.lists.count == 1 {
        // A heading over one list would say the same thing twice.
        link
      } else {
        DisclosureGroup(isExpanded: isOpen) {
          if section.slug == Place.profiles.rawValue {
            NavigationLink(value: Destination.services) {
              SidebarLabel("Services", symbol: RecordIcon(section: "services").symbol)
            }
          }
          ForEach(section.lists, id: \.self) { list in
            NavigationLink(value: Destination.list(section: section.slug, title: list)) {
              SidebarLabel(list, symbol: RecordIcon(list: list).symbol)
            }
          }
        } label: {
          link
        }
      }
    }

    private var isOpen: Binding<Bool> {
      Binding {
        open == section.slug
      } set: {
        open = $0 ? section.slug : nil
      }
    }
  }
#endif

struct Shortcut: Hashable {
  let title: String
  let icon: RecordIcon
  let destination: Destination
}

extension FocusedValues {
  @Entry var shortcuts: [Shortcut]?
  @Entry var destination: Binding<Destination?>?
  @Entry var find: (() -> Void)?
  @Entry var refresh: (() async -> Void)?
  @Entry var signOut: (() -> Void)?
}

/// The menu bar, which acts on the window in front.
struct MenuBar: Commands {
  @FocusedValue(\.shortcuts) private var shortcuts
  @FocusedValue(\.destination) private var destination
  @FocusedValue(\.find) private var find
  @FocusedValue(\.refresh) private var refresh
  @FocusedValue(\.signOut) private var signOut

  var body: some Commands {
    SidebarCommands()
    InspectorCommands()
    CommandGroup(before: .toolbar) {
      Button("Refresh", systemImage: "arrow.clockwise") { Task { await refresh?() } }
        .keyboardShortcut("r").disabled(refresh == nil)
    }
    CommandGroup(after: .appSettings) {
      Button("Sign out", systemImage: "rectangle.portrait.and.arrow.right") { signOut?() }
        .disabled(signOut == nil)
    }
    CommandGroup(after: .textEditing) {
      Button("Find", systemImage: "magnifyingglass") { find?() }.keyboardShortcut("f").disabled(
        find == nil)
    }
    CommandMenu("Go") {
      ForEach(Array(Place.allCases.enumerated()), id: \.element) { index, place in
        Button(place.title, systemImage: place.symbol) {
          destination?.wrappedValue = place.destination
        }
        .keyboardShortcut(KeyEquivalent(Character("\(index + 1)")))
        .disabled(destination == nil)
      }
      Divider()
      ForEach(Array((shortcuts ?? []).enumerated()), id: \.element) { index, shortcut in
        let button = Button(shortcut.title, systemImage: shortcut.icon.symbol) {
          destination?.wrappedValue = shortcut.destination
        }
        let number = Place.allCases.count + index + 1
        if number < 10 {
          button.keyboardShortcut(KeyEquivalent(Character("\(number)")))
        } else {
          button
        }
      }
    }
  }
}
