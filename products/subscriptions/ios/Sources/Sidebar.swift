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
}

/// The overview, or a list in a section. Written as `games/Library` where it is
/// remembered.
enum Destination: Hashable, RawRepresentable {
  case overview
  case list(section: String, title: String)

  init?(rawValue: String) {
    let parts = rawValue.split(separator: "/", maxSplits: 1).map(String.init)
    switch parts.count {
    case 1 where rawValue == "overview": self = .overview
    case 2: self = .list(section: parts[0], title: parts[1])
    default: return nil
    }
  }

  var rawValue: String {
    switch self {
    case .overview: "overview"
    case .list(let section, let title): "\(section)/\(title)"
    }
  }
}

/// Everything after sign-in. A Mac has a sidebar beside the page. An iPhone opens
/// on the overview, and taps in and goes back.
struct Sidebar: View {
  let authError: String?
  let signOut: () -> Void

  @State private var live = Live<Contents>()
  @SceneStorage("destination") private var destination: Destination?
  #if os(macOS)
    /// The section whose lists are shown.
    @State private var open: String?
  #else
    @Namespace private var pictures
  #endif

  var body: some View {
    content
      .task {
        await live.follow(
          ["section_lists"],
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
          NavigationLink(value: Destination.overview) { SidebarLabel("Overview", symbol: "house") }
          Fetched(live, "sections") { contents in
            ForEach(contents.sections, id: \.slug) {
              SidebarSection(section: $0, open: $open, destination: $destination)
            }
          } placeholder: {
            VStack(alignment: .leading) {
              ForEach(0..<8, id: \.self) { _ in Text("A section") }
            }
          }
        }
        .listItemTint(.monochrome)
        // Room for the longest name.
        .navigationSplitViewColumnWidth(min: 180, ideal: 210)
        .navigationTitle("Personal")
        .onChange(of: destination, initial: true) {
          if case .list(let section, _) = destination { open = section }
        }
      } detail: {
        // A place in the sidebar starts a trail of its own.
        Trail(isLog: log != nil && destination == log) {
          screen(destination ?? .overview)
        } page: {
          page($0)
        }
        .id(destination)
      }
      .focusedSceneValue(\.shortcuts, shortcuts)
      .focusedSceneValue(\.destination, $destination)
      .focusedSceneValue(\.signOut, signOut)
      .onChange(of: Notifier.shared.opened) { showOpened() }
      .onChange(of: live.value, initial: true) {
        showOpened()
        // A window is never empty, also when the list it remembers is gone.
        if destination == nil || (live.value != nil && !exists(destination)) {
          destination = .overview
        }
      }
    }

    private var log: Destination? {
      live.value?.sections.first { $0.slug == "updates" }.flatMap { section in
        section.lists.first.map { .list(section: section.slug, title: $0) }
      }
    }

    /// A notification leads to the log, and from there to its page.
    private func showOpened() {
      guard let opened = Notifier.shared.opened, let log else { return }
      destination = log
      if opened == .log { Notifier.shared.opened = nil }
    }

    private func exists(_ destination: Destination?) -> Bool {
      guard case .list(let slug, let title) = destination else { return true }
      return section(slug, with: title) != nil
    }

    /// One per section, which opens on its first list.
    private var shortcuts: [Shortcut] {
      (live.value?.sections ?? []).compactMap { section in
        section.lists.first.map {
          Shortcut(
            title: section.title, icon: RecordIcon(section: section.slug),
            destination: .list(section: section.slug, title: $0))
        }
      }
    }
  #else
    private var content: some View {
      NavigationStack {
        Overview(sections: live.value?.sections, refresh: live.refresh) {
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
        .id(live.value?.sections)
        .toolbar {
          ToolbarItem(placement: .topBarTrailing) {
            Menu("Account", systemImage: "person.crop.circle") {
              Button(
                "Sign out", systemImage: "rectangle.portrait.and.arrow.right", action: signOut)
            }
          }
        }
        .navigationDestination(for: Destination.self) { screen($0) }
        .navigationDestination(for: Visit.self) { visit in
          if let source = visit.source {
            page(visit.page).navigationTransition(.zoom(sourceID: source, in: pictures))
          } else {
            page(visit.page)
          }
        }
      }
      .environment(\.pictures, pictures)
    }
  #endif

  private func section(_ slug: String, with title: String) -> ListSection? {
    live.value?.sections.first { $0.slug == slug && $0.lists.contains(title) }
  }

  @ViewBuilder private func screen(_ destination: Destination) -> some View {
    switch destination {
    case .list(let slug, let title):
      if let section = section(slug, with: title) {
        RecordsPage(section: section, title: title, tables: tables)
      } else {
        Color("bg", bundle: .tokens).ignoresSafeArea()
      }
    case .overview:
      if let sections = live.value?.sections {
        Overview(sections: sections, open: { self.destination = $0 }).id(sections)
      } else {
        Color("bg", bundle: .tokens).ignoresSafeArea()
      }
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
  /// Opens a page from where a link does not fit, such as a row in a table.
  @Entry var openPage: (RecordPage) -> Void = { _ in }
}

#if os(macOS)
  /// A screen and the pages opened from it, with a way back.
  private struct Trail<Root: View, Next: View>: View {
    /// The log is where a notification opens its page from.
    let isLog: Bool
    @ViewBuilder let root: Root
    @ViewBuilder let page: (RecordPage) -> Next
    @State private var path: [Visit] = []

    var body: some View {
      NavigationStack(path: $path) {
        root.navigationDestination(for: Visit.self) { page($0.page) }
      }
      .environment(\.openPage) { path.append(Visit(page: $0)) }
      .onChange(of: Notifier.shared.opened, initial: true) { _, opened in
        guard isLog, case .page(let page) = opened else { return }
        path = [Visit(page: page)]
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
    @Binding var destination: Destination?

    var body: some View {
      let icon = RecordIcon(section: section.slug).symbol
      if section.lists.count == 1, let list = section.lists.first {
        // A heading over one list would say the same thing twice.
        NavigationLink(value: Destination.list(section: section.slug, title: list)) {
          SidebarLabel(section.title, symbol: icon)
        }
      } else {
        DisclosureGroup(isExpanded: isOpen) {
          ForEach(section.lists, id: \.self) {
            NavigationLink($0, value: Destination.list(section: section.slug, title: $0))
          }
        } label: {
          Button {
            destination = section.lists.first.map { .list(section: section.slug, title: $0) }
          } label: {
            SidebarLabel(section.title, symbol: icon)
              .frame(maxWidth: .infinity, alignment: .leading)
              .contentShape(.rect)
          }
          .buttonStyle(.plain)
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
      Button("Overview", systemImage: "house") { destination?.wrappedValue = .overview }
        .keyboardShortcut("0").disabled(destination == nil)
      ForEach(Array((shortcuts ?? []).enumerated()), id: \.element) { index, shortcut in
        let button = Button(shortcut.title, systemImage: shortcut.icon.symbol) {
          destination?.wrappedValue = shortcut.destination
        }
        if index < 9 {
          button.keyboardShortcut(KeyEquivalent(Character("\(index + 1)")))
        } else {
          button
        }
      }
    }
  }
}
