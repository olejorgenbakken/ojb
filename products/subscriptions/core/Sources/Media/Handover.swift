public import Foundation

/// What was shared to the app, on its way from the share sheet to Search. The two are programs of
/// their own, with one folder in common.
public enum Handover: Codable, Equatable, Sendable {
  /// The address of one title, or words to read before they are searched for.
  case field(String)
  /// "the link from example.com", "the picture" or "the text".
  case noTitle(in: String)

  /// Takes the place of what waits there, since there is one field.
  public func put(in folder: URL) throws {
    try JSONEncoder().encode(self).write(to: Self.file(in: folder), options: .atomic)
  }

  /// Gives it once. Nothing when nothing was shared, or when it cannot be read.
  public static func take(from folder: URL) -> Handover? {
    defer { try? FileManager.default.removeItem(at: file(in: folder)) }
    return (try? Data(contentsOf: file(in: folder)))
      .flatMap { try? JSONDecoder().decode(Handover.self, from: $0) }
  }

  private static func file(in folder: URL) -> URL { folder.appending(path: "shared") }

  #if canImport(Darwin)
    /// Nothing when the app is signed without the group.
    public static var folder: URL? {
      FileManager.default.containerURL(
        forSecurityApplicationGroupIdentifier: "group.ojb.backrow")
    }
  #endif
}
