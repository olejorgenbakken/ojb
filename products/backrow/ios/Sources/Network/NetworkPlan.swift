import Foundation
import Media

/// Where the network starts: around a title that need not be in the library, at a name, or at
/// neither.
nonisolated struct NetworkStart: Equatable, Identifiable {
  /// The same for all, so that a new start takes the place of the last one.
  let id = 0
  let turn = UUID()
  var work: Work?
  /// What the title is made of.
  var leads: [Lead] = []
  var chosen: Network.Node.ID?
}

/// The network with the places in it.
nonisolated struct NetworkPlan: Equatable {
  var network: Network
  var places: [Network.Node.ID: Network.Point] = [:]

  /// A film, a series, a person or a series of films is in it from the start. All that share a
  /// genre or a decade would hang together.
  static let kinds: Set<Lead.Kind> = [.director, .creator, .composer, .actor, .person, .series]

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
