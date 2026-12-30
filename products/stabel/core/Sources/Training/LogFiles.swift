import Foundation

/// Where the log is kept on a device. A backup takes `training.json` to iCloud, where Apple does not
/// allow health information, so pain has a file of its own in a folder that is left out.
nonisolated struct LogFiles: Sendable {
  static let own = LogFiles(folder: .applicationSupportDirectory)
  let folder: URL
  private var training: URL { folder.appending(path: "training.json") }
  private var hidden: URL { folder.appending(path: "NotInBackup", directoryHint: .isDirectory) }
  private var inbox: URL { hidden.appending(path: "Inbox", directoryHint: .isDirectory) }
  private var pain: URL { hidden.appending(path: "pain.json") }

  /// Throws, and changes nothing, when a file cannot be opened now, such as while the device is locked.
  /// A file that opens but holds something else is kept aside, and `problem` says why.
  func read(at now: Date) throws -> (log: Log, problem: (any Error)?) {
    // Both are opened before anything is moved.
    let (trained, hurt) = (try Self.contents(of: training), try Self.contents(of: pain))
    try? hideOldUnread()
    var (log, problem): (Log, (any Error)?) = (Log(), nil)
    func decoded<Kept: Decodable>(_ data: Data?, from file: URL) throws -> Kept? {
      guard let data else { return nil }
      do {
        return try JSONDecoder().decode(Kept.self, from: data)
      } catch {
        problem = error
        try setAside(file, at: now)
        return nil
      }
    }
    log = try decoded(trained, from: training) ?? log
    // From before pain had its own file, or the position of a removed place was forgotten. It is
    // only written over once the pain is safe.
    let isOld = log.forgetPositions() || !log.pains.isEmpty
    if let pains: [Pain] = try decoded(hurt, from: pain) { log.merge(Log(pains: pains)) }
    log.findBeginnings()
    log.updatePlaces()
    // Kept at once, since a later decision counts less than one from the other device.
    let isDecided = log.findOrigin(at: now)
    log.forget(at: now)
    if isOld || isDecided { try? write(log) }
    return (log, problem)
  }
  /// Nothing when there is no such file. It throws when there is one that cannot be opened now.
  static func contents(of file: URL) throws -> Data? {
    do {
      return try Data(contentsOf: file)
    } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
      return nil
    }
  }

  /// Keeps a log from the other device until it is merged. It is moved without being read.
  func receive(_ file: URL, at now: Date) throws {
    try Self.leaveOutOfBackup(inbox)
    let name = "\(Int(now.timeIntervalSince1970 * 1000))-\(UUID().uuidString).json"
    try FileManager.default.moveItem(at: file, to: inbox.appending(path: name))
  }
  /// Merges what waits, oldest first, and removes it only after `save` has succeeded. What is not a
  /// log is kept aside, and the answer says why.
  @discardableResult func mergeReceived(
    at now: Date, into log: inout Log, save: (Log) throws -> Void
  ) throws -> (any Error)? {
    guard FileManager.default.fileExists(atPath: inbox.path) else { return nil }
    let files = try FileManager.default.contentsOfDirectory(
      at: inbox, includingPropertiesForKeys: nil
    ).sorted { $0.lastPathComponent < $1.lastPathComponent }
    var (merged, done, problem): (Log, [URL], (any Error)?) = (log, [], nil)
    for file in files {
      guard let data = try Self.contents(of: file) else { continue }
      do {
        merged.merge(try JSONDecoder().decode(Log.self, from: data))
        done.append(file)
      } catch {
        problem = error
        try setAside(file, at: now, as: "training")
      }
    }
    if done.isEmpty { return problem }
    merged.findOrigin(at: now)
    merged.forget(at: now)
    try save(merged)
    log = merged
    for file in done { try? FileManager.default.removeItem(at: file) }
    return problem
  }
  func write(_ log: Log) throws {
    try Self.leaveOutOfBackup(hidden)
    try JSONEncoder().encode(log.pains).write(to: pain, options: .atomic)
    var kept = log
    kept.pains = []
    try JSONEncoder().encode(kept).write(to: training, options: .atomic)
  }
  /// It may hold pain, so it is left out of the backup too.
  private func setAside(_ file: URL, at now: Date, as name: String? = nil) throws {
    try Self.leaveOutOfBackup(hidden)
    let name = [name, file.deletingPathExtension().lastPathComponent].compactMap(\.self)
      .joined(separator: "-unread-")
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
  /// Deletes what could not be read and was kept aside. Nothing else does. What came from the other
  /// device had other names before, so it is all that is not food.
  func removeUnread() throws {
    try Self.removeUnread(in: [hidden, inbox]) { name in
      !FoodFiles.names.contains { name.hasPrefix($0) }
    }
  }
  static func removeUnread(in folders: [URL], _ isOne: (String) -> Bool) throws {
    for folder in folders where FileManager.default.fileExists(atPath: folder.path) {
      let files = try FileManager.default.contentsOfDirectory(
        at: folder, includingPropertiesForKeys: nil)
      for file in files
      where file.lastPathComponent.contains("-unread-") && isOne(file.lastPathComponent) {
        try FileManager.default.removeItem(at: file)
      }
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
