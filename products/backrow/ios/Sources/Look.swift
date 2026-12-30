import Media
import OJBTokens
import SwiftUI

extension Color {
  /// Second text. Apple's own is too pale to read in light mode.
  static let grey = Color.primary.opacity(0.7)
}

/// The one thing a page is for. There is at most one on a page.
struct MainButton: View {
  @Environment(\.isEnabled) private var isEnabled
  let title: String
  /// As wide as there is room for.
  let isWide: Bool
  let action: () -> Void

  init(_ title: String, isWide: Bool = false, action: @escaping () -> Void) {
    self.title = title
    self.isWide = isWide
    self.action = action
  }

  var body: some View {
    Button(action: action) {
      // The system would make it white, which cannot be read on the coral. It draws the one that is
      // off.
      Group {
        if isEnabled {
          Text(title).foregroundStyle(Color("backrow/on-brand", bundle: .tokens))
        } else {
          Text(title)
        }
      }
      .frame(maxWidth: isWide ? .infinity : nil)
    }
    .buttonStyle(.glassProminent)
    .tint(Color("backrow/brand", bundle: .tokens))
    .controlSize(.large)
  }
}

/// The picture of a title. Until it is there, or when there is none, it is the shape with its kind,
/// or with its title on a shelf.
struct Poster: View {
  @Environment(Model.self) private var model
  @State private var image: UIImage?
  let work: Work
  /// Nothing to fill the room there is.
  let width: CGFloat?
  var isOnShelf = false
  /// All of a picture with another shape, and not cut to fill.
  var isWhole = false

  private nonisolated struct Need: Equatable {
    let work: Work, isMet: Bool
  }

  var body: some View {
    RoundedRectangle(cornerRadius: 8)
      .fill(Color(.secondarySystemFill))
      .overlay(alignment: isOnShelf ? .bottomLeading : .center) {
        if let image = image ?? model.posters.known(work) {
          Image(uiImage: image).resizable()
            .aspectRatio(contentMode: isWhole ? .fit : .fill)
            // In the middle, also where the words stand in a corner.
            .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
            .accessibilityIgnoresInvertColors()
        } else if isOnShelf {
          Text(work.name).font(.subheadline.weight(.semibold)).lineLimit(4)
            .multilineTextAlignment(.leading).padding(8)
        } else {
          Image(systemName: work.kind.symbol).foregroundStyle(Color.grey)
        }
      }
      .aspectRatio(2 / 3, contentMode: .fit)
      .frame(width: width)
      .clipShape(.rect(cornerRadius: 8))
      .accessibilityElement()
      .accessibilityLabel(work.name)
      // Everywhere else the title stands beside it.
      .accessibilityHidden(!isOnShelf)
      // Again when the connection is back, and there is none yet.
      .task(id: Need(work: work, isMet: image != nil || model.isOnline)) {
        image = await model.posters.image(for: work)
      }
  }
}

/// The picture of a person. Until it is there, or when there is none, it is a shape. The name
/// always stands beside it.
struct Portrait: View {
  /// How much of what does not fit is left out above, and the rest below. It puts the face in the
  /// middle. Tried on pictures from Trakt on 2026-12-30.
  nonisolated static let above = 0.35

  @Environment(Model.self) private var model
  @State private var image: UIImage?
  /// The number at Trakt.
  let person: String
  let width: Double

  private nonisolated struct Need: Equatable {
    let person: String, isMet: Bool
  }

  var body: some View {
    Circle()
      .fill(Color(.secondarySystemFill))
      .overlay {
        if let image = image ?? model.posters.known(person: person) {
          Image(uiImage: image).resizable().scaledToFill()
            .alignmentGuide(.top) { ($0.height - width) * Self.above }
            .frame(width: width, height: width, alignment: .top)
            .accessibilityIgnoresInvertColors()
        } else {
          Image(systemName: "person").font(.system(size: width * 0.45))
            .foregroundStyle(Color.grey)
        }
      }
      .frame(width: width, height: width)
      .clipShape(.circle)
      .accessibilityHidden(true)
      // Again when the connection is back, and there is none yet.
      .task(id: Need(person: person, isMet: image != nil || model.isOnline)) {
        image = await model.posters.image(ofPerson: person)
      }
  }
}

/// What stands before a name: the face of a person, the poster of a title, and the symbol of the
/// rest. It is left out at the largest text.
struct LeadPicture: View {
  @Environment(Model.self) private var model
  @Environment(\.dynamicTypeSize) private var size
  let lead: Lead

  var body: some View {
    if !size.isAccessibilitySize {
      Group {
        if lead.isPerson {
          Portrait(person: lead.number, width: 44)
        } else if lead.kind == .title, let work = model.library.work(of: lead) {
          Poster(work: work, width: 32)
        } else {
          Circle().fill(Color(.secondarySystemFill))
            .overlay { Image(systemName: lead.kind.symbol).foregroundStyle(Color.grey) }
            .frame(width: 44, height: 44)
            .accessibilityHidden(true)
        }
      }
      // So that the names are in line.
      .frame(width: 44)
    }
  }
}

/// "Director", with its symbol when the picture before the name does not show it.
struct RoleWords: View {
  let lead: Lead
  /// All that a person did, when that is more than the lead says.
  var roles: String?
  var liked = 0

  var body: some View {
    HStack(spacing: 4) {
      if lead.isPerson || lead.kind == .title {
        Image(systemName: lead.kind.symbol).imageScale(.small).accessibilityHidden(true)
      }
      Text(liked > 0 ? "\(roles ?? lead.role), \(liked.formatted()) liked" : roles ?? lead.role)
    }
    .font(.subheadline)
    .foregroundStyle(Color.grey)
  }
}

/// Over a part of a page that is a list.
struct Heading: View {
  let name: String
  var symbol: String?

  var body: some View {
    HStack {
      if let symbol { Image(systemName: symbol).accessibilityHidden(true) }
      Text(name)
    }
    .font(.title3.weight(.semibold))
    .foregroundStyle(Color.primary)
    .textCase(nil)
  }
}

extension Lead.Kind {
  /// The same everywhere, so that it is known again.
  var symbol: String {
    switch self {
    case .series: "film.stack"
    case .title: "rectangle.on.rectangle"
    case .director: "megaphone"
    case .creator: "lightbulb"
    case .writer: "pencil.line"
    case .cinematographer: "camera.aperture"
    case .composer: "music.quarternote.3"
    case .actor: "theatermasks"
    case .person: "person"
    case .studio: "building.2"
    case .channel: "antenna.radiowaves.left.and.right"
    case .genre: "tag"
    case .subgenre: "swatchpalette"
    case .decade: "calendar"
    case .country: "globe"
    case .language: "character.bubble"
    case .place: "mappin.and.ellipse"
    case .subject: "text.book.closed"
    case .source: "books.vertical"
    case .award: "trophy"
    case .period: "hourglass"
    }
  }
}

/// A poster in a grid, with a check when it is seen. At the largest text it is a row.
struct SeenPoster: View {
  @Environment(Model.self) private var model
  @Environment(\.dynamicTypeSize) private var size
  let work: Work
  /// Nothing to fill the room there is.
  var width: CGFloat?

  var body: some View {
    let isSeen = model.library.known(work)?.isSeen == true
    Group {
      if size.isAccessibilitySize {
        HStack {
          TitleRow(work: work, detail: work.detail)
          Spacer()
          if isSeen { check }
        }
        .contentShape(.rect)
      } else {
        Poster(work: work, width: width, isOnShelf: true)
          .overlay {
            if isSeen {
              // Two lines, so that it is seen on a dark poster and on a pale one.
              RoundedRectangle(cornerRadius: 8).strokeBorder(Color(.systemBackground), lineWidth: 5)
              RoundedRectangle(cornerRadius: 8).strokeBorder(Color.primary, lineWidth: 3)
            }
          }
          .overlay(alignment: .topTrailing) { if isSeen { check.padding(8) } }
      }
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("\(work.name). \(work.detail)")
    .accessibilityValue(isSeen ? work.kind.seen : "")
  }

  private var check: some View {
    Image(systemName: "checkmark").font(.system(size: 13, weight: .bold))
      .foregroundStyle(Color(.systemBackground))
      .frame(width: 28, height: 28)
      .background(Color.primary, in: .circle)
      .overlay { Circle().stroke(Color(.systemBackground), lineWidth: 2) }
  }
}

struct SaveButton: View {
  @Environment(Model.self) private var model
  let work: Work
  let isSaved: Bool

  var body: some View {
    Button(
      isSaved ? "Saved for later" : "Save for later",
      systemImage: isSaved ? "bookmark.fill" : "bookmark"
    ) {
      Task { await model.save(work, forLater: !isSaved) }
    }
    .accessibilityAddTraits(isSaved ? .isSelected : [])
  }
}

/// A title with a line under it. At the largest text the empty picture is left out.
struct TitleRow: View {
  @Environment(\.dynamicTypeSize) private var size
  let work: Work
  let detail: String
  /// Its picture stands before the line.
  var lead: Lead?

  var body: some View {
    HStack {
      if !size.isAccessibilitySize { Poster(work: work, width: 48) }
      VStack(alignment: .leading) {
        Text(work.name).font(.headline)
        HStack(spacing: 6) {
          if let lead, !size.isAccessibilitySize { SmallPicture(lead: lead) }
          Text(detail)
        }
        .font(.subheadline).foregroundStyle(Color.grey)
      }
    }
    .accessibilityElement(children: .combine)
  }
}

/// What stands before a name in a line of text.
private struct SmallPicture: View {
  @Environment(Model.self) private var model
  let lead: Lead

  var body: some View {
    if lead.isPerson {
      Portrait(person: lead.number, width: 24)
    } else if lead.kind == .title, let work = model.library.work(of: lead) {
      Poster(work: work, width: 20)
    } else {
      Image(systemName: lead.kind.symbol).accessibilityHidden(true)
    }
  }
}

extension Work {
  var name: String { title ?? "Without a name" }
  /// "Film, 2017".
  var detail: String {
    // A year has no space or comma in it.
    [kind.name, year.map { $0.formatted(.number.grouping(.never)) }].compactMap(\.self)
      .joined(separator: ", ")
  }
}

/// Rows on a page that is not a list, with a line between them.
struct Card<Rows: View>: View {
  @ViewBuilder let rows: Rows

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      Group(subviews: rows) { rows in
        ForEach(rows) { row in
          if row.id != rows.first?.id { Divider() }
          row.frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).padding(.vertical, 4)
        }
      }
    }
    .padding(.horizontal)
    .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 26))
  }
}

/// What leads to another page, as in a list.
struct Onward<Words: View>: View {
  let route: Route
  @ViewBuilder let words: Words

  var body: some View {
    NavigationLink(value: route) {
      HStack {
        words
        Spacer()
        Image(systemName: "chevron.right").imageScale(.small).foregroundStyle(Color.grey)
          .accessibilityHidden(true)
      }
      .contentShape(.rect)
    }
    .buttonStyle(.plain)
  }
}

/// One line that opens a menu of pages outside the app.
struct LinksRow: View {
  @Environment(\.openURL) private var openURL
  /// Nothing until Trakt has said which there are.
  let links: [Trakt.Link]?

  var body: some View {
    let all = links ?? []
    Menu {
      ForEach(all) { link in
        Button {
          openURL(link.address)
        } label: {
          Text(link.name)
          // Named after its own address, and the services are not.
          if link.name.contains(".") { Text("Official page") }
        }
      }
    } label: {
      HStack {
        VStack(alignment: .leading) {
          Text("Links")
          Text(words).font(.subheadline).foregroundStyle(Color.grey)
        }
        Spacer()
        Image(systemName: "chevron.up.chevron.down").imageScale(.small)
          .foregroundStyle(Color.grey).accessibilityHidden(true)
      }
      .contentShape(.rect)
    }
    .menuOrder(.fixed)
    .buttonStyle(.plain)
    .disabled(all.isEmpty)
  }

  /// The line is as high before they are there, so that nothing moves.
  private var words: String {
    guard let links else { return " " }
    let first = links.prefix(2).map(\.name)
    return switch links.count {
    case 0: "None at Trakt"
    case 1: first[0]
    case 2: "\(first[0]) and \(first[1])"
    default: "\(first[0]), \(first[1]) and \(links.count - 2) more"
    }
  }
}

/// A name with what it is beside it. Apple's own is too pale.
struct ValueRow: View {
  let name: String, value: String
  let symbol: String?

  init(_ name: String, _ value: String, symbol: String? = nil) {
    self.name = name
    self.value = value
    self.symbol = symbol
  }

  var body: some View {
    LabeledContent {
      Text(value).foregroundStyle(Color.grey)
    } label: {
      if let symbol { Label(name, systemImage: symbol) } else { Text(name) }
    }
  }
}

extension Work.Kind {
  var name: String {
    switch self {
    case .film: "Film"
    case .series: "Series"
    case .game: "Game"
    case .artist: "Artist"
    case .album: "Album"
    case .song: "Song"
    }
  }

  var symbol: String {
    switch self {
    case .film: "movieclapper"
    case .series: "tv"
    case .game: "gamecontroller"
    case .artist, .album, .song: "music.note"
    }
  }
}

extension Work.Kind {
  /// Nobody sees a game.
  var seen: String { self == .game ? "Played" : "Seen" }
}

func counted(_ count: Int, _ one: String, _ many: String) -> String {
  "\(count.formatted()) \(count == 1 ? one : many)"
}
