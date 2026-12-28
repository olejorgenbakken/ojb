import Foundation

/// Where the log is kept on a device. A backup takes `training.json` to iCloud, where Apple does not
/// allow health information, so pain has a file of its own in a folder that is left out.
nonisolated struct LogFiles: Sendable {
  let folder: URL
  private var training: URL { folder.appending(path: "training.json") }
  private var hidden: URL { folder.appending(path: "NotInBackup", directoryHint: .isDirectory) }
  private var pain: URL { hidden.appending(path: "pain.json") }

  /// What can be read, and why the rest could not. A file that cannot be read is kept, so nothing
  /// that was logged is written over.
  func read(at now: Date) -> (log: Log, problem: (any Error)?) {
    try? hideOldUnread()
    var (log, problem): (Log, (any Error)?) = (Log(), nil)
    func decoded<Kept: Decodable>(_ file: URL) -> Kept? {
      guard FileManager.default.fileExists(atPath: file.path) else { return nil }
      do {
        return try JSONDecoder().decode(Kept.self, from: Data(contentsOf: file))
      } catch {
        problem = error
        try? setAside(file, at: now)
        return nil
      }
    }
    log = decoded(training) ?? log
    // A file from before they were apart. It is only written over once the pain is safe.
    let isOld = !log.pains.isEmpty
    if let pains: [Pain] = decoded(pain) { log.merge(Log(pains: pains)) }
    if isOld { try? write(log) }
    return (log, problem)
  }
  func write(_ log: Log) throws {
    try Self.leaveOutOfBackup(hidden)
    try JSONEncoder().encode(log.pains).write(to: pain, options: .atomic)
    var kept = log
    kept.pains = []
    try JSONEncoder().encode(kept).write(to: training, options: .atomic)
  }
  /// It may hold pain, so it is left out of the backup too.
  private func setAside(_ file: URL, at now: Date) throws {
    try Self.leaveOutOfBackup(hidden)
    let name = file.deletingPathExtension().lastPathComponent
    try FileManager.default.moveItem(
      at: file, to: hidden.appending(path: "\(name)-unread-\(now.timeIntervalSince1970).json"))
  }
  /// They were kept beside the log before.
  private func hideOldUnread() throws {
    let old = try FileManager.default.contentsOfDirectory(
      at: folder, includingPropertiesForKeys: nil
    ).filter { $0.lastPathComponent.hasPrefix("training-unread-") }
    if old.isEmpty { return }
    try Self.leaveOutOfBackup(hidden)
    for file in old {
      try FileManager.default.moveItem(
        at: file, to: hidden.appending(path: file.lastPathComponent))
    }
  }

  /// Makes a folder that no backup takes. It is set on the folder, as a file loses it each time it is
  /// written.
  static func leaveOutOfBackup(_ folder: URL) throws {
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    var (url, values) = (folder, URLResourceValues())
    values.isExcludedFromBackup = true
    try url.setResourceValues(values)
  }
}
