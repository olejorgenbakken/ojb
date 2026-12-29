import Media
import SwiftUI

/// Between the posters and the opinions.
struct ChosenPage: View {
  @Environment(Model.self) private var model

  var body: some View {
    ScrollView {
      VStack(alignment: .leading) {
        HStack {
          ForEach(model.library.unanswered.prefix(3)) { Poster(work: $0.work, width: 92) }
        }
        .accessibilityHidden(true)
        Text("\(model.library.seenCount.formatted()) seen").font(.largeTitle.bold()).padding(.top)
        Text("What was liked decides what is suggested. It takes ten at a time, and can wait.")
          .foregroundStyle(Color.grey)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding()
    }
    .safeAreaBar(edge: .bottom) {
      VStack {
        MainButton("Say what was liked") { model.homePath = [.opinions] }
        Button("Later") { model.homePath = [] }.buttonStyle(.glass).controlSize(.large)
      }
      .padding()
    }
  }
}

/// Goes through what is seen, ten at a time. Each answer is saved at once, so it can be left at any
/// time.
struct OpinionsPage: View {
  @Environment(Model.self) private var model
  @Environment(\.accessibilityReduceMotion) private var isStill
  @State private var titles: [Work] = []
  @State private var answers: [Fact.Opinion] = []
  @State private var isSaving = false
  @GestureState private var drag = CGFloat.zero

  var body: some View {
    Group {
      if answers.count < titles.count {
        card(titles[answers.count])
      } else if !titles.isEmpty {
        summary
      }
    }
    .navigationTitle(answers.count < titles.count ? "Liked?" : "Opinions")
    .navigationSubtitle(
      answers.count < titles.count ? "\(answers.count + 1) of \(titles.count)" : ""
    )
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      ToolbarItem(placement: .topBarTrailing) {
        Button("Undo", systemImage: "arrow.uturn.backward") { undo() }
          .disabled(answers.isEmpty || isSaving)
          .keyboardShortcut("z")
      }
    }
    .onAppear { if titles.isEmpty { begin() } }
  }

  private func card(_ work: Work) -> some View {
    ScrollView {
      VStack {
        Poster(work: work, width: 236)
          .offset(x: isStill ? 0 : drag)
          .rotationEffect(.degrees(isStill ? 0 : drag / 20))
        Text(work.name).font(.title2.weight(.semibold))
        Text(work.detail).foregroundStyle(Color.grey)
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
    .safeAreaBar(edge: .bottom) {
      ViewThatFits {
        HStack { buttons }
        VStack { buttons }
      }
      .buttonStyle(.glass)
      .controlSize(.large)
      .disabled(isSaving)
      .padding()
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
    guard !isSaving, answers.count < titles.count else { return }
    let work = titles[answers.count]
    save {
      if await model.answer(opinion, about: work) { answers.append(opinion) }
    }
  }

  private func undo() {
    guard !isSaving, !answers.isEmpty else { return }
    let work = titles[answers.count - 1]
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
