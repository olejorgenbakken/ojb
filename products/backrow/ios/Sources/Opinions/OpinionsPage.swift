import Media
import SwiftUI

/// Goes through what is seen, ten at a time. The poster goes to a pile on its side, and the piles
/// are the buttons. Each answer is saved at once, so it can be left at any time.
struct OpinionsPage: View {
  private struct Said {
    let work: Work
    var opinion: Fact.Opinion
  }

  private nonisolated struct Pull: Equatable {
    let work: Work.ID
    let x: CGFloat
    /// Letting go counts.
    var isFar: Bool { abs(x) > 80 }
    var opinion: Fact.Opinion { x > 0 ? .like : .dislike }
  }

  private nonisolated enum Place: Hashable {
    case middle, like, dislike

    init(_ opinion: Fact.Opinion?) {
      self =
        switch opinion {
        case .like: .like
        case .dislike: .dislike
        case .pass, nil: .middle
        }
    }
  }

  private nonisolated struct Places: PreferenceKey {
    static var defaultValue: [Place: Anchor<CGRect>] { [:] }
    static func reduce(
      value: inout [Place: Anchor<CGRect>], nextValue: () -> [Place: Anchor<CGRect>]
    ) {
      value.merge(nextValue()) { _, new in new }
    }
  }

  @Environment(Model.self) private var model
  @Environment(\.dismiss) private var dismiss
  @Environment(\.dynamicTypeSize) private var size
  @Environment(\.accessibilityReduceMotion) private var isStill
  /// Nothing until the page is there to choose them.
  @State private var titles: [Work]?
  /// In the order they were given.
  @State private var said: [Said] = []
  /// Answers that are on their way to be saved.
  @State private var saving = 0
  /// When the last poster has landed.
  @State private var isDone = false
  /// Goes back by itself, also when the system stops the drag.
  @GestureState(resetTransaction: Transaction(animation: .snappy)) private var pull: Pull?
  @AccessibilityFocusState private var spoken: Work.ID?

  private var current: Work? { titles?.first { opinion(of: $0) == nil } }
  /// Those without an answer, also not one that is on its way to be saved.
  private var left: [Work] {
    model.library.unanswered.map(\.work).filter { opinion(of: $0) == nil }
  }

  private func opinion(of work: Work) -> Fact.Opinion? {
    said.first { $0.work.id == work.id }?.opinion
  }

  var body: some View {
    let isOver = isDone && current == nil
    // Never without a view, since `onAppear` is only called on one.
    ZStack {
      if let titles {
        if titles.isEmpty { nothing } else if isOver { answers(titles) } else { asking }
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .navigationTitle(isOver || titles?.isEmpty != false ? "Opinions" : "Liked?")
    .navigationSubtitle(subtitle(isOver))
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      ToolbarItem(placement: .cancellationAction) {
        Button("Close", systemImage: "xmark") { dismiss() }.keyboardShortcut(.cancelAction)
      }
      if !said.isEmpty, !isOver {
        ToolbarItem(placement: .topBarTrailing) {
          Button("Undo", systemImage: "arrow.uturn.backward") {
            if let last = said.last { say(nil, about: last.work) }
          }
          .keyboardShortcut("z")
        }
      }
    }
    .onAppear { if titles == nil { begin() } }
    .onChange(of: pull?.isFar == true) { _, isFar in if isFar { model.feel(.letsGo) } }
    .onChange(of: current?.id) { _, id in spoken = id }
  }

  private func subtitle(_ isOver: Bool) -> String {
    guard let total = titles?.count, total > 0, !isOver else { return "" }
    return "\(min(said.count + 1, total)) of \(total)"
  }

  private var nothing: some View {
    ContentUnavailableView {
      Text("Every title that is seen has an answer.").font(.body)
    } actions: {
      MainButton("Done") { dismiss() }
    }
  }

  // MARK: One at a time

  private var asking: some View {
    VStack(spacing: 0) {
      // It scrolls only when the text is too large for the screen.
      ViewThatFits(in: .vertical) {
        card
        ScrollView { card }
      }
      piles
    }
    .overlayPreferenceValue(Places.self) { places in
      GeometryReader { room in posters(places.mapValues { room[$0] }) }
        .allowsHitTesting(false)
    }
  }

  /// The words are over the poster, away from the pile it goes to, so that they change unnoticed.
  private var card: some View {
    VStack(spacing: 8) {
      ZStack(alignment: .bottom) {
        // Room for two lines, so that the poster stays where it is.
        VStack(spacing: 2) {
          Text(" \n ").font(.headline)
          Text(" ").font(.subheadline)
        }
        .hidden()
        if let current {
          VStack(spacing: 2) {
            Text(current.name).font(.headline)
              .accessibilityAddTraits(.isHeader)
              .accessibilityFocused($spoken, equals: current.id)
            Text(current.detail).font(.subheadline).foregroundStyle(Color.grey)
          }
          .id(current.id)
          .accessibilityActions {
            Button("Liked") { answer(.like) }
            Button("Disliked") { answer(.dislike) }
            Button("No opinion") { answer(.pass) }
          }
        }
      }
      .multilineTextAlignment(.center)
      .padding(.horizontal)
      Color.clear
        .frame(minHeight: 150, idealHeight: 200, maxHeight: .infinity)
        .anchorPreference(key: Places.self, value: .bounds) { [.middle: $0] }
    }
    .frame(maxWidth: .infinity)
    .contentShape(.rect)
    .gesture(
      DragGesture(minimumDistance: 20)
        .updating($pull) { value, pull, _ in pull = pulled(value) }
        .onEnded { value in
          if let pull = pulled(value), pull.isFar { answer(pull.opinion) }
        }
    )
  }

  private func pulled(_ value: DragGesture.Value) -> Pull? {
    let (x, y) = (value.translation.width, value.translation.height)
    guard let current, abs(x) > abs(y) else { return nil }
    return Pull(work: current.id, x: x)
  }

  /// All that are seen, each one view, so that a poster moves between the middle and its pile.
  private func posters(_ places: [Place: CGRect]) -> some View {
    let isLarge = size.isAccessibilitySize
    let shown = (isLarge ? [] : top(.dislike) + top(.like)) + [current].compactMap(\.self)
    return ForEach(shown) { work in
      let opinion = opinion(of: work)
      let place = places[Place(opinion)] ?? .zero
      let width =
        opinion == nil
        ? max(0, min(place.width - 64, (place.height - 16) * 2 / 3, 340)) : place.width
      let x = pull?.work == work.id && !isStill ? pull?.x ?? 0 : 0
      Poster(work: work, width: width, isWhole: true)
        .rotationEffect(.degrees(opinion.map { tilt(of: work, in: $0) } ?? x / 24))
        .position(x: place.midX + x, y: place.midY)
        // The one that lands is over the next one.
        .zIndex(Double(said.firstIndex { $0.work.id == work.id } ?? -1))
        .transition(.opacity)
    }
  }

  /// The three that are seen in a pile, the last on top.
  private func top(_ opinion: Fact.Opinion) -> [Work] {
    said.filter { $0.opinion == opinion }.suffix(3).map(\.work)
  }

  private func tilt(of work: Work, in opinion: Fact.Opinion) -> Double {
    switch Array(top(opinion).reversed()).firstIndex(where: { $0.id == work.id }) {
    case 1: 6
    case 2: -7
    default: 0
    }
  }

  @ViewBuilder private var piles: some View {
    let pass = Button("No opinion") { answer(.pass) }
      .buttonStyle(.plain)
      .keyboardShortcut(.downArrow, modifiers: [])
      .frame(minHeight: 44)
    Group {
      if size.isAccessibilitySize {
        VStack {
          HStack {
            pile(.dislike)
            pile(.like)
          }
          pass
        }
      } else {
        HStack(alignment: .bottom, spacing: 0) {
          pile(.dislike)
          Spacer(minLength: 0)
          pass.lineLimit(1)
          Spacer(minLength: 0)
          pile(.like)
        }
      }
    }
    .frame(maxWidth: 480)
    .padding(.horizontal, 8)
    .padding(.bottom, 8)
    .disabled(current == nil)
  }

  private func pile(_ opinion: Fact.Opinion) -> some View {
    let isLike = opinion == .like
    let isLarge = size.isAccessibilitySize
    let count = said.count { $0.opinion == opinion }
    return Button {
      answer(opinion)
    } label: {
      VStack(spacing: 4) {
        RoundedRectangle(cornerRadius: 8).fill(Color(.secondarySystemFill))
          .overlay {
            Image(systemName: isLike ? "hand.thumbsup" : "hand.thumbsdown")
              .foregroundStyle(Color.primary)
          }
          .frame(width: 48, height: 72)
          .anchorPreference(key: Places.self, value: .bounds) {
            [Place(opinion): $0]
          }
          .padding(.bottom, 4)
        if !isLarge {
          Text(isLike ? "Liked" : "Disliked").lineLimit(1)
          // The line is there from the start, so that nothing moves.
          Text(count > 0 ? count.formatted() : " ").font(.footnote).monospacedDigit()
        }
      }
      .frame(minWidth: 104)
      .padding(.vertical, 8)
    }
    .buttonStyle(
      PileStyle(
        isNear: pull?.opinion == opinion, isOn: pull?.opinion == opinion && pull?.isFar == true)
    )
    .keyboardShortcut(isLike ? .rightArrow : .leftArrow, modifiers: [])
    .accessibilityLabel(isLike ? "Liked" : "Disliked")
    .accessibilityValue(count.formatted())
  }

  // MARK: All of them

  private func answers(_ titles: [Work]) -> some View {
    List {
      Section {
        ForEach(titles) { work in
          let layout =
            size.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
          layout {
            TitleRow(work: work, detail: work.detail)
              .frame(maxWidth: .infinity, alignment: .leading)
            Thumbs(name: work.name, thumb: opinion(of: work)?.thumb) { thumb in
              say(thumb.map(Fact.Opinion.init) ?? .pass, about: work)
            }
          }
        }
      } header: {
        VStack(alignment: .leading) {
          Text("\(said.count.formatted()) answered").font(.title2.weight(.semibold))
            .foregroundStyle(Color.primary)
          Text(
            """
            \(count(.like)) liked, \(count(.dislike)) disliked, \(count(.pass)) with no opinion
            """
          )
          .font(.subheadline).foregroundStyle(Color.grey)
        }
        .textCase(nil)
      }
      Section {
        VStack {
          let left = left.count
          if left > 0 {
            MainButton("\(min(left, 10).formatted()) more") { begin() }
            Button("Done") { dismiss() }.buttonStyle(.glass).controlSize(.large)
          } else {
            MainButton("Done") { dismiss() }
          }
        }
        .frame(maxWidth: .infinity)
        .listRowBackground(Color.clear)
      }
    }
  }

  private func count(_ opinion: Fact.Opinion) -> String {
    said.count { $0.opinion == opinion }.formatted()
  }

  // MARK: What is said

  private func begin() {
    let next = Array(left.prefix(10))
    said = []
    isDone = false
    titles = next
    // Each is there when its turn comes.
    for work in next { Task { _ = await model.posters.image(for: work) } }
  }

  private func answer(_ opinion: Fact.Opinion) {
    guard let current else { return }
    say(opinion, about: current)
    guard self.current == nil else { return }
    Task {
      // The poster lands first, and the last like or dislike is felt alone.
      try? await Task.sleep(for: .milliseconds(400))
      guard self.current == nil, !isDone else { return }
      isDone = true
      model.feel(.done)
    }
  }

  /// Shown at once, so that fast answers are not lost, and in the end always what is saved.
  ///
  /// - Parameter opinion: nothing to take the answer back.
  private func say(_ opinion: Fact.Opinion?, about work: Work) {
    withAnimation(isStill ? nil : .snappy) { set(opinion, about: work) }
    saving += 1
    Task {
      await model.answer(opinion, about: work)
      saving -= 1
      // Only when all are back, so that one that is saved does not undo a newer one.
      guard saving == 0 else { return }
      for title in titles ?? [] { set(model.library.known(title)?.opinion, about: title) }
    }
  }

  private func set(_ opinion: Fact.Opinion?, about work: Work) {
    // Another ten can have begun.
    guard titles?.contains(where: { $0.id == work.id }) == true else { return }
    let index = said.firstIndex { $0.work.id == work.id }
    if let opinion {
      if let index {
        said[index].opinion = opinion
      } else {
        said.append(Said(work: work, opinion: opinion))
      }
    } else if let index {
      said.remove(at: index)
      isDone = false
    }
  }
}

/// It fills when letting go of the poster counts.
private struct PileStyle: ButtonStyle {
  let isNear: Bool, isOn: Bool

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .foregroundStyle(isOn ? Color(.systemBackground) : .primary)
      .background(
        isOn ? Color.primary : isNear ? Color(.secondarySystemBackground) : .clear,
        in: .rect(cornerRadius: 20)
      )
      .contentShape(.rect(cornerRadius: 20))
      .opacity(configuration.isPressed ? 0.6 : 1)
  }
}
