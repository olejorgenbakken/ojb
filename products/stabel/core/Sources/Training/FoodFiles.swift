import Foundation

nonisolated struct FoodFiles: Sendable {
  static let own = FoodFiles(folder: .applicationSupportDirectory)
  let folder: URL
  private var food: URL { folder.appending(path: "food.json") }
  private var hidden: URL { folder.appending(path: "NotInBackup", directoryHint: .isDirectory) }
  private var care: URL { hidden.appending(path: "care.json") }
  private var oldCare: URL { folder.appending(path: "care.json") }

  func read(at now: Date) throws -> (
    diary: Diary, problem: (any Error)?, careNeedsAnswer: Bool
  ) {
    let (savedFood, savedCare, savedOldCare) = try (
      LogFiles.contents(of: food), LogFiles.contents(of: care), LogFiles.contents(of: oldCare)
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
    if hasUnreadCare, savedOldCare != nil {
      try setAside(oldCare, at: now)
    }
    let answerData = savedCare ?? (hasUnreadCare ? nil : savedOldCare)
    var careNeedsAnswer = answerData == nil && (hasUnreadCare || diary.plan?.course == .lose)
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
    return (diary, problem, careNeedsAnswer)
  }

  func write(_ diary: Diary) throws {
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    try JSONEncoder().encode(diary.kept).write(to: food, options: .atomic)
  }

  func writeCare(_ answer: Bool) throws {
    try LogFiles.leaveOutOfBackup(hidden)
    try JSONEncoder().encode(answer).write(to: care, options: .atomic)
  }

  private func setAside(_ file: URL, at now: Date) throws {
    let name =
      "\(file.deletingPathExtension().lastPathComponent)-unread-\(now.timeIntervalSince1970)-\(UUID().uuidString).json"
    let destination: URL
    if file == care || file == oldCare {
      try LogFiles.leaveOutOfBackup(hidden)
      destination = hidden.appending(path: name)
    } else {
      destination = folder.appending(path: name)
    }
    try FileManager.default.moveItem(at: file, to: destination)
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
