import SwiftUI

/// What was done in the app, for the page Changes. It holds pain, food and weight, so it is in the
/// folder that no backup takes.
@Observable final class Journal {
  static let shared = Journal()
  private(set) var deeds = Deeds()
  private(set) var problem: String?
  /// What was kept at the last save, to see what the next one changes.
  @ObservationIgnored private var log: Log?
  @ObservationIgnored private var diary: Diary?
  @ObservationIgnored private var isRead = false
  /// The one that is being taken back now.
  @ObservationIgnored private var turning: UUID?
  /// What was there before `forget`, until what it lists is deleted.
  @ObservationIgnored private var forgotten: Deeds?
  private static let folder = URL.applicationSupportDirectory.appending(
    path: "NotInBackup", directoryHint: .isDirectory)
  private static let file = folder.appending(path: "journal.json")

  func note(_ new: Log) {
    guard read() else { return }
    let before = deeds
    if let log {
      if let turning {
        deeds.turn(turning, Deed.turns(from: log, to: new, isTurned: true))
        self.turning = nil
      } else {
        deeds.note(from: log, to: new, at: .now)
      }
    } else {
      deeds.begin(with: new, at: .now)
      deeds.tidy(at: .now)
    }
    log = new
    if deeds != before { write() }
  }
  /// `isRead` is when it came from Health, and was not done here.
  func note(_ new: Diary, isRead: Bool = false) {
    guard read() else { return }
    let before = deeds
    if let diary {
      if isRead {
        // Only what is done after it is compared.
      } else if let turning {
        deeds.turn(turning, Deed.turns(from: diary, to: new))
        self.turning = nil
      } else {
        deeds.note(from: diary, to: new, at: .now)
      }
    } else {
      deeds.begin(with: new, at: .now)
    }
    diary = new
    if deeds != before { write() }
  }
  func canUndo(_ deed: Deed) -> Bool {
    deed.isFood
      ? Kitchen.shared.canUndo(deed) : Store.shared.log.canUndo(deed, at: .now)
  }
  func undo(_ deed: Deed) {
    turning = deed.id
    defer { turning = nil }
    // In an example nothing is saved, so it is noted here.
    if deed.isFood {
      Kitchen.shared.undo(deed)
      note(Kitchen.shared.diary)
    } else {
      Store.shared.undo(deed)
      note(Store.shared.log)
    }
  }
  /// Forgets all of it before it is deleted where it was logged, so that nothing here can bring it
  /// back. Says if it was saved.
  func forget(food: Bool) -> Bool {
    guard read() else { return false }
    let before = deeds
    deeds.forget(food: food)
    guard write() else {
      deeds = before
      return false
    }
    // What is deleted next is not something that was done.
    if food { diary = nil } else { log = nil }
    forgotten = before
    return true
  }
  /// Nothing was deleted after all, so it is listed again.
  func remember(_ log: Log? = nil, _ diary: Diary? = nil) {
    guard let old = forgotten else { return }
    (deeds, forgotten) = (old, nil)
    if let log { self.log = log }
    if let diary { self.diary = diary }
    write()
  }

  /// Nothing is written before what is there has been read. One that holds something else is begun
  /// again, as everything in it is kept elsewhere too.
  private func read() -> Bool {
    if isRead || Self.isPretending { return true }
    do {
      if let data = try LogFiles.contents(of: Self.file) {
        deeds = (try? JSONDecoder().decode(Deeds.self, from: data)) ?? Deeds()
      }
      isRead = true
    } catch {
      return false
    }
    return true
  }
  @discardableResult private func write() -> Bool {
    guard !Self.isPretending else { return true }
    do {
      try LogFiles.leaveOutOfBackup(Self.folder)
      try JSONEncoder().encode(deeds).write(to: Self.file, options: .atomic)
      problem = nil
      return true
    } catch {
      problem = "Changes was not saved. \(error.localizedDescription)"
      return false
    }
  }
  private static var isPretending: Bool {
    #if DEBUG
      ["example", "new"].contains { UserDefaults.standard.bool(forKey: $0) }
    #else
      false
    #endif
  }
}
extension Deed {
  var isFood: Bool { turns.first?.isFood == true }
}
