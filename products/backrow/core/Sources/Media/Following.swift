/// Something that suggestions follow, such as a director or a genre.
public struct Lead: Codable, Hashable, Identifiable, Sendable {
  public enum Kind: String, Codable, Sendable {
    /// A series of films, such as those about James Bond.
    case series
    /// One film or series, and what is like it.
    case title
    case director, creator, writer, cinematographer, composer, actor
    /// Somebody who is found by name, with all they worked on.
    case person
    case studio
    /// What Trakt calls a network: where a series was first shown.
    case channel
    case genre, subgenre, decade, country
    /// The one it was made in, and not all that are spoken.
    case language
    /// Where it is set.
    case place
    /// What it is about.
    case subject
    /// What it is based on.
    case source
    case award
    /// When it is set.
    case period
  }

  public var id: String { "\(kind.rawValue) \(number)" }
  public let kind: Kind
  /// The number at Trakt, or what Trakt writes in an address, such as `science-fiction`. For
  /// a channel, and for what comes from Wikidata, it is the name.
  public let number: String
  public let name: String

  public init(_ kind: Kind, _ number: String, _ name: String) {
    self.kind = kind
    self.number = number
    self.name = name
  }

  public init(decade year: Int) {
    self.init(.decade, String(year / 10 * 10), "\(year / 10 * 10)s")
  }

  public static let people: Set<Kind> = [
    .director, .creator, .writer, .cinematographer, .composer, .actor, .person,
  ]

  public var isPerson: Bool { Self.people.contains(kind) }

  /// Nothing that comes with a title says it. The list of the lead must be asked for.
  var isOnlyInList: Bool { isPerson || kind == .series || kind == .studio }

  /// The same for all that one person does, so that a thumb is about the person.
  public var key: String { isPerson ? "person \(number)" : id }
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

public enum Thumb: String, Codable, Sendable { case up, down }

/// What the person has said that suggestions should follow. Only what is changed is here.
public struct Following: Codable, Equatable, Sendable {
  /// Which of the liked titles count.
  public enum Reach: String, CaseIterable, Codable, Sendable { case lately, mixed, whole }
  public enum Fame: String, CaseIterable, Codable, Sendable { case wellKnown, mixed, lesserKnown }

  public struct Change: Codable, Equatable, Identifiable, Sendable {
    public var id: String { lead.key }
    public let lead: Lead
    public let thumb: Thumb
  }

  public var reach = Reach.mixed
  public var fame = Fame.mixed
  /// The last changed first.
  public private(set) var changes: [Change] = []

  public init() {}

  public subscript(lead: Lead) -> Thumb? {
    get { changes.first { $0.id == lead.key }?.thumb }
    set {
      changes.removeAll { $0.id == lead.key }
      if let newValue { changes.insert(Change(lead: lead, thumb: newValue), at: 0) }
    }
  }

  private enum CodingKeys: CodingKey { case reach, fame, changes }

  /// Build 202612291408 had four levels and not a thumb.
  public init(from decoder: any Decoder) throws {
    struct Line: Decodable {
      let lead: Lead
      let thumb: Thumb?
      let level: String?
    }
    let parts = try decoder.container(keyedBy: CodingKeys.self)
    reach = try parts.decode(Reach.self, forKey: .reach)
    fame = try parts.decode(Fame.self, forKey: .fame)
    // One who did two things had a level for each. The last changed counts.
    var keys = Set<String>()
    changes = try parts.decode([Line].self, forKey: .changes).map {
      Change(lead: $0.lead, thumb: $0.thumb ?? ($0.level == "more" ? .up : .down))
    }.filter { keys.insert($0.id).inserted }
  }
}
