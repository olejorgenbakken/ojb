import Foundation

/// What waits to be sent to the other device. A file is known by its name alone: an update can give
/// the app another folder, and the system can write the same folder in another way. All of it can
/// hold pain, so nothing is left behind.
nonisolated struct Outbox: Sendable {
  let folder: URL
  /// The latest log, until it has arrived.
  private var pending: URL { folder.appending(path: "pending.json") }
  /// What could not be written there.
  private var unkept: Data?
  private var inFlight: String?
  /// Arrived, failed or stopped. The system can list one for a while after, and tell of it again.
  private var over: Set<String> = []

  init(folder: URL) { self.folder = folder }

  mutating func keep(_ log: Data) throws {
    unkept = log
    // What is sent holds pain.
    try LogFiles.leaveOutOfBackup(folder)
    try log.write(to: pending, options: .atomic)
    unkept = nil
  }
  /// A copy to send, or nothing when one is on its way already. `listed` is what the system has.
  mutating func next(listed: [URL]) throws -> URL? {
    // What an earlier version left waiting holds pain too.
    try LogFiles.leaveOutOfBackup(folder)
    if let unkept { try keep(unkept) }
    guard inFlight == nil else { return nil }
    inFlight = listed.map(\.lastPathComponent).first { !over.contains($0) }
    guard inFlight == nil else { return nil }
    deleteSent()
    guard let log = try LogFiles.contents(of: pending) else { return nil }
    let file = folder.appending(path: "\(UUID().uuidString).json")
    try log.write(to: file, options: .atomic)
    inFlight = file.lastPathComponent
    return file
  }
  /// `false` when it was over already. What is logged since it was sent still waits.
  mutating func finish(_ file: URL, arrived: Bool) throws -> Bool {
    let name = file.lastPathComponent
    guard over.insert(name).inserted else { return false }
    if inFlight == name { inFlight = nil }
    let sent = folder.appending(path: name)
    guard sent != pending else { return true }
    defer { try? FileManager.default.removeItem(at: sent) }
    // Sent once more when it is not known what arrived.
    if arrived, let log = try LogFiles.contents(of: sent),
      try log == LogFiles.contents(of: pending)
    {
      try FileManager.default.removeItem(at: pending)
    }
    return true
  }
  mutating func cancel(listed: [URL]) {
    over.formUnion(listed.map(\.lastPathComponent))
    if let inFlight { over.insert(inFlight) }
    (inFlight, unkept) = (nil, nil)
    deleteSent()
  }
  private func deleteSent() {
    let files = try? FileManager.default.contentsOfDirectory(
      at: folder, includingPropertiesForKeys: nil)
    for file in files ?? [] where file.lastPathComponent != pending.lastPathComponent {
      try? FileManager.default.removeItem(at: file)
    }
  }
}
