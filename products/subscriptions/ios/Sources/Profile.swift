import OJBTokens
import Supabase
import SwiftUI

/// Who is signed in, what he has of each kind of media, and whether something
/// needs him.
struct ProfilePage<Notices: View>: View {
  /// Nothing until the sections have arrived.
  let section: ListSection?
  let media: [ListSection]
  let isWaiting: Bool
  let open: (Destination) -> Void
  let refresh: () async -> Void
  @ViewBuilder let notices: Notices

  @State private var live = Live<[RecordList]>()
  @State private var services = Live<[Service]>()
  @State private var strips: [String: Live<[RecordList]>] = [:]
  @Space(.lg) private var sectionGap
  @Space(.sm) private var gap

  #if os(macOS)
    /// What `scenePadding` is on a Mac.
    private let margin: CGFloat = 20
  #else
    private let margin: CGFloat = 16
  #endif

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: sectionGap) {
        person
        notices
        if section != nil || isWaiting { lists }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(margin)
    }
    .behind(nil)
    .navigationTitle(Place.profiles.title)
    // His name is the heading.
    .toolbar(removing: .title)
    #if !os(macOS)
      .toolbarTitleDisplayMode(.inline)
    #endif
    .toolbar {
      #if os(macOS)
        // Without a title there is nothing to push it to the far side.
        ToolbarSpacer(.flexible)
      #endif
      ToolbarItem(placement: .primaryAction) {
        #if os(macOS)
          SettingsLink { Label("Settings", systemImage: RecordIcon.settings.symbol) }
        #else
          Button("Settings", systemImage: RecordIcon.settings.symbol) { open(.settings) }
        #endif
      }
    }
    .onChange(of: media, initial: true) {
      for kind in media where strips[kind.slug] == nil { strips[kind.slug] = Live() }
    }
    // Outside the grid, which drops what is scrolled away.
    .background {
      ForEach(media, id: \.self) { kind in
        if let strip = strips[kind.slug] {
          Color.clear.task { await follow(kind, strip) }
        }
      }
    }
    .task { await services.follow() }
    .task(id: section) {
      guard let section else { return }
      await live.follow(
        section.tables,
        Query(section.title, function: "read_shelves", ShelvesRequest(section: section.slug)))
    }
    .refreshable { await refreshAll() }
    .focusedSceneValue(\.refresh, refreshAll)
  }

  private func refreshAll() async {
    await refresh()
    await live.refresh()
    await services.refresh()
    for kind in media { await strips[kind.slug]?.refresh() }
  }

  private func follow(_ kind: ListSection, _ strip: Live<[RecordList]>) async {
    guard let list = kind.lists.first else { return }
    let request = ListRequest(section: kind.slug, list: list, atMost: 12)
    await strip.follow(kind.tables, [Query(kind.title, function: "read_list", request)]) {
      try JSONDecoder().decode(RecordList?.self, from: $0[0]).map { [$0] } ?? []
    }
  }

  @ViewBuilder private var person: some View {
    #if os(macOS)
      HStack(spacing: sectionGap) {
        You()
        Spacer()
        needs.fixedSize()
      }
    #else
      VStack(spacing: gap) {
        You()
        needs
      }
      .frame(maxWidth: .infinity)
    #endif
  }

  private var needs: some View {
    Fetched(services, "services", saysConnection: false) { services in
      let count = services.count { $0.needsHim }
      if count > 0 {
        Button {
          open(.services)
        } label: {
          HStack {
            Image(systemName: RecordIcon(section: "services").symbol)
              .foregroundStyle(Color("fg-muted", bundle: .tokens))
              .accessibilityHidden(true)
            Text(count == 1 ? "1 service needs you" : "\(count) services need you")
            Spacer()
            Chevron()
          }
          .padding(.horizontal, 14)
          .padding(.vertical, 6)
          #if !os(macOS)
            .frame(minHeight: 44)
          #endif
          .background(Color("surface", bundle: .tokens), in: .rect(cornerRadius: 10))
          .contentShape(.rect)
        }
        .buttonStyle(.plain)
      }
    } placeholder: {
      EmptyView()
    }
  }

  private var lists: some View {
    Fetched(live, "lists") { lists in
      columns {
        ForEach(lists.flatMap(kinds), id: \.section.slug) { kind in
          VStack(alignment: .leading, spacing: gap) {
            KindHeading(kind: kind, open: open)
            if let strip = strips[kind.section.slug] {
              Strip(live: strip, kind: kind.section, margin: margin)
            }
          }
        }
      }
      if let section {
        ForEach(lists.filter { !$0.isCount }, id: \.title) {
          Profiles(list: $0, section: section, open: open)
        }
      }
    } placeholder: {
      columns {
        ForEach(0..<6, id: \.self) { _ in
          VStack(alignment: .leading, spacing: gap) {
            Text("A section").step(.lg, emphasis: true)
            StripPlaceholder()
          }
        }
      }
    }
  }

  private func columns(@ViewBuilder _ content: () -> some View) -> some View {
    LazyVGrid(
      columns: [GridItem(.adaptive(minimum: 320), spacing: sectionGap, alignment: .top)],
      alignment: .leading, spacing: sectionGap, content: content)
  }

  /// The kinds that are counted, in the order they are counted. One that is
  /// hidden is not among the sections.
  private func kinds(_ list: RecordList) -> [Kind] {
    var found: [Kind] = []
    for row in list.rows {
      guard let path = row.sectionPath?.split(separator: "/").map(String.init),
        let section = media.first(where: { $0.slug == path.first })
      else { continue }
      let text = [
        list.columns.dropFirst().first.flatMap(row.text),
        list.columns.first.flatMap(row.text)?.lowercased(),
      ]
      // The only list in a section is the section.
      let title = section.lists.count > 1 ? section.lists.first { slug($0) == path.last } : nil
      let count = Kind.Count(
        text: text.compactMap(\.self).joined(separator: " "),
        destination: title.map { .list(section: section.slug, title: $0) }
          ?? .section(section.slug))
      if let index = found.firstIndex(where: { $0.section == section }) {
        found[index].counts.append(count)
      } else {
        found.append(Kind(section: section, counts: [count]))
      }
    }
    return found
  }
}

/// The name of a part of the app as it is in an address.
nonisolated func slug(_ title: String) -> String {
  title.lowercased().replacing(" ", with: "-")
}

extension RecordList {
  /// Whether it says how much there is of something else.
  fileprivate var isCount: Bool { rows.contains { $0.sectionPath != nil } }
}

/// As the list draws it beside a link.
struct Chevron: View {
  var body: some View {
    Image(systemName: "chevron.forward")
      .font(.footnote.weight(.semibold))
      .foregroundStyle(Color("fg-muted", bundle: .tokens))
      .accessibilityHidden(true)
  }
}

/// A picture and a name, and nothing else.
private struct You: View {
  @ScaledMetric private var scale = 1

  var body: some View {
    let user = supabase.auth.currentSession?.user
    // Not the same from every provider.
    let known = { (names: [String]) in
      names.lazy.compactMap { user?.userMetadata[$0]?.stringValue }.first
    }
    if let address = known(["avatar_url", "picture"]).flatMap(URL.init(string:)) {
      AsyncImage(url: address) {
        $0.resizable().scaledToFill()
      } placeholder: {
        Color("surface", bundle: .tokens)
      }
      .frame(width: size, height: size)
      .clipShape(.circle)
      .accessibilityHidden(true)
    }
    Text(known(["full_name", "name", "user_name"]) ?? "You")
      .step(.xl, emphasis: true)
      .accessibilityAddTraits(.isHeader)
      #if !os(macOS)
        .multilineTextAlignment(.center)
      #endif
  }

  private var size: CGFloat {
    #if os(macOS)
      64 * scale
    #else
      96 * scale
    #endif
  }
}

/// A kind of media, and how much he has of it.
private struct Kind {
  struct Count: Hashable {
    let text: String
    let destination: Destination
  }

  let section: ListSection
  var counts: [Count]
}

private struct KindHeading: View {
  let kind: Kind
  let open: (Destination) -> Void

  @Space(.md) private var gap

  var body: some View {
    ViewThatFits(in: .horizontal) {
      HStack(alignment: .firstTextBaseline, spacing: gap) {
        name
        Spacer(minLength: 0)
        counts
      }
      VStack(alignment: .leading, spacing: 0) {
        name
        counts
      }
    }
  }

  private var name: some View {
    Button {
      open(.section(kind.section.slug))
    } label: {
      HStack(alignment: .firstTextBaseline) {
        Image(systemName: RecordIcon(section: kind.section.slug).symbol).imageScale(.small)
        Text(kind.section.title)
      }
      .step(.lg, emphasis: true)
      .pressable()
      .accessibilityElement()
      .accessibilityLabel(kind.section.title)
      .accessibilityAddTraits(.isHeader)
    }
    .buttonStyle(.plain)
  }

  private var counts: some View {
    HStack(alignment: .firstTextBaseline, spacing: 0) {
      ForEach(kind.counts, id: \.self) { count in
        Button {
          open(count.destination)
        } label: {
          Text(verbatim: count.text + (count == kind.counts.last ? "" : ", ")).pressable()
        }
        .buttonStyle(.plain)
        .accessibilityLabel(count.text)
      }
    }
    .step(.sm)
    .foregroundStyle(Color("fg-muted", bundle: .tokens))
    .lineLimit(1)
  }
}

extension View {
  /// Text with room for a finger around it.
  fileprivate func pressable() -> some View {
    #if os(macOS)
      contentShape(.rect)
    #else
      frame(minHeight: 44).contentShape(.rect)
    #endif
  }
}

/// One low row of pictures without names, cut at the edge.
private struct Strip: View {
  let live: Live<[RecordList]>
  let kind: ListSection
  let margin: CGFloat

  @ScaledMetric private var height = StripPlaceholder.height
  @Space(.xs) private var gap
  @Environment(\.pictures) private var pictures

  var body: some View {
    Fetched(live, kind.title.lowercased(), saysConnection: false) { lists in
      if let list = lists.first, let picture = list.picture {
        ScrollView(.horizontal) {
          LazyHStack(spacing: gap) {
            ForEach(list.rows) { card($0, in: list, picture) }
          }
        }
        .scrollIndicators(.hidden)
        .frame(height: height)
        #if !os(macOS)
          // One column, so the row goes from edge to edge.
          .contentMargins(.horizontal, margin, for: .scrollContent)
          .padding(.horizontal, -margin)
        #endif
      }
    } placeholder: {
      StripPlaceholder()
    }
  }

  private func card(_ record: Record, in list: RecordList, _ picture: RecordPicture) -> some View {
    let source = "strip/\(kind.slug)/\(record.id)"
    let name = list.columns.first.flatMap(record.text) ?? ""
    return Linked(link: list.columns.first.flatMap(record.link), source: source, isAlone: false) {
      Picture(record: record, picture: picture, isFilling: true)
        .frame(width: height * CGFloat(picture.width) / CGFloat(picture.height), height: height)
        .growsFrom(source, in: pictures)
        .contentShape(.rect)
        .accessibilityElement()
        .accessibilityLabel(name)
    }
    .buttonStyle(.plain)
    .help(name)
    .contextMenu { RecordActions(record: record, list: list) }
  }
}

private struct StripPlaceholder: View {
  static var height: CGFloat {
    #if os(macOS)
      104
    #else
      76
    #endif
  }

  @ScaledMetric private var height = Self.height
  @Space(.xs) private var gap

  var body: some View {
    HStack(spacing: gap) {
      ForEach(0..<8, id: \.self) { _ in
        Color("surface", bundle: .tokens)
          .frame(width: height, height: height)
          .clipShape(.rect(cornerRadius: 8))
      }
    }
    // More than there is room for, cut at the edge like the real one.
    .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
    .clipped()
  }
}

/// Rows without pictures, each with how much of the whole there is.
private struct Profiles: View {
  let list: RecordList
  let section: ListSection
  let open: (Destination) -> Void

  @Space(.sm) private var gap

  var body: some View {
    VStack(alignment: .leading, spacing: gap) {
      heading
      #if os(macOS)
        LazyVGrid(
          columns: [GridItem(.adaptive(minimum: 180), spacing: gap)], alignment: .leading,
          spacing: gap
        ) {
          ForEach(list.rows) { record in link(record) { card(record) } }
        }
      #else
        VStack(spacing: 0) {
          ForEach(list.rows) { record in
            link(record) {
              Row(
                title: placed(record).name, details: caption(record), amount: share(record),
                share: record.share(in: list.columns)
              )
              .padding(.vertical, gap)
              .contentShape(.rect)
            }
            if record.id != list.rows.last?.id { Divider() }
          }
        }
      #endif
    }
  }

  private var heading: some View {
    Button {
      open(.list(section: section.slug, title: list.title))
    } label: {
      HStack(alignment: .firstTextBaseline) {
        Image(systemName: RecordIcon(list: list.title).symbol).imageScale(.small)
        Text(list.title)
        Chevron()
      }
      .step(.lg, emphasis: true)
      .pressable()
      .accessibilityElement()
      .accessibilityLabel(list.title)
      .accessibilityAddTraits(.isHeader)
    }
    .buttonStyle(.plain)
  }

  private func link(_ record: Record, @ViewBuilder _ label: () -> some View) -> some View {
    Linked(link: list.columns.first.flatMap(record.link), isAlone: false, label: label)
      .buttonStyle(.plain)
      .contextMenu { RecordActions(record: record, list: list) }
  }

  private func placed(_ record: Record) -> PlacedRecord {
    PlacedRecord(record, in: list.columns, shape: list.shape)
  }

  private func caption(_ record: Record) -> [PlacedDetail] {
    placed(record).caption.map { [$0] } ?? []
  }

  private func share(_ record: Record) -> String? {
    list.columns.first { $0.kind == .percent }.flatMap(record.text)
  }

  #if os(macOS)
    private func card(_ record: Record) -> some View {
      HStack(spacing: gap) {
        if let part = record.share(in: list.columns) {
          Ring(share: part, isLarge: true)
            .overlay { Text(share(record) ?? "").step(.xs).monospacedDigit().fixedSize() }
        }
        VStack(alignment: .leading) {
          Text(placed(record).name).step(.base, emphasis: true)
          Details(of: caption(record)).step(.sm)
            .foregroundStyle(Color("fg-muted", bundle: .tokens))
        }
        .lineLimit(1)
      }
      .padding(12)
      // As high as those with a ring.
      .frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
      .background(Color("surface", bundle: .tokens), in: .rect(cornerRadius: 8))
      .contentShape(.rect)
      .accessibilityElement(children: .combine)
    }
  #endif
}
