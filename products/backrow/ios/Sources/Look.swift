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
  let detail: Text

  init(work: Work, detail: Text) {
    self.work = work
    self.detail = detail
  }

  init(work: Work, detail: String) { self.init(work: work, detail: Text(detail)) }

  var body: some View {
    HStack {
      if !size.isAccessibilitySize { Poster(work: work, width: 48) }
      VStack(alignment: .leading) {
        Text(work.name).font(.headline)
        detail.font(.subheadline).foregroundStyle(Color.grey)
      }
    }
    .accessibilityElement(children: .combine)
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

/// A name with what it is beside it. Apple's own is too pale.
struct ValueRow: View {
  let name: String, value: String

  init(_ name: String, _ value: String) {
    self.name = name
    self.value = value
  }

  var body: some View {
    LabeledContent(name) { Text(value).foregroundStyle(Color.grey) }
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
