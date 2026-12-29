public import Foundation

/// One thing that happened, from one source. Facts are never joined when they are saved, so a wrong
/// match can be undone.
public struct Fact: Codable, Hashable, Identifiable, Sendable {
  /// Each has its own unit, so that they cannot be added together.
  public enum Event: Codable, Hashable, Sendable {
    /// `again` when the person added one more on the same day on purpose.
    case watched(again: Bool = false)
    case played(minutes: Int?)
    case heard(times: Int)
    case rated(outOfTen: Double)
    case wanted
    /// What the person said of a title, also one they have not seen. Not a rating.
    case answered(Answer)
    /// An opinion from before the quick answers, kept as it was written.
    case judged(Verdict, reason: String?)
  }

  public enum Verdict: String, Codable, Sendable {
    case favorite, liked, neutral, disliked
    case notRecommended = "do_not_recommend"
  }

  /// The answer itself, and not what it counts for in the profile.
  public enum Answer: String, Codable, Sendable {
    case like, dislike
    /// No opinion, not seen or neutral.
    case pass
  }

  public enum Source: Codable, Hashable, Sendable {
    case person
    case service(Service)
  }

  /// The same on every device: made from the source and its own number, or random when a person
  /// added it. The name of the record in iCloud is not encrypted, so it is made from this with a
  /// key, and is never this itself.
  public let id: String
  public let work: Work.ID
  public var event: Event
  /// Nothing when the source does not know when. Trakt then says 1970.
  public var day: Day?
  /// Only when the source has it.
  public var time: Date?
  public let source: Source
  public let added: Date

  public init(
    id: String, work: Work.ID, event: Event, day: Day?, time: Date? = nil, source: Source,
    added: Date
  ) {
    self.id = id
    self.work = work
    self.event = event
    self.day = day
    self.time = time
    self.source = source
    self.added = added
  }
}

/// A day where the person was, without a time or a time zone.
public struct Day: Codable, Comparable, Hashable, Sendable {
  public let year: Int, month: Int, day: Int

  public init(year: Int, month: Int, day: Int) {
    self.year = year
    self.month = month
    self.day = day
  }

  public init(_ date: Date, in calendar: Calendar) {
    let parts = calendar.dateComponents([.year, .month, .day], from: date)
    self.init(year: parts.year ?? 0, month: parts.month ?? 0, day: parts.day ?? 0)
  }

  public static func < (one: Day, other: Day) -> Bool {
    (one.year, one.month, one.day) < (other.year, other.month, other.day)
  }
}
