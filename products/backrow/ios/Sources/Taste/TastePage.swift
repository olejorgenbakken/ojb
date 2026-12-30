import Media
import SwiftUI

/// What to see next, and everything that decides it.
struct TastePage: View {
  @Environment(Model.self) private var model
  @Environment(\.dynamicTypeSize) private var size

  var body: some View {
    Group {
      if model.library.isEmpty, model.unreadLines == 0 {
        EmptyPage(sentence: "Suggestions start with films and series already seen.")
      } else {
        List {
          if model.unreadLines > 0 { unread }
          next
          let saved = Shelf.savedForLater.works(in: model.library).count
          if saved > 0 {
            NavigationLink(value: Route.shelf(.savedForLater)) {
              ValueRow(Shelf.savedForLater.name, saved.formatted(), symbol: "bookmark")
            }
          }
          names
          // Two are the fewest that a name can tie together. An empty row would take room.
          if model.isSuggesting,
            model.library.titles.count(where: { $0.isSeen && $0.opinion == .like }) > 1
          {
            NetworkCard().listRowInsets(EdgeInsets())
          }
          answering
        }
      }
    }
    .navigationTitle("Taste")
    .toolbar {
      if model.isSuggesting, !model.library.isEmpty {
        ToolbarItem(placement: .topBarTrailing) { adjusting }
      }
      ToolbarItem(placement: .topBarTrailing) {
        NavigationLink(value: Route.settings) { Label("Settings", systemImage: "gearshape") }
      }
    }
    // Taste lies under the grid and the opinions, where each tap can change what to ask about.
    .task(id: moment) {
      guard moment.isShown else { return }
      await model.fetchSuggestions()
      await model.preparePages()
    }
  }

  /// When it is time to look for suggestions again.
  private nonisolated struct Moment: Equatable {
    let isOpen: Bool, isShown: Bool, isOnline: Bool, isSuggesting: Bool
  }

  private var moment: Moment {
    Moment(
      isOpen: model.isOpen, isShown: model.tastePath.isEmpty, isOnline: model.isOnline,
      isSuggesting: model.isSuggesting)
  }

  private var unread: some View {
    Section {
      VStack(alignment: .leading) {
        Text("\(counted(model.unreadLines, "saved line", "saved lines")) could not be read")
        Text("Nothing is deleted. The export is without this.").foregroundStyle(Color.grey)
      }
    }
  }

  // MARK: What to see next

  @ViewBuilder private var next: some View {
    let suggestions = model.taste.next
    Section {
      ForEach(suggestions) { suggestion in
        NavigationLink(value: Route.title(suggestion.work)) {
          TitleRow(work: suggestion.work, detail: Text(suggestion))
        }
        .contextMenu { TitleMenu(work: suggestion.work) }
        // To the same sides as an opinion. The next one takes its place.
        .swipeActions(edge: .leading) {
          Button("Seen", systemImage: "checkmark") {
            Task { await model.mark(suggestion.work, seen: true) }
          }
          .tint(Color(.darkGray))
        }
        .swipeActions(edge: .trailing) {
          Button("Not interested", systemImage: "hand.thumbsdown") {
            Task { await model.refuse(suggestion.work, true) }
          }
          .tint(Color(.darkGray))
        }
      }
      if suggestions.isEmpty { nothing }
    } header: {
      Heading(name: "What to see next")
    }
  }

  @ViewBuilder private var nothing: some View {
    if !model.isSuggesting {
      Text("Suggestions are off.")
      NavigationLink("Settings", value: Route.settings)
    } else if model.isLooking {
      ForEach(0..<5, id: \.self) { _ in
        RoundedRectangle(cornerRadius: 8).fill(Color(.secondarySystemFill)).frame(height: 84)
      }
      .accessibilityHidden(true)
    } else if let reason = model.suggestionsFailed {
      Text("The suggestions come from Trakt. \(reason)")
      // Without a connection they come by themselves when it is back.
      if model.isOnline {
        Button("Retry", systemImage: "arrow.clockwise") { Task { await model.fetchSuggestions() } }
      }
    } else {
      Text("Nothing yet. Suggestions follow what is liked.")
    }
  }

  /// Which of the titles count, and how known the suggestions are.
  @ViewBuilder private var adjusting: some View {
    if model.following.reach != .mixed || model.following.fame != .mixed {
      Menu {
        leanings
      } label: {
        // White on the white of dark mode otherwise.
        Label("Adjust suggestions", systemImage: "slider.horizontal.3")
          .foregroundStyle(Color(.systemBackground))
      }
      .buttonStyle(.glassProminent)
      .accessibilityValue("Changed")
    } else {
      Menu("Adjust suggestions", systemImage: "slider.horizontal.3") { leanings }
    }
  }

  @ViewBuilder private var leanings: some View {
    @Bindable var model = model
    Picker("From", selection: $model.following.reach) {
      ForEach(Following.Reach.allCases, id: \.self) { Text($0.name) }
    }
    .pickerStyle(.inline)
    Picker("How known", selection: $model.following.fame) {
      ForEach(Following.Fame.allCases, id: \.self) { Text($0.name) }
    }
    .pickerStyle(.inline)
  }

  // MARK: More to see

  @ViewBuilder private var names: some View {
    let groups = NameGroup.allCases.filter { !model.taste.rows(in: $0).isEmpty }
    if !groups.isEmpty {
      Section {
        ForEach(groups, id: \.self) { group in
          NavigationLink(value: Route.names(group)) {
            NameGroupLine(group: group, rows: model.taste.rows(in: group))
          }
        }
      } header: {
        Heading(name: "More to see")
      }
    }
  }

  // MARK: Like or dislike

  /// The way to answer many, one title at a time, and what is answered.
  @ViewBuilder private var answering: some View {
    let titles = model.library.unanswered
    // All that is on the page it opens.
    let answers =
      model.library.counting(model.following).changes.count
      + Shelf.notInterested.works(in: model.library).count
    if !titles.isEmpty || answers > 0 {
      Section {
        if !titles.isEmpty {
          Button {
            model.isAnswering = true
          } label: {
            HStack(spacing: 16) {
              if !size.isAccessibilitySize { pile(titles.prefix(3).map(\.work)) }
              VStack(alignment: .leading) {
                Text("Like or dislike titles")
                Text("\(titles.count.formatted()) seen without an opinion")
                  .font(.subheadline).foregroundStyle(Color.grey)
              }
              Spacer(minLength: 0)
              Image(systemName: "chevron.right").imageScale(.small).foregroundStyle(Color.grey)
                .accessibilityHidden(true)
            }
            .contentShape(.rect)
          }
          .buttonStyle(.plain)
        }
        if answers > 0 {
          NavigationLink(value: Route.likes) {
            ValueRow("Likes and dislikes", answers.formatted(), symbol: "hand.thumbsup")
          }
        }
      }
    }
  }

  /// The first one lies on top, since it is the first to be answered.
  private func pile(_ works: [Work]) -> some View {
    HStack(spacing: -22) {
      ForEach(Array(works.enumerated().reversed()), id: \.element.id) { place, work in
        Poster(work: work, width: 44)
          // So that one is told from the next.
          .background {
            RoundedRectangle(cornerRadius: 10).fill(Color(.secondarySystemGroupedBackground))
              .padding(-2)
          }
          .rotationEffect(.degrees(works.count == 1 ? 0 : place == 0 ? 7 : place == 2 ? -7 : 0))
      }
    }
    .padding(.vertical, 8)
  }
}

extension Following.Reach {
  var name: String {
    switch self {
    case .lately: "Liked lately"
    case .mixed: "Old and new"
    case .whole: "Everything liked"
    }
  }
}

extension Following.Fame {
  var name: String {
    switch self {
    case .wellKnown: "Well known"
    case .mixed: "Known or not"
    case .lesserKnown: "Lesser known"
    }
  }
}
