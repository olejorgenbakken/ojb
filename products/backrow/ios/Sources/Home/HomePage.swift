import Media
import SwiftUI

struct HomePage: View {
  @Environment(Model.self) private var model
  @State private var isConnecting = false

  var body: some View {
    Group {
      if model.library.titles.isEmpty, model.unread.isEmpty, model.unreadLines == 0 {
        EmptyPage(sentence: "Home starts with films and series already seen.")
      } else {
        List {
          if hasNews { news }
          let unanswered = model.library.unanswered.count
          let isFirst = !model.library.titles.contains { $0.opinion != nil }
          // Until something is answered, this is what the page is for.
          if unanswered > 0, isFirst { opinions(unanswered, isFirst: true) }
          suggestions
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
          if model.trakt == .off { connect }
        }
      }
    }
    .navigationTitle("Home")
    .toolbar {
      ToolbarItem(placement: .topBarTrailing) {
        NavigationLink(value: Route.settings) { Label("Settings", systemImage: "gearshape") }
      }
    }
    .sheet(isPresented: $isConnecting) { ConnectSheet() }
    .task(id: model.library.seeds.map(\.id)) { await model.fetchSuggestions() }
  }

  private var news: some View {
    Section {
      if hasTraktNews { TraktRow(isConnecting: $isConnecting) }
      if model.unreadLines > 0 {
        VStack(alignment: .leading) {
          Text("\(counted(model.unreadLines, "saved line", "saved lines")) could not be read")
          Text("Nothing is deleted. The export is without this.").foregroundStyle(Color.grey)
        }
      }
      if !model.unread.isEmpty {
        NavigationLink(value: Route.unread) {
          Text("\(counted(model.unread.count, "title", "titles")) from Trakt could not be read")
        }
      }
    }
  }

  private var hasNews: Bool {
    hasTraktNews || !model.unread.isEmpty || model.unreadLines > 0
  }

  /// The daily fetch is not news, and neither is being offline.
  private var hasTraktNews: Bool {
    switch model.trakt {
    case .off, .connected: false
    case .fetching, .stopped(reason: _, isOffline: true, fetched: _): !model.hasFetchedTrakt
    case .stopped, .ended, .leaving: true
    }
  }

  private func opinions(_ count: Int, isFirst: Bool) -> some View {
    Section {
      VStack(alignment: .leading) {
        Text("\(count.formatted()) without an opinion").font(.headline)
        Text("What was liked decides what is suggested.").foregroundStyle(Color.grey)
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
    if !suggestions.isEmpty {
      Section("What to see next") {
        ForEach(suggestions) { suggestion in
          NavigationLink(value: Route.title(suggestion.work)) {
            TitleRow(work: suggestion.work, detail: suggestion.reason)
          }
        }
      }
    } else if let reason = model.suggestionsFailed {
      Section("What to see next") {
        Text("The suggestions come from Trakt. \(reason)")
        Button("Retry", systemImage: "arrow.clockwise") { Task { await model.fetchSuggestions() } }
      }
    }
  }

  private var connect: some View {
    Section {
      VStack(alignment: .leading) {
        Text("Trakt").font(.headline)
        Text("Fetch films and series already seen there").foregroundStyle(Color.grey)
        Button("Connect", systemImage: "link") { isConnecting = true }
      }
    }
  }
}
