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
  let action: () -> Void

  init(_ title: String, action: @escaping () -> Void) {
    self.title = title
    self.action = action
  }

  var body: some View {
    Button(action: action) {
      // The system would make it white, which cannot be read on the coral. It draws the one that is
      // off.
      if isEnabled {
        Text(title).foregroundStyle(Color("backrow/on-brand", bundle: .tokens))
      } else {
        Text(title)
      }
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
  let width: CGFloat
  var isOnShelf = false

  var body: some View {
    RoundedRectangle(cornerRadius: 8)
      .fill(Color(.secondarySystemFill))
      .overlay(alignment: isOnShelf ? .bottomLeading : .center) {
        if let image = image ?? model.posters.known(work) {
          Image(uiImage: image).resizable().scaledToFill()
            .frame(width: width, height: width * 1.5)
            .accessibilityIgnoresInvertColors()
        } else if isOnShelf {
          Text(work.name).font(.subheadline.weight(.semibold)).lineLimit(4)
            .multilineTextAlignment(.leading).padding(8)
        } else {
          Image(systemName: work.kind.symbol).foregroundStyle(Color.grey)
        }
      }
      .frame(width: width, height: width * 1.5)
      .clipShape(.rect(cornerRadius: 8))
      .accessibilityElement()
      .accessibilityLabel(work.name)
      // Everywhere else the title stands beside it.
      .accessibilityHidden(!isOnShelf)
      .task(id: work) { image = await model.posters.image(for: work) }
  }
}

/// A title with a line under it. At the largest text the empty picture is left out.
struct TitleRow: View {
  @Environment(\.dynamicTypeSize) private var size
  let work: Work
  let detail: String

  var body: some View {
    HStack {
      if !size.isAccessibilitySize { Poster(work: work, width: 48) }
      VStack(alignment: .leading) {
        Text(work.name).font(.headline)
        Text(detail).font(.subheadline).foregroundStyle(Color.grey)
      }
    }
    .accessibilityElement(children: .combine)
  }
}

extension Work {
  var name: String { title ?? episode.map { "Episode \($0.number)" } ?? "Without a name" }
  /// "Film, 2017".
  var detail: String {
    // A year has no space or comma in it.
    [kind.name, year.map { $0.formatted(.number.grouping(.never)) }].compactMap(\.self)
      .joined(separator: ", ")
  }
}

extension Library {
  /// An episode says where it belongs.
  func detail(of work: Work) -> String {
    guard let episode = work.episode, let series = self[episode.series] else { return work.detail }
    return "\(series.name), season \(episode.season), episode \(episode.number)"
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
    case .episode: "Episode"
    case .game: "Game"
    case .artist: "Artist"
    case .album: "Album"
    case .song: "Song"
    }
  }

  var symbol: String {
    switch self {
    case .film: "movieclapper"
    case .series, .episode: "tv"
    case .game: "gamecontroller"
    case .artist, .album, .song: "music.note"
    }
  }
}

extension Diary.Entry {
  var detail: String {
    switch event {
    case .film: "Film"
    case .episodes(let count): counted(count, "episode", "episodes")
    case .game(let minutes): minutes.map(duration) ?? "Played"
    }
  }
}

extension Day {
  func date(in calendar: Calendar = .current) -> Date {
    calendar.date(from: DateComponents(year: year, month: month, day: day)) ?? .distantPast
  }

  /// "Today", the weekday for the last week, and then the date, with another year when it is one.
  func title(today: Date) -> String {
    let calendar = Calendar.current
    let date = date()
    let days =
      calendar.dateComponents([.day], from: date, to: calendar.startOfDay(for: today)).day ?? 0
    switch days {
    case 0: return "Today"
    case 1: return "Yesterday"
    case 2..<7: return date.formatted(.dateTime.weekday(.wide))
    default:
      let format = Date.FormatStyle.dateTime.day().month(.wide)
      return date.formatted(
        year == calendar.component(.year, from: today) ? format : format.year())
    }
  }
}

func counted(_ count: Int, _ one: String, _ many: String) -> String {
  "\(count.formatted()) \(count == 1 ? one : many)"
}

/// "3 h 45 min".
func duration(_ minutes: Int) -> String {
  let (hours, left) = minutes.quotientAndRemainder(dividingBy: 60)
  if hours == 0 { return "\(left) min" }
  return left == 0 ? "\(hours.formatted()) h" : "\(hours.formatted()) h \(left) min"
}
