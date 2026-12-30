import Media
import OJBTokens
import SwiftUI

// Also in the share sheet, which has none of the rest.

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

extension Work {
  var name: String { title ?? "Without a name" }
  /// "Film, 2017".
  var detail: String {
    // A year has no space or comma in it.
    [kind.name, year.map { $0.formatted(.number.grouping(.never)) }].compactMap(\.self)
      .joined(separator: ", ")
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

  /// Nobody sees a game.
  var seen: String { self == .game ? "Played" : "Seen" }
}
