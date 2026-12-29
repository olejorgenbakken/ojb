/// Something that suggestions follow, such as a director or a genre.
public struct Lead: Codable, Hashable, Identifiable, Sendable {
  public enum Kind: String, Codable, Sendable {
    /// A series of films, such as those about James Bond.
    case series
    /// One film or series, and what is like it.
    case title
    case director, creator, composer, genre, decade, country
  }

  public var id: String { "\(kind.rawValue) \(number)" }
  public let kind: Kind
  /// The number at Trakt, or what Trakt writes in an address, such as `science-fiction`.
  public let number: String
  public let name: String

  public init(_ kind: Kind, _ number: String, _ name: String) {
    self.kind = kind
    self.number = number
    self.name = name
  }
}

/// A lead, and the titles in the library that it comes from.
public struct Followed: Equatable, Identifiable, Sendable {
  public var id: Lead.ID { lead.id }
  public let lead: Lead
  public var from: [Work.ID]

  public init(lead: Lead, from: [Work.ID]) {
    self.lead = lead
    self.from = from
  }
}

/// What the person has said that suggestions should follow. Only what is changed is here.
public struct Following: Codable, Equatable, Sendable {
  public enum Level: String, CaseIterable, Codable, Sendable {
    case more, normal, less, off

    /// Of five suggestions.
    var most: Int {
      switch self {
      case .more: 3
      case .normal: 2
      case .less: 1
      case .off: 0
      }
    }
  }

  /// Which of the liked titles count.
  public enum Reach: String, CaseIterable, Codable, Sendable { case lately, mixed, whole }
  public enum Fame: String, CaseIterable, Codable, Sendable { case wellKnown, mixed, lesserKnown }

  public struct Change: Codable, Equatable, Sendable {
    public let lead: Lead
    public let level: Level
  }

  public var reach = Reach.mixed
  public var fame = Fame.mixed
  public private(set) var changes: [Change] = []

  public init() {}

  public subscript(lead: Lead) -> Level {
    get { changes.first { $0.lead.id == lead.id }?.level ?? .normal }
    set {
      let change = Change(lead: lead, level: newValue)
      let place = changes.firstIndex { $0.lead.id == lead.id }
      if newValue == .normal {
        if let place { changes.remove(at: place) }
      } else if let place {
        changes[place] = change
      } else {
        changes.append(change)
      }
    }
  }

  public mutating func setAllToNormal() { changes = [] }
}
