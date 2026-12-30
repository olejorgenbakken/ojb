import Foundation
import Media
import SwiftUI

/// Where the network starts, and all that it takes to show it at once.
nonisolated struct NetworkStart: Equatable, Identifiable {
  /// The same for all, so that a new start takes the place of the last one.
  let id = 0
  let turn = UUID()
  let place: NetworkPlace
  var plan: NetworkPlan
  var chosen: Network.Node.ID
  var images: [Network.Node.ID: UIImage] = [:]
  /// What ties the chosen one to the rest.
  let sentence: String
  /// The node of the page that lies under the network, which it closes into. None under Taste.
  var origin: Network.Node.ID?
}

/// What the network is shown around.
nonisolated enum NetworkPlace: Equatable {
  /// The name that ties most of the liked titles together.
  case taste
  /// A title that need not be in the library, and what it is made of.
  case title(Work, [Lead])
  case name(Lead)

  var centre: (work: Work, leads: [Lead])? {
    if case .title(let work, let leads) = self { (work, leads) } else { nil }
  }

  /// Genres, decades and countries are there only from the page of one.
  var kinds: Set<Lead.Kind> {
    if case .name(let lead) = self {
      NetworkPlan.kinds.union([lead.kind])
    } else {
      NetworkPlan.kinds
    }
  }
}

/// The network on its way out of a page, or back into it.
nonisolated struct NetworkZoom: Equatable {
  var start: NetworkStart
  /// From 0, where the node of the page is as wide as the screen, to 1, where the network stands.
  var progress: Double
  /// Where the network was when it was closed.
  var end: Camera?
  /// If the page is in the network itself, and not on a tab.
  let isInNetwork: Bool
}

/// The network with the places in it.
nonisolated struct NetworkPlan: Equatable {
  var network: Network
  var places: [Network.Node.ID: Network.Point] = [:]

  /// A film, a series, a person or a series of films is in it from the start. All that share a
  /// genre or a decade would hang together.
  static let kinds: Set<Lead.Kind> = Lead.people.union([.series])

  /// What the panel in the network covers at the bottom.
  static let covered = 190.0

  /// The chosen one and those around it, or all of them.
  func camera(
    around chosen: Network.Node.ID?, in size: CGSize, below: Double = Self.covered
  ) -> Camera {
    let ids = chosen.map { [$0] + (network[$0]?.near ?? []) } ?? network.nodes.map(\.id)
    return .showing(ids.compactMap { places[$0] }, in: size, below: below)
  }

  /// Away from the main thread, since it goes through the whole library many times.
  @concurrent static func make(
    _ library: Library, _ answers: [Question.ID: Answer], _ following: Following,
    of kinds: Set<Lead.Kind>, around centre: (work: Work, leads: [Lead])?,
    keeping old: [Network.Node.ID: Network.Point] = [:]
  ) async -> NetworkPlan {
    let network = library.network(answers, following, of: kinds, around: centre)
    return NetworkPlan(network: network, places: network.layout(keeping: old))
  }
}

extension Model {
  /// Opens from the card. From a page it is the same movement as a pinch.
  func openNetwork(_ start: NetworkStart) {
    guard networkZoom == nil else { return }
    if start.place == .taste {
      networkStart = start
    } else {
      beginZoom(start)
      settleZoom(isOpening: true)
    }
  }

  func beginZoom(_ start: NetworkStart) {
    networkZoom = NetworkZoom(start: start, progress: 0, isInNetwork: networkStart != nil)
  }

  /// The rest of the way when the fingers have let go.
  func settleZoom(isOpening: Bool) {
    guard let zoom = networkZoom else { return }
    withAnimation(.smooth, completionCriteria: .logicallyComplete) {
      networkZoom?.progress = isOpening ? 1 : 0
    } completion: {
      guard self.networkZoom?.start.turn == zoom.start.turn else { return }
      guard isOpening else {
        self.networkZoom = nil
        return
      }
      var start = zoom.start
      start.origin = zoom.isInNetwork ? self.networkStart?.origin : start.chosen
      Self.atOnce { self.networkStart = start }
      Task {
        // The network lies there by now, and looks the same.
        try? await Task.sleep(for: .milliseconds(100))
        self.networkZoom = nil
      }
    }
  }

  /// Back into the page that it was opened from.
  func closeNetwork(_ shown: NetworkStart, from camera: Camera) {
    guard networkZoom == nil else { return }
    guard let origin = shown.origin, shown.plan.places[origin] != nil else {
      networkStart = nil
      return
    }
    var start = shown
    start.chosen = origin
    Self.atOnce {
      networkZoom = NetworkZoom(start: start, progress: 1, end: camera, isInNetwork: false)
      networkStart = nil
    }
    Task {
      // It has to be drawn there before it can move from there.
      try? await Task.sleep(for: .milliseconds(50))
      settleZoom(isOpening: false)
    }
  }

  /// Into the page of the chosen one, which grows out of it.
  ///
  /// - Parameter push: puts the page in the stack of the network.
  func enterPage(from shown: NetworkStart, at camera: Camera, push: () -> Void) {
    guard networkZoom == nil else { return }
    Self.atOnce {
      networkZoom = NetworkZoom(start: shown, progress: 1, end: camera, isInNetwork: true)
      push()
    }
    feel(.enter)
    Task {
      // It has to be drawn there before it can move from there.
      try? await Task.sleep(for: .milliseconds(50))
      settleZoom(isOpening: false)
    }
  }

  private static func atOnce(_ change: () -> Void) {
    var still = Transaction()
    still.disablesAnimations = true
    withTransaction(still, change)
  }

  /// Asks for what titles are made of, at most 100 questions each time. That is when the network is
  /// opened, when what it shows is changed, and when it is tried again.
  ///
  /// - Parameter tell: how many are left, each time some have come.
  func fetchNetwork(of kinds: Set<Lead.Kind>, tell: (Int) -> Void) async throws {
    guard isOpen, isSuggesting else { return }
    let turn = answersTurn
    var rest = library.networkToAsk(allGroups, of: kinds).prefix(100)
    guard !rest.isEmpty else { return }
    defer { if turn == answersTurn { saveAnswers() } }
    while !rest.isEmpty {
      tell(rest.count)
      let next = rest.prefix(5)
      rest = rest.dropFirst(5)
      let found = await Self.ask(next)
      // It can be turned off, or everything deleted, while Trakt answers.
      if turn != answersTurn { return }
      var failure: (any Error)?
      for (id, answer) in found {
        switch answer {
        case .success(let told):
          posters.remember(told.portraits)
          answers[id] = told.answer
        case .failure(let error): failure = error
        }
      }
      try Task.checkCancellation()
      if let failure { throw failure }
    }
    tell(0)
  }
}
