import Media
import UIKit

/// The posters, in the cache of the device: outside iCloud and the backup, and emptied by the
/// system when it needs the room. They are fetched when they are to be seen.
final class Posters {
  private let folder = URL.cachesDirectory.appending(path: "posters")
  private let memory: NSCache<NSString, UIImage> = {
    let cache = NSCache<NSString, UIImage>()
    // Some 150 MB, since each is half a megabyte when it is ready to be shown.
    cache.countLimit = 300
    return cache
  }()
  private var fetching: [String: Task<UIImage?, Never>] = [:]
  /// Those without one, until the next start.
  private var missing: Set<String> = []
  /// Where they are, when a search has told.
  private var addresses: [String: URL] = [:]
  private var pausedUntil = Date.distantPast
  /// One that is on its way when all are deleted is not saved.
  private var deletions = 0

  /// Without waiting, so that one that has been seen does not blink.
  func known(_ work: Work) -> UIImage? {
    name(of: work).flatMap { memory.object(forKey: $0 as NSString) }
  }

  func remember(_ posters: [Work.ID: URL], of works: [Work]) {
    for work in works {
      if let name = name(of: work), let url = posters[work.id] { addresses[name] = url }
    }
  }

  func image(for work: Work) async -> UIImage? {
    if let known = known(work) { return known }
    guard let name = name(of: work), !missing.contains(name) else { return nil }
    let before = deletions
    if let image = await Self.read(file(name)) {
      if before == deletions { memory.setObject(image, forKey: name as NSString) }
      return image
    }
    // Trakt is not asked about what is only scrolled past. This ends when the row goes.
    do { try await Task.sleep(for: .milliseconds(300)) } catch { return nil }
    if let known = known(work) { return known }
    if let task = fetching[name] { return await task.value }
    let task = Task { await fetch(work, name) }
    fetching[name] = task
    let image = await task.value
    fetching[name] = nil
    return image
  }

  func delete(_ works: [Work]) throws {
    deletions += 1
    for name in works.compactMap(name(of:)) {
      memory.removeObject(forKey: name as NSString)
      try remove(file(name))
    }
  }

  func deleteAll() throws {
    deletions += 1
    memory.removeAllObjects()
    addresses = [:]
    try remove(folder)
  }

  private func remove(_ url: URL) throws {
    do {
      try FileManager.default.removeItem(at: url)
    } catch CocoaError.fileNoSuchFile {
      // It is gone, which is what was asked for.
    }
  }

  private func name(of work: Work) -> String? {
    guard Trakt.details(of: work) != nil else { return nil }
    return work.numbers[.trakt].map { "\(work.kind.rawValue) \($0)" }
  }

  private func file(_ name: String) -> URL { folder.appending(path: name) }

  private func fetch(_ work: Work, _ name: String) async -> UIImage? {
    let before = deletions
    do {
      guard let url = try await address(of: work, name) else {
        missing.insert(name)
        return nil
      }
      let data = try await answer(to: URLRequest(url: url))
      guard let image = await Self.image(data) else {
        missing.insert(name)
        return nil
      }
      guard before == deletions else { return image }
      memory.setObject(image, forKey: name as NSString)
      try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
      try data.write(to: file(name), options: .atomic)
      return image
    } catch {
      // The one from a search can be old, and Trakt then has another.
      addresses[name] = nil
      // The grey shape with the title says enough, and it is tried again the next time it is seen.
      return known(work)
    }
  }

  private func address(of work: Work, _ name: String) async throws -> URL? {
    if let address = addresses[name] { return address }
    guard let request = Trakt.details(of: work) else { return nil }
    return try Trakt.poster(in: await answer(to: request))
  }

  private struct Paused: Error {}

  private func answer(to request: URLRequest) async throws -> Data {
    if pausedUntil > .now { throw Paused() }
    let answer = try await Web.ask(request)
    // Trakt lets everybody ask a thousand times in five minutes.
    if answer.status == 429 { pausedUntil = .now + 300 }
    guard answer.status == 200 else { throw Trakt.Access.Failure.refused(status: answer.status) }
    return answer.body
  }

  @concurrent private static func read(_ file: URL) async -> UIImage? {
    guard let data = try? Data(contentsOf: file) else { return nil }
    return await image(data)
  }

  @concurrent private static func image(_ data: Data) async -> UIImage? {
    await UIImage(data: data)?.byPreparingForDisplay()
  }
}
