public import Foundation

/// One thing a source says of a title. There is one for each title, source and kind of event, so a
/// new one takes the place of the last. Facts from two sources are never joined when they are saved,
/// so a wrong match can be undone.
public struct Fact: Codable, Hashable, Identifiable, Sendable {
  public enum Event: Codable, Hashable, Sendable {
    /// Watched or played. For a series it is how many times an episode of it was watched.
    case seen(times: Int)
    /// What the person said of one that a service says is seen. It is a fact of its own, since the
    /// one from the service comes back each time the service is read.
    case notSeen
    case wanted
    /// The same, for what is saved for later.
    case notWanted
    /// Asked not to be suggested. It and what is saved for later take the place of each other.
    case notInterested
    case rated(outOfTen: Double)
    case answered(Opinion)

    /// Two events with the same name take the place of each other.
    var name: String {
      switch self {
      case .seen, .notSeen: "seen"
      case .wanted, .notWanted, .notInterested: "wanted"
      case .rated: "rated"
      case .answered: "answered"
      }
    }
  }

  /// The answer itself, and not what it counts for in the suggestions.
  public enum Opinion: String, Codable, Sendable {
    case like, dislike
    /// Asked, and without an opinion.
    case pass
  }

  public enum Source: Codable, Hashable, Sendable {
    case person
    case service(Service)
  }

  /// The same on every device. It says in clear what it is about, so in iCloud it is never the name
  /// of a record.
  public let id: String
  public let work: Work.ID
  public let event: Event
  public let source: Source
  /// When it was saved here. It only tells which is the newest, and is not shown.
  public let changed: Date

  /// - Parameter account: the one at the service, so that two never share a fact.
  public init(
    _ event: Event, _ work: Work.ID, source: Source, account: String? = nil, changed: Date
  ) {
    let origin =
      switch source {
      case .person: "person"
      case .service(let service): "\(service.rawValue) \(account ?? "")"
      }
    id = "\(origin) \(event.name) \(work)"
    self.work = work
    self.event = event
    self.source = source
    self.changed = changed
  }

  func isNewer(than other: Fact) -> Bool { (changed, id) > (other.changed, other.id) }
}
