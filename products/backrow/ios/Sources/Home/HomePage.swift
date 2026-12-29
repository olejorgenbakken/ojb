import Media
import SwiftUI

struct HomePage: View {
  @Environment(Model.self) private var model

  var body: some View {
    Group {
      if model.library.isEmpty, model.unreadLines == 0 {
        EmptyPage(sentence: "Home starts with films and series already seen.")
      } else {
        List {
          if model.unreadLines > 0 { unread }
          let unanswered = model.library.unanswered.count
          let isFirst = !model.library.titles.contains { $0.opinion != nil }
          // Until something is answered, this is what the page is for.
          if unanswered > 0, isFirst { opinions(unanswered, isFirst: true) }
          suggestions
          let saved = Shelf.savedForLater.works(in: model.library).count
          if saved > 0 {
            NavigationLink(value: Route.shelf(.savedForLater)) {
              ValueRow(Shelf.savedForLater.name, saved.formatted())
            }
          }
          Section("Seen") {
            ForEach([Shelf.films, .series, .games], id: \.self) { shelf in
              let count = shelf.works(in: model.library).count
              if count > 0 {
                NavigationLink(value: Route.shelf(shelf)) {
                  ValueRow(shelf.name, count.formatted())
                }
              }
            }
            Button("Choose more from posters", systemImage: "plus") { model.showChoices() }
          }
          if unanswered > 0, !isFirst { opinions(unanswered, isFirst: false) }
        }
      }
    }
    .navigationTitle("Home")
    .toolbar {
      ToolbarItem(placement: .topBarTrailing) {
        NavigationLink(value: Route.settings) { Label("Settings", systemImage: "gearshape") }
      }
    }
    // Home lies under the grid and the opinions, where each tap can change what to ask about.
    .task(id: moment) { if moment.isShown { await model.fetchSuggestions() } }
  }

  /// When it is time to look for suggestions again.
  private nonisolated struct Moment: Equatable {
    let isOpen: Bool, isShown: Bool, isOnline: Bool, isSuggesting: Bool
  }

  private var moment: Moment {
    Moment(
      isOpen: model.isOpen, isShown: model.homePath.isEmpty, isOnline: model.isOnline,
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

  private func opinions(_ count: Int, isFirst: Bool) -> some View {
    Section {
      VStack(alignment: .leading) {
        Text("\(count.formatted()) without an opinion").font(.headline)
        Text("Suggestions begin with what was liked.").foregroundStyle(Color.grey)
        if isFirst {
          MainButton("Start") { model.homePath = [.opinions] }
        } else {
          Button("Go through ten") { model.homePath = [.opinions] }.buttonStyle(.glass)
        }
      }
    }
  }

  @ViewBuilder private var suggestions: some View {
    let suggestions = model.suggestions
    let followed = model.followed
    // What is off is on no page but its own, so the way there stays.
    let isFollowing = !followed.isEmpty || !model.following.changes.isEmpty
    let isSettled = model.isSuggesting && !model.isLooking && model.suggestionsFailed == nil
    if !suggestions.isEmpty || (isFollowing && isSettled) {
      Section("What to see next") {
        ForEach(suggestions) { suggestion in
          NavigationLink(value: Route.title(suggestion.work)) {
            TitleRow(work: suggestion.work, detail: Text(suggestion))
          }
          // To the same sides as an opinion. The next one takes its place.
          .swipeActions(edge: .leading) {
            Button("Seen", systemImage: "checkmark") {
              Task { await model.mark(suggestion.work, seen: true) }
            }
            .tint(Color(.darkGray))
          }
          .swipeActions(edge: .trailing) {
            Button("Not interested", systemImage: "eye.slash") {
              Task { await model.refuse(suggestion.work, true) }
            }
            .tint(Color(.darkGray))
          }
        }
        if suggestions.isEmpty {
          let isOff = followed.allSatisfy { model.following[$0.lead] == .off }
          Text(
            isOff
              ? "Everything suggestions follow is off."
              : "Nothing new from what suggestions follow."
          )
        }
        NavigationLink("What suggestions follow", value: Route.following)
      }
    } else if model.isLooking {
      Section("What to see next") {
        ForEach(0..<5, id: \.self) { _ in
          RoundedRectangle(cornerRadius: 8).fill(Color(.secondarySystemFill)).frame(height: 84)
        }
      }
      .accessibilityHidden(true)
    } else if let reason = model.suggestionsFailed {
      Section("What to see next") {
        Text("The suggestions come from Trakt. \(reason)")
        // Without a connection they come by themselves when it is back.
        if model.isOnline {
          Button("Retry", systemImage: "arrow.clockwise") {
            Task { await model.fetchSuggestions() }
          }
        }
        if isFollowing { NavigationLink("What suggestions follow", value: Route.following) }
      }
    }
  }
}
