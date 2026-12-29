import Media
import SwiftUI

/// The same page for a film, a series and a game.
struct TitlePage: View {
  @Environment(Model.self) private var model
  @Environment(\.dynamicTypeSize) private var size
  let work: Work

  private var title: Title? { model.library.known(work) }
  private var known: Work { title?.work ?? work }
  private var isSeen: Bool { title?.isSeen == true }

  var body: some View {
    List {
      Section {
        HStack(alignment: .top) {
          if !size.isAccessibilitySize { Poster(work: known, width: 84) }
          VStack(alignment: .leading) {
            Text(known.name).font(.title2.weight(.semibold))
            Text(isSeen ? "\(known.detail). \(known.kind.seen)" : known.detail)
              .font(.subheadline).foregroundStyle(Color.grey)
          }
        }
        .accessibilityElement(children: .combine)
        if size.isAccessibilitySize { actions }
      }
      if isSeen {
        Section("Opinion") {
          answer(.like, "Liked", "hand.thumbsup")
          answer(.dislike, "Did not like", "hand.thumbsdown")
          answer(.pass, "No opinion", "minus")
        }
      }
      if !isSeen {
        let isRefused = title?.isNotInterested == true
        Section("Suggestions") {
          choice("Not interested", "eye.slash", isChosen: isRefused) {
            await model.refuse(known, !isRefused)
          }
        }
      }
      if let rating = title?.rating {
        ValueRow("Rating at Trakt", "\(rating.formatted()) of 10")
      }
      if let number = known.numbers[.imdb],
        let address = URL(string: "https://www.imdb.com/title/\(number)/")
      {
        // `Media` has a `Link` too.
        Section("Links") { SwiftUI.Link("IMDb", destination: address) }
      }
    }
    .navigationTitle(known.name)
    .navigationBarTitleDisplayMode(.inline)
    // It stands on the page, and is here for the way back.
    .toolbar(removing: .title)
    .safeAreaBar(edge: .bottom) {
      if !size.isAccessibilitySize {
        ViewThatFits {
          HStack { actions }
          VStack { actions }
        }
        .padding()
      }
    }
  }

  /// A tap on the one that is chosen takes it back.
  private func answer(_ opinion: Fact.Opinion, _ name: String, _ symbol: String) -> some View {
    let isChosen = title?.opinion == opinion
    return choice(name, symbol, isChosen: isChosen) {
      await model.answer(isChosen ? nil : opinion, about: known)
    }
  }

  private func choice(
    _ name: String, _ symbol: String, isChosen: Bool, _ change: @escaping () async -> Bool
  ) -> some View {
    Button {
      Task { _ = await change() }
    } label: {
      HStack {
        Label(name, systemImage: symbol)
        Spacer()
        if isChosen { Image(systemName: "checkmark").accessibilityHidden(true) }
      }
    }
    .accessibilityAddTraits(isChosen ? .isSelected : [])
  }

  /// At most two.
  @ViewBuilder private var actions: some View {
    let isSaved = title?.isSavedForLater == true
    if isSeen {
      Button("Not \(known.kind.seen.lowercased())") {
        Task { await model.mark(known, seen: false) }
      }
      .buttonStyle(.glass).controlSize(.large)
    } else {
      MainButton("Mark as \(known.kind.seen.lowercased())") {
        Task { await model.mark(known, seen: true) }
      }
    }
    if isSaved || !isSeen {
      SaveButton(work: known, isSaved: isSaved)
        .buttonStyle(.glass).controlSize(.large)
    }
  }
}
