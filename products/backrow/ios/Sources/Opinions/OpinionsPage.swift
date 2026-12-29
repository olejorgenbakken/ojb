import Media
import SwiftUI

/// Goes through what is seen, ten at a time. Each answer is saved at once, so it can be left at any
/// time.
struct OpinionsPage: View {
  @Environment(Model.self) private var model
  @Environment(\.accessibilityReduceMotion) private var isStill
  /// Nothing until the page is there to choose them.
  @State private var titles: [Work]?
  @State private var answers: [Fact.Opinion] = []
  @State private var isSaving = false
  @GestureState private var drag = CGFloat.zero

  private var total: Int { titles?.count ?? 0 }
  private var current: Work? { answers.count < total ? titles?[answers.count] : nil }

  var body: some View {
    // Never without a view, since `onAppear` is only called on one.
    ZStack {
      if let current {
        card(current)
      } else if !answers.isEmpty {
        summary
      } else if titles != nil {
        nothing
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .navigationTitle(current == nil ? "Opinions" : "Liked?")
    .navigationSubtitle(current == nil ? "" : "\(answers.count + 1) of \(total)")
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      ToolbarItem(placement: .topBarTrailing) {
        Button("Undo", systemImage: "arrow.uturn.backward") { undo() }
          .disabled(answers.isEmpty || isSaving)
          .keyboardShortcut("z")
      }
    }
    .onAppear { if titles == nil { begin() } }
  }

  private func card(_ work: Work) -> some View {
    ScrollView {
      VStack {
        // Small enough for the buttons to be on the screen, and never the poster of the title before.
        Poster(work: work, width: 180).id(work.id)
          .offset(x: isStill ? 0 : drag)
          .rotationEffect(.degrees(isStill ? 0 : drag / 20))
        // At least two lines, so that the buttons stay where they are from one title to the next.
        Text(work.name).font(.title2.weight(.semibold)).lineLimit(2...)
        Text(work.detail).foregroundStyle(Color.grey)
        // In the page, so that nothing lies over the tab bar.
        ViewThatFits(in: .horizontal) {
          HStack { buttons }
          VStack { buttons }
        }
        .buttonStyle(.glass)
        .controlSize(.large)
        .disabled(isSaving)
        .padding(.top)
      }
      .multilineTextAlignment(.center)
      .frame(maxWidth: .infinity)
      .padding()
      .contentShape(.rect)
      .gesture(
        DragGesture(minimumDistance: 20)
          .updating($drag) { value, drag, _ in
            if abs(value.translation.width) > abs(value.translation.height) {
              drag = value.translation.width
            }
          }
          .onEnded { value in
            let (x, y) = (value.translation.width, value.translation.height)
            if abs(x) > 80, abs(x) > abs(y) { answer(x > 0 ? .like : .dislike) }
          }
      )
    }
  }

  @ViewBuilder private var buttons: some View {
    Button("Did not like", systemImage: "hand.thumbsdown") { answer(.dislike) }
      .keyboardShortcut(.leftArrow, modifiers: [])
    Button("No opinion") { answer(.pass) }
      .keyboardShortcut(.downArrow, modifiers: [])
    Button("Like", systemImage: "hand.thumbsup") { answer(.like) }
      .keyboardShortcut(.rightArrow, modifiers: [])
  }

  private var nothing: some View {
    ContentUnavailableView {
      Text("Every title that is seen has an answer.").font(.body)
    } actions: {
      MainButton("Done") { model.homePath = [] }
    }
  }

  private var summary: some View {
    let left = model.library.unanswered.count
    return ContentUnavailableView {
      Text("\(answers.count.formatted()) answered")
    } description: {
      Text(
        """
        \(count(.like)) liked, \(count(.dislike)) not liked, \(count(.pass)) without an opinion
        """
      )
      .foregroundStyle(Color.grey)
    } actions: {
      if left > 0 {
        MainButton("\(min(left, 10).formatted()) more") { begin() }
        Button("Done") { model.homePath = [] }.buttonStyle(.glass).controlSize(.large)
      } else {
        MainButton("Done") { model.homePath = [] }
      }
    }
  }

  private func count(_ opinion: Fact.Opinion) -> String {
    answers.count { $0 == opinion }.formatted()
  }

  private func begin() {
    answers = []
    titles = model.library.unanswered.prefix(10).map(\.work)
  }

  private func answer(_ opinion: Fact.Opinion) {
    guard !isSaving, let work = current else { return }
    save {
      if await model.answer(opinion, about: work) { answers.append(opinion) }
    }
  }

  private func undo() {
    guard !isSaving, !answers.isEmpty, let work = titles?[answers.count - 1] else { return }
    save {
      if await model.answer(nil, about: work) { answers.removeLast() }
    }
  }

  private func save(_ change: @escaping () async -> Void) {
    isSaving = true
    Task {
      await change()
      isSaving = false
    }
  }
}
