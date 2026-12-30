public import Foundation

/// What was shared to the app, on its way from the share sheet to the field in Search. The two are programs of
/// their own, with one folder in common.
public enum Handover {
  /// Takes the place of what waits there, since there is one field.
  public static func put(_ text: String, in folder: URL) throws {
    try Data(text.utf8).write(to: file(in: folder), options: .atomic)
  }

  /// Gives it once. Nothing when nothing was shared, and an empty text when no title was found in it.
  public static func take(from folder: URL) -> String? {
    defer { try? FileManager.default.removeItem(at: file(in: folder)) }
    return try? String(contentsOf: file(in: folder), encoding: .utf8)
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
