public import Foundation

/// What was chosen in the share sheet, on its way to the app. Only the app writes to the store, so that two
/// programs never do it at once.
public struct Handover: Codable, Equatable, Sendable {
  public enum Choice: String, Codable, Sendable { case later, seen }

  public let work: Work
  public let choice: Choice
  /// When it was chosen.
  public let date: Date

  public init(_ choice: Choice, _ work: Work, date: Date) {
    (self.choice, self.work, self.date) = (choice, work, date)
  }

  /// A file for each, so that a new one never touches one that is being read.
  public func put(in folder: URL) throws {
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    try JSONEncoder().encode(self)
      .write(to: folder.appending(path: "\(UUID().uuidString).json"), options: .atomic)
  }

  /// The oldest first. One that cannot be read is left where it is.
  public static func waiting(in folder: URL) -> [(file: URL, handover: Handover)] {
    let files =
      (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil))
      ?? []
    return files.compactMap { file in
      guard let data = try? Data(contentsOf: file),
        let one = try? JSONDecoder().decode(Handover.self, from: data)
      else { return nil }
      return (file, one)
    }
    .sorted { $0.handover.date < $1.handover.date }
  }

  /// If words found in a picture, a text or an article may be sent to Trakt at once. It is a file here, since the
  /// share sheet asks and the settings of the app can take it back. ``deleteAll(in:)`` takes it back too.
  public static func maySearch(in folder: URL) -> Bool {
    FileManager.default.fileExists(atPath: permission(in: folder).path)
  }

  public static func setMaySearch(_ isAllowed: Bool, in folder: URL) throws {
    if isAllowed {
      try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
      try Data().write(to: permission(in: folder))
    } else if maySearch(in: folder) {
      try FileManager.default.removeItem(at: permission(in: folder))
    }
  }

  private static func permission(in folder: URL) -> URL { folder.appending(path: "may-search") }

  public static func deleteAll(in folder: URL) throws {
    guard FileManager.default.fileExists(atPath: folder.path) else { return }
    try FileManager.default.removeItem(at: folder)
  }
}

#if canImport(Darwin)
  extension Handover {
    /// Where the app and the share sheet both can write. Nothing when the app is signed without the group.
    public static var folder: URL? {
      FileManager.default
        .containerURL(forSecurityApplicationGroupIdentifier: "group.ojb.backrow")?
        .appending(path: "Handover")
    }
  }
#endif
