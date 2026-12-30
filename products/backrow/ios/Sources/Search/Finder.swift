import CoreML
import CryptoKit
import Foundation
import Media
import Observation

/// Finds films and series from a description, on the device. The files are fetched once, when the person
/// asks for them, and are the same for everybody.
@Observable final class Finder {
  enum State {
    /// Not known before the disk has been looked at.
    case unknown
    case missing
    case fetching(Progress)
    case ready(StoryReader)
  }

  private(set) var state = State.unknown
  @ObservationIgnored private var fetching: Task<StoryReader, any Error>?

  /// Made by the scripts in `products/subscriptions/open-data`, and in a release at GitHub. The files of
  /// one release belong together, and a new one gets a new name and new sums here.
  private nonisolated static let release = "stories-1"
  private nonisolated static let files: [(name: String, size: Int64, sum: String, place: String)] =
    [
      (
        "stories.bin", 10_767_545,
        "8eac557329d5b4d69903b781d9e230703ba7af65566b8e2aefe52ea803a8a70f", "stories.bin"
      ),
      (
        "weight.bin", 33_440_256,
        "a669744b88da9760c05ac62aeb3b6747253f7797aac0382275c928ef22b4f721",
        "Meaning.mlpackage/Data/com.apple.CoreML/weights/weight.bin"
      ),
      (
        "model.mlmodel", 289_083,
        "3e8b34fd63c8d2276bbe766fcbd61ee3027a23e5507f3e9b95a314b50efa95aa",
        "Meaning.mlpackage/Data/com.apple.CoreML/model.mlmodel"
      ),
      (
        "Manifest.json", 617, "7900e4773e1193c185fe55c0f2c2df4ce2f1947613abba1dac90ef1f1d6b8803",
        "Meaning.mlpackage/Manifest.json"
      ),
    ]
  static let size = files.reduce(0) { $0 + $1.size }

  struct Changed: LocalizedError {
    var errorDescription: String? { "The files are not the ones that were expected." }
  }

  private nonisolated static let all = URL.applicationSupportDirectory.appending(path: "Finder")
  private nonisolated static let folder = all.appending(path: release)

  func open() async {
    guard case .unknown = state else { return }
    let reader = await Self.read()
    if case .unknown = state { state = reader.map(State.ready) ?? .missing }
  }

  func fetch() async throws {
    guard case .missing = state else { return }
    let progress = Progress(totalUnitCount: Self.size)
    progress.kind = .file
    state = .fetching(progress)
    let work = Task {
      try await Self.fetch(progress)
      guard let reader = await Self.read() else { throw Changed() }
      return reader
    }
    fetching = work
    let result = await work.result
    // When it was deleted meanwhile, `delete` says what is there now.
    guard fetching == work else { throw CancellationError() }
    fetching = nil
    state = (try? result.get()).map(State.ready) ?? .missing
    _ = try result.get()
  }

  func delete() async throws {
    let work = fetching
    fetching = nil
    work?.cancel()
    // It can be past the last place where it stops, and would put the files back.
    _ = await work?.result
    state = .unknown
    if FileManager.default.fileExists(atPath: Self.all.path) {
      try FileManager.default.removeItem(at: Self.all)
    }
    state = .missing
  }

  @concurrent private static func read() async -> StoryReader? {
    try? StoryReader(
      stories: folder.appending(path: "stories.bin"),
      model: folder.appending(path: "Meaning.mlmodelc"))
  }

  /// Everything is put in place at once, so that half of it is never read.
  @concurrent private static func fetch(_ progress: Progress) async throws {
    let manager = FileManager.default
    let new = manager.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? manager.removeItem(at: new) }
    for file in files {
      let place = new.appending(path: file.place)
      try manager.createDirectory(
        at: place.deletingLastPathComponent(), withIntermediateDirectories: true)
      let address =
        "https://github.com/olejorgenbakken/ojb/releases/download/\(release)/\(file.name)"
      try await Web.download(URL(string: address)!, to: place, progress, size: file.size)
      let sum = SHA256.hash(data: try Data(contentsOf: place, options: .mappedIfSafe))
      guard sum.map({ String(format: "%02x", $0) }).joined() == file.sum else { throw Changed() }
    }
    let package = new.appending(path: "Meaning.mlpackage")
    let model = try await MLModel.compileModel(at: package)
    try manager.removeItem(at: package)
    try manager.moveItem(at: model, to: new.appending(path: "Meaning.mlmodelc"))
    // "Delete everything" can have been chosen meanwhile.
    try Task.checkCancellation()
    // One from an older version of the app is not needed.
    if manager.fileExists(atPath: all.path) { try manager.removeItem(at: all) }
    try manager.createDirectory(at: all, withIntermediateDirectories: true)
    // They can be fetched again, so they are not in the backup.
    var kept = all
    var values = URLResourceValues()
    values.isExcludedFromBackup = true
    try kept.setResourceValues(values)
    try manager.moveItem(at: new, to: folder)
  }
}
