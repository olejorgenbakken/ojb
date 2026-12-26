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

/// A list in a section. Written as `games/Library` where it is remembered.
struct Destination: Hashable, RawRepresentable {
  let section: String
  let list: String

  init(section: String, list: String) {
    (self.section, self.list) = (section, list)
  }

  init?(rawValue: String) {
    let parts = rawValue.split(separator: "/", maxSplits: 1).map(String.init)
    guard parts.count == 2 else { return nil }
    self.init(section: parts[0], list: parts[1])
  }

  var rawValue: String { "\(section)/\(list)" }
}

/// Every section and its lists. The system shows it as a sidebar where there is
/// room, and as the first screen to tap in from on an iPhone.
struct Sidebar: View {
  let authError: String?
  let signOut: () -> Void

  @State private var live = Live<[ListSection]>()
  #if os(macOS)
    @SceneStorage("destination") private var destination: Destination?
  #else
    // An iPhone opens on the overview, so it does not remember.
    @State private var destination: Destination?
  #endif

  var body: some View {
    NavigationSplitView {
      List(selection: $destination) {
        if let authError {
          Text(authError)
        }
        Fetched(live, "sections") { sections in
          ForEach(sections, id: \.slug) { SidebarSection(section: $0) }
        }
        #if !os(macOS)
          Button("Sign out", action: signOut)
        #endif
      }
      .navigationTitle("Personal")
    } detail: {
      detail
    }
    .focusedSceneValue(\.shortcuts, shortcuts)
    .focusedSceneValue(\.destination, $destination)
    .focusedSceneValue(\.signOut, signOut)
    .task {
      await live.follow(["section_lists"]) {
        try await read("sections") {
          try await supabase.from("sections").select("slug, title, lists, tables")
            .order("position")
            .execute().value
        }
      }
    }
    #if os(macOS)
      .onChange(of: live.value) {
        // A window is never empty, also when the list it remembers is gone.
        if found == nil { destination = shortcuts.first?.destination }
      }
    #endif
  }

  private var found: ListSection? {
    live.value?.first {
      $0.slug == destination?.section && $0.lists.contains(destination?.list ?? "")
    }
  }

  @ViewBuilder private var detail: some View {
    if let found, let destination {
      RecordsPage(section: found, title: destination.list).id(destination)
    } else {
      Color("bg", bundle: .tokens).ignoresSafeArea()
    }
  }

  /// One per section, which opens on its first list.
  private var shortcuts: [Shortcut] {
    (live.value ?? []).compactMap { section in
      section.lists.first.map {
        Shortcut(title: section.title, destination: Destination(section: section.slug, list: $0))
      }
    }
  }
}

private struct SidebarSection: View {
  let section: ListSection
  @AppStorage private var isExpanded: Bool

  init(section: ListSection) {
    self.section = section
    _isExpanded = AppStorage(wrappedValue: true, "expanded.\(section.slug)")
  }

  var body: some View {
    if section.lists.count == 1, let list = section.lists.first {
      // A heading over one list would say the same thing twice.
      NavigationLink(section.title, value: Destination(section: section.slug, list: list))
    } else {
      Section(section.title, isExpanded: $isExpanded) {
        ForEach(section.lists, id: \.self) {
          NavigationLink($0, value: Destination(section: section.slug, list: $0))
        }
      }
    }
  }
}

struct Shortcut: Hashable {
  let title: String
  let destination: Destination
}

extension FocusedValues {
  @Entry var shortcuts: [Shortcut]?
  @Entry var destination: Binding<Destination?>?
  @Entry var find: (() -> Void)?
  @Entry var signOut: (() -> Void)?
}

/// The menu bar, which acts on the window in front.
struct MenuBar: Commands {
  @FocusedValue(\.shortcuts) private var shortcuts
  @FocusedValue(\.destination) private var destination
  @FocusedValue(\.find) private var find
  @FocusedValue(\.signOut) private var signOut

  var body: some Commands {
    SidebarCommands()
    CommandGroup(after: .appSettings) {
      Button("Sign out") { signOut?() }.disabled(signOut == nil)
    }
    CommandGroup(after: .textEditing) {
      Button("Find") { find?() }.keyboardShortcut("f").disabled(find == nil)
    }
    CommandMenu("Go") {
      ForEach(Array((shortcuts ?? []).enumerated()), id: \.element) { index, shortcut in
        let button = Button(shortcut.title) { destination?.wrappedValue = shortcut.destination }
        if index < 9 {
          button.keyboardShortcut(KeyEquivalent(Character("\(index + 1)")))
        } else {
          button
        }
      }
    }
  }
}
