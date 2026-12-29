import Media
import SwiftUI

/// A round button that shows if it is on.
struct RoundButton: View {
  let name: String
  let symbol: String
  let isOn: Bool
  let action: () -> Void

  var body: some View {
    Button(name, systemImage: symbol, action: action)
      .labelStyle(.iconOnly)
      .buttonStyle(RoundStyle(isOn: isOn))
      .accessibilityAddTraits(isOn ? .isSelected : [])
  }
}

private struct RoundStyle: ButtonStyle {
  let isOn: Bool

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .symbolVariant(isOn ? .fill : .none)
      .font(.system(size: 18, weight: .semibold))
      .foregroundStyle(isOn ? Color(.systemBackground) : .primary)
      .frame(width: 44, height: 44)
      .background(isOn ? Color.primary : Color(.tertiarySystemFill), in: .circle)
      .contentShape(.circle)
      .opacity(configuration.isPressed ? 0.6 : 1)
  }
}

/// Up and down. A tap on the one that is on takes it back.
struct Thumbs: View {
  /// Read after the word, so that each button says what it is about.
  let name: String
  let thumb: Thumb?
  let say: (Thumb?) -> Void

  var body: some View {
    HStack(spacing: 8) {
      RoundButton(name: "Like \(name)", symbol: "hand.thumbsup", isOn: thumb == .up) {
        say(thumb == .up ? nil : .up)
      }
      RoundButton(name: "Dislike \(name)", symbol: "hand.thumbsdown", isOn: thumb == .down) {
        say(thumb == .down ? nil : .down)
      }
    }
  }
}

struct LeadThumbs: View {
  @Environment(Model.self) private var model
  let lead: Lead

  var body: some View {
    Thumbs(name: lead.shownName, thumb: model.following[lead]) { model.following[lead] = $0 }
  }
}

/// The opinion of a title that is seen.
struct TitleThumbs: View {
  @Environment(Model.self) private var model
  let work: Work

  var body: some View {
    Thumbs(name: work.name, thumb: model.library.known(work)?.opinion?.thumb) { thumb in
      Task { await model.answer(thumb.map(Fact.Opinion.init), about: work) }
    }
  }
}

/// A name with what it is, and its thumbs. They go under it at the largest text.
struct LeadRow: View {
  @Environment(\.dynamicTypeSize) private var size
  let lead: Lead
  var name: String?
  var detail: String?

  var body: some View {
    let layout =
      size.isAccessibilitySize
      ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
    layout {
      VStack(alignment: .leading) {
        Text(name ?? lead.shownName)
        if let detail { Text(detail).font(.subheadline).foregroundStyle(Color.grey) }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .accessibilityElement(children: .combine)
      LeadThumbs(lead: lead)
    }
    .contextMenu { LeadMenu(lead: lead) }
  }
}

// MARK: What holding gives

private struct ThumbItems: View {
  let thumb: Thumb?
  let say: (Thumb?) -> Void

  var body: some View {
    if thumb != .up { Button("Like", systemImage: "hand.thumbsup") { say(.up) } }
    if thumb != .down { Button("Dislike", systemImage: "hand.thumbsdown") { say(.down) } }
    if let thumb {
      Button(
        thumb == .up ? "Remove like" : "Remove dislike", systemImage: "arrow.uturn.backward"
      ) { say(nil) }
    }
  }
}

struct LeadMenu: View {
  @Environment(Model.self) private var model
  let lead: Lead

  var body: some View {
    ThumbItems(thumb: model.following[lead]) { model.following[lead] = $0 }
  }
}

/// One that is seen has its opinion here. For one that is not, up is more like it, and down is that
/// it is not suggested.
struct TitleMenu: View {
  @Environment(Model.self) private var model
  let work: Work

  var body: some View {
    let title = model.library.known(work)
    let work = title?.work ?? work
    let isSaved = title?.isSavedForLater == true
    if title?.isSeen == true {
      ThumbItems(thumb: title?.opinion?.thumb) { thumb in
        Task { await model.answer(thumb.map(Fact.Opinion.init), about: work) }
      }
    } else {
      if Trakt.details(of: work) != nil {
        let lead = Lead(.title, work.id, work.name)
        let isLiked = model.following[lead] == .up
        Button(
          isLiked ? "Remove more like this" : "More like this",
          systemImage: isLiked ? "arrow.uturn.backward" : "hand.thumbsup"
        ) { model.following[lead] = isLiked ? nil : .up }
      }
      let isRefused = title?.isNotInterested == true
      Button(
        isRefused ? "Remove not interested" : "Not interested",
        systemImage: isRefused ? "arrow.uturn.backward" : "hand.thumbsdown"
      ) { Task { await model.refuse(work, !isRefused) } }
    }
    Divider()
    SaveButton(work: work, isSaved: isSaved)
    let isSeen = title?.isSeen == true
    Button(
      isSeen
        ? "Mark as not \(work.kind.seen.lowercased())" : "Mark as \(work.kind.seen.lowercased())",
      systemImage: isSeen ? "xmark" : "checkmark"
    ) { Task { await model.mark(work, seen: !isSeen) } }
  }
}

extension Fact.Opinion {
  init(_ thumb: Thumb) { self = thumb == .up ? .like : .dislike }

  /// Nothing when there is no opinion.
  var thumb: Thumb? {
    switch self {
    case .like: .up
    case .dislike: .down
    case .pass: nil
    }
  }
}
