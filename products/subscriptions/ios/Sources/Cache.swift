import Foundation

/// The last answer to every question, so a screen has something to show before
/// the database has answered, and without a connection. Gone after sign-out.
nonisolated enum Cache {
  private static let folder = URL.cachesDirectory.appending(path: "answers")

  /// Pictures are kept as long as their addresses allow.
  static func keepPictures() {
    URLCache.shared = URLCache(memoryCapacity: 64_000_000, diskCapacity: 512_000_000)
  }

  private static func file(_ key: String) -> URL {
    folder.appending(
      path: key.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? key)
  }

  static func answer(to key: String) -> (body: Data, date: Date)? {
    let file = file(key)
    guard let body = try? Data(contentsOf: file),
      let date = try? file.resourceValues(forKeys: [.contentModificationDateKey])
        .contentModificationDate
    else { return nil }
    return (body, date)
  }

  /// A full disk only means that the next start waits for the database.
  static func keep(_ body: Data, for key: String) {
    try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    // Unreadable while the phone is locked.
    try? body.write(to: file(key), options: [.atomic, .completeFileProtection])
  }

  static func clear() {
    try? FileManager.default.removeItem(at: folder)
    URLCache.shared.removeAllCachedResponses()
  }
}
