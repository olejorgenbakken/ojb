import Media
import SwiftUI

/// What to see next, and everything that decides it.
struct TastePage: View {
  @Environment(Model.self) private var model
  @Environment(\.dynamicTypeSize) private var size
  /// Those that were chosen when the page was shown, so that no row goes when it is answered.
  @State private var titles: [Work] = []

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
              ValueRow(Shelf.savedForLater.name, saved.formatted())
            }
          }
          ForEach(model.taste.rows, content: row)
          history
          NavigationLink("Likes and dislikes", value: Route.likes)
        }
      }
    }
    .navigationTitle("Taste")
    .toolbar {
      ToolbarItem(placement: .topBarTrailing) {
        NavigationLink(value: Route.settings) { Label("Settings", systemImage: "gearshape") }
      }
    }
    // Taste lies under the grid and the opinions, where each tap can change what to ask about.
    .task(id: moment) {
      guard moment.isShown else { return }
      choose()
      await model.fetchSuggestions()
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
    Section("What to see next") {
      if model.isSuggesting { leaning }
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
  private var leaning: some View {
    ViewThatFits(in: .horizontal) {
      HStack { leanings }
      VStack(alignment: .leading) { leanings }
    }
    .buttonStyle(.bordered)
    .buttonBorderShape(.capsule)
  }

  @ViewBuilder private var leanings: some View {
    @Bindable var model = model
    Menu {
      Picker("From", selection: $model.following.reach) {
        ForEach(Following.Reach.allCases, id: \.self) { Text($0.name) }
      }
    } label: {
      chosen(model.following.reach.name)
    }
    .accessibilityLabel("From")
    .accessibilityValue(model.following.reach.name)
    Menu {
      Picker("How known", selection: $model.following.fame) {
        ForEach(Following.Fame.allCases, id: \.self) { Text($0.name) }
      }
    } label: {
      chosen(model.following.fame.name)
    }
    .accessibilityLabel("How known")
    .accessibilityValue(model.following.fame.name)
  }

  private func chosen(_ name: String) -> some View {
    HStack(spacing: 4) {
      Text(name)
      Image(systemName: "chevron.up.chevron.down").imageScale(.small)
    }
  }

  // MARK: More from each name

  private func row(_ row: Taste.Row) -> some View {
    Section {
      // Posters side by side have no room for the largest text.
      if size.isAccessibilitySize {
        ForEach(row.works.prefix(3)) { work in
          NavigationLink(value: Route.title(work)) { TitleRow(work: work, detail: work.detail) }
            .contextMenu { TitleMenu(work: work) }
        }
      } else {
        ScrollView(.horizontal, showsIndicators: false) {
          LazyHStack(spacing: 12) {
            ForEach(row.works) { work in
              // A list would make one link of them all.
              Button {
                model.open(.title(work))
              } label: {
                SeenPoster(work: work, width: 108)
              }
              .buttonStyle(.plain)
              .contextMenu { TitleMenu(work: work) }
            }
          }
          .frame(height: 162)
        }
        .listRowInsets(EdgeInsets())
        .listRowBackground(Color.clear)
      }
    } header: {
      header(row)
    }
  }

  private func header(_ row: Taste.Row) -> some View {
    let layout =
      size.isAccessibilitySize
      ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
    let liked = row.from.count { $0.opinion == .like }
    return layout {
      Button {
        if let listing = row.lead.listing(in: model.library) { model.open(.titles(listing)) }
      } label: {
        VStack(alignment: .leading) {
          HStack(spacing: 4) {
            Text(row.lead.shownName).font(.headline).foregroundStyle(Color.primary)
            Image(systemName: "chevron.right").imageScale(.small).accessibilityHidden(true)
          }
          Text(
            liked > 0 ? "\(row.lead.role), \(liked.formatted()) liked" : row.lead.role
          )
          .font(.subheadline)
        }
        .foregroundStyle(Color.grey)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(.rect)
      }
      .buttonStyle(.plain)
      .contextMenu { LeadMenu(lead: row.lead) }
      LeadThumbs(lead: row.lead)
    }
    .textCase(nil)
  }

  // MARK: From history

  @ViewBuilder private var history: some View {
    let unanswered = model.library.unanswered.count
    let titles = titles.filter { model.library.known($0)?.isSeen == true }
    if !titles.isEmpty {
      Section("From history") {
        ForEach(titles) { work in
          HStack {
            Button {
              model.open(.title(work))
            } label: {
              TitleRow(work: work, detail: work.detail)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            TitleThumbs(work: work)
          }
          .contextMenu { TitleMenu(work: work) }
        }
        if unanswered > 0 {
          Button("One at a time") { model.isAnswering = true }
          Button {
            model.showHistory(.unanswered)
          } label: {
            ValueRow("All without an opinion", unanswered.formatted())
          }
        }
      }
    }
  }

  /// Those without an opinion first, and then the last that were answered.
  private func choose() {
    let answered = model.library.titles.filter { $0.isSeen && $0.opinion != nil }
    titles = (model.library.unanswered + answered).prefix(8).map(\.work)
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
