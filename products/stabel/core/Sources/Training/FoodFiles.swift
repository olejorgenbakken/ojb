import Foundation

/// Where food is kept on a device. A backup takes `food.json`, so what tells of the body has files of
/// its own in a folder that is left out.
nonisolated struct FoodFiles: Sendable {
  static let own = FoodFiles(folder: .applicationSupportDirectory)
  let folder: URL
  private var food: URL { folder.appending(path: "food.json") }
  private var hidden: URL { folder.appending(path: "NotInBackup", directoryHint: .isDirectory) }
  private var body: URL { hidden.appending(path: "body.json") }
  private var care: URL { hidden.appending(path: "care.json") }
  private var oldCare: URL { folder.appending(path: "care.json") }

  func read(at now: Date) throws -> (
    diary: Diary, problem: (any Error)?, careNeedsAnswer: Bool
  ) {
    // All are opened before anything is moved.
    let (savedFood, savedBody, savedCare, savedOldCare) = try (
      LogFiles.contents(of: food), LogFiles.contents(of: body), LogFiles.contents(of: care),
      LogFiles.contents(of: oldCare)
    )
    let hasUnreadCare = try hasUnreadCare()
    var problem: (any Error)?
    func decoded<Value: Decodable>(_ type: Value.Type, from data: Data?) -> Value? {
      guard let data else { return nil }
      do {
        return try JSONDecoder().decode(type, from: data)
      } catch {
        problem = error
        return nil
      }
    }
    let decodedDiary = decoded(Diary.self, from: savedFood)
    var diary = decodedDiary ?? Diary()
    // A file from before they were apart.
    let isOld = diary.body != Diary()
    let decodedBody = decoded(Diary.self, from: savedBody)
    if let decodedBody { diary.body = decodedBody }
    if hasUnreadCare, savedOldCare != nil {
      try setAside(oldCare, at: now)
    }
    let answerData = savedCare ?? (hasUnreadCare ? nil : savedOldCare)
    var careNeedsAnswer =
      answerData == nil
      && (hasUnreadCare || diary.plan?.course == .lose || diary.plan?.wishes != nil)
    let answerFile = savedCare == nil ? oldCare : care
    var answer: Bool?
    if let answerData {
      do {
        answer = try JSONDecoder().decode(Bool.self, from: answerData)
      } catch {
        problem = error
        try setAside(answerFile, at: now)
        if savedCare != nil, savedOldCare != nil { try setAside(oldCare, at: now) }
        careNeedsAnswer = true
      }
    }
    if let answer {
      diary.needsCare = answer
      if savedCare == nil { try writeCare(answer) }
      if savedOldCare != nil { try FileManager.default.removeItem(at: oldCare) }
    }
    if savedFood != nil, decodedDiary == nil { try setAside(food, at: now) }
    if savedBody != nil, decodedBody == nil { try setAside(body, at: now) }
    try? hideOldUnread()
    if isOld { try? write(diary) }
    return (diary, problem, careNeedsAnswer)
  }

  func write(_ diary: Diary) throws {
    try LogFiles.leaveOutOfBackup(hidden)
    // The body is safe in its own file before it is taken out of an old one.
    var kept = diary.kept
    try JSONEncoder().encode(kept.body).write(to: body, options: .atomic)
    kept.body = Diary()
    try JSONEncoder().encode(kept).write(to: food, options: .atomic)
  }

  func writeCare(_ answer: Bool) throws {
    try LogFiles.leaveOutOfBackup(hidden)
    try JSONEncoder().encode(answer).write(to: care, options: .atomic)
  }
  static let names = ["food", "body", "care"]
  /// Deletes the answer about pregnancy, breastfeeding and eating disorders, and what could not be
  /// read and was kept aside. Nothing else does.
  func removeCareAndUnread() throws {
    for file in [care, oldCare] where FileManager.default.fileExists(atPath: file.path) {
      try FileManager.default.removeItem(at: file)
    }
    try LogFiles.removeUnread(in: [hidden]) { name in Self.names.contains { name.hasPrefix($0) } }
  }

  /// It may hold what a backup may not take.
  private func setAside(_ file: URL, at now: Date) throws {
    let name =
      "\(file.deletingPathExtension().lastPathComponent)-unread-\(now.timeIntervalSince1970)-\(UUID().uuidString).json"
    try LogFiles.leaveOutOfBackup(hidden)
    try FileManager.default.moveItem(at: file, to: hidden.appending(path: name))
  }
  /// They were kept beside the food before.
  private func hideOldUnread() throws {
    let old = try FileManager.default.contentsOfDirectory(
      at: folder, includingPropertiesForKeys: nil
    ).filter { $0.lastPathComponent.hasPrefix("food-unread-") }
    if old.isEmpty { return }
    try LogFiles.leaveOutOfBackup(hidden)
    for file in old {
      try FileManager.default.moveItem(
        at: file, to: hidden.appending(path: file.lastPathComponent))
    }
  }

  private func hasUnreadCare() throws -> Bool {
    let files: [URL]
    do {
      files = try FileManager.default.contentsOfDirectory(
        at: hidden, includingPropertiesForKeys: nil)
    } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
      return false
    }
    return files.contains { $0.lastPathComponent.hasPrefix("care-unread-") }
  }
}
