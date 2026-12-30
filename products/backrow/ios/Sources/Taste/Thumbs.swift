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
    Thumbs(name: lead.shownName, thumb: model.following[lead]) { model.say($0, about: lead) }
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

/// A name with what it is, and its thumbs. They go under it at the largest text. On its own page it
/// is only the thumbs, since the rest is there.
struct LeadRow: View {
  @Environment(\.dynamicTypeSize) private var size
  enum Place {
    case list
    /// Under a heading that says what it is. Only a person and a genre have a picture there.
    case group(roles: String?)
    case ownPage
  }

  let lead: Lead
  var place = Place.list

  var body: some View {
    let layout =
      size.isAccessibilitySize
      ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
    layout {
      if hasPicture { LeadPicture(lead: lead) }
      VStack(alignment: .leading) {
        Text(isOnOwnPage ? "Opinion" : lead.shownName)
        switch place {
        case .list: RoleWords(lead: lead)
        case .group(let roles?): RoleWords(lead: lead, roles: roles)
        case .group, .ownPage: EmptyView()
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .accessibilityElement(children: .combine)
      LeadThumbs(lead: lead)
    }
    .contextMenu { LeadMenu(lead: lead) }
  }

  private var isOnOwnPage: Bool { if case .ownPage = place { true } else { false } }

  private var hasPicture: Bool {
    switch place {
    case .list: true
    case .group: lead.isPerson || lead.isGenre
    case .ownPage: false
    }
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
    ThumbItems(thumb: model.following[lead]) { model.say($0, about: lead) }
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
        ) { model.say(isLiked ? nil : .up, about: lead) }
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
