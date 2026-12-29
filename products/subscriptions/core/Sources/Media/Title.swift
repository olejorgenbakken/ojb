/// A film, a series or a game, with all that is said of it.
public struct Title: Equatable, Identifiable, Sendable {
  public var id: Work.ID { work.id }
  public internal(set) var work: Work
  public internal(set) var isSeen = false
  /// Nothing when it is not seen. Two sources that count the same are not added together.
  public internal(set) var times: Int?
  public internal(set) var isSavedForLater = false
  /// The person does not want it suggested.
  public internal(set) var isNotInterested = false
  /// What a service gave it.
  public internal(set) var rating: Double?
  /// Nothing when the person has not been asked, or when it is not seen.
  public internal(set) var opinion: Fact.Opinion?
  /// What was said before it was marked as not seen. It counts again when it is marked as seen.
  public internal(set) var keptOpinion: Fact.Opinion?

  init(_ work: Work, _ facts: [Fact]) {
    self.work = work
    let facts = facts.sorted { $0.isNewer(than: $1) }
    let person = facts.filter { $0.source == .person }.map(\.event)
    let services = facts.filter { $0.source != .person }.map(\.event)

    // What the person said last counts, whatever a service says.
    let times = facts.compactMap { if case .seen(let times) = $0.event { times } else { nil } }
    isSeen = person.first { $0.name == "seen" }.map { $0 != .notSeen } ?? !times.isEmpty
    if isSeen { self.times = times.max() }
    // One that the person says is seen is no longer for later, until it is saved again.
    let plan = person.first { $0.name == "wanted" || ($0.name == "seen" && $0 != .notSeen) }
    isSavedForLater = plan.map { $0 == .wanted } ?? (!isSeen && services.contains(.wanted))
    isNotInterested = plan == .notInterested
    rating =
      facts.lazy.compactMap { if case .rated(let rating) = $0.event { rating } else { nil } }
      .first
    let answer =
      facts.lazy.compactMap { if case .answered(let answer) = $0.event { answer } else { nil } }
      .first
    if isSeen { opinion = answer } else { keptOpinion = answer }
  }
}
