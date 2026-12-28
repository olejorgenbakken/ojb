import Foundation

nonisolated struct WatchRecovery: Codable, Sendable {
  var hidden: Bool
  var restedAt: [Date]?

  func recovering(at date: Date) -> Int? {
    guard !hidden else { return nil }
    return restedAt.map { $0.count { $0 > date } }
  }

  func changes(after date: Date) -> [Date] {
    guard !hidden else { return [] }
    return Set(restedAt ?? []).filter { $0 > date }.sorted()
  }

  private static var file: URL {
    get throws {
      guard let container = FileManager.default.containerURL(
        forSecurityApplicationGroupIdentifier: "group.party.lmfaole.progress")
      else { throw CocoaError(.fileNoSuchFile) }
      return container.appending(path: "watch-recovery", directoryHint: .isDirectory)
        .appending(path: "snapshot.json")
    }
  }

  static func read() throws -> Self {
    try JSONDecoder().decode(Self.self, from: Data(contentsOf: file))
  }

  static func remove() throws {
    do {
      try FileManager.default.removeItem(at: file)
    } catch let error as CocoaError where error.code == .fileNoSuchFile {
      return
    }
  }

  func write() throws {
    let url = try Self.file
    var directory = url.deletingLastPathComponent()
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    var values = URLResourceValues()
    values.isExcludedFromBackup = true
    try directory.setResourceValues(values)
    try JSONEncoder().encode(self).write(
      to: url, options: [.atomic, .completeFileProtectionUnlessOpen])
  }
}
