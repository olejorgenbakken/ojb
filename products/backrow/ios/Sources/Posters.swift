import Media
import UIKit

/// The posters and the pictures of people, in the cache of the device: outside iCloud and the
/// backup, and emptied by the system when it needs the room. They are fetched when they are to be seen.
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
  /// Where they are, when a list or a search has told.
  private var addresses: [String: URL] = [:]
  private var pausedUntil = Date.distantPast
  /// One that is on its way when all are deleted is not saved.
  private var deletions = 0

  /// Without waiting, so that one that has been seen does not blink.
  func known(_ work: Work) -> UIImage? {
    name(of: work).flatMap { memory.object(forKey: $0 as NSString) }
  }

  func known(person number: String) -> UIImage? {
    memory.object(forKey: "person \(number)" as NSString)
  }

  /// - Parameter portraits: where the pictures of people are, by their number. Nothing for those
  ///   without one, so that Trakt is not asked about each of them.
  func remember(_ portraits: [String: URL?]) {
    for (number, url) in portraits {
      let name = "person \(number)"
      addresses[name] = url
      if url == nil { missing.insert(name) } else { missing.remove(name) }
    }
  }

  /// - Parameter isAsking: nothing is asked for the address of the picture when it is false.
  func image(ofPerson number: String, isAsking: Bool = true) async -> UIImage? {
    await image("person \(number)", askedFor: isAsking ? Trakt.details(ofPerson: number) : nil)
  }

  func remember(_ titles: [Trakt.Listed]) {
    for title in titles {
      if let name = name(of: title.work), let url = title.poster { addresses[name] = url }
    }
  }

  func image(for work: Work, isAsking: Bool = true) async -> UIImage? {
    guard let name = name(of: work) else { return nil }
    return await image(name, askedFor: isAsking ? Trakt.details(of: work) : nil)
  }

  /// The wide picture for the page of a title. It is kept as the posters are.
  ///
  /// - Parameter address: nothing to look only among those that are kept.
  func wide(_ work: Work, at address: URL?) async -> UIImage? {
    guard let name = name(of: work).map({ "\($0) wide" }) else { return nil }
    if let address { addresses[name] = address }
    return await image(name, askedFor: nil)
  }

  /// - Parameter askedFor: what to ask for the address, when it is not known.
  private func image(_ name: String, askedFor request: URLRequest?) async -> UIImage? {
    if let known = memory.object(forKey: name as NSString) { return known }
    let before = deletions
    if let image = await Self.read(file(name)) {
      if before == deletions { memory.setObject(image, forKey: name as NSString) }
      return image
    }
    // After the file, since one that is kept can be shown also when Trakt has it no longer.
    guard !missing.contains(name), addresses[name] != nil || request != nil else { return nil }
    // Nothing is fetched for what is only scrolled past, since this ends when the row goes. Trakt
    // is asked less in a hurry than for a picture that it has said where is.
    let wait = addresses[name] == nil ? 300 : 80
    do { try await Task.sleep(for: .milliseconds(wait)) } catch { return nil }
    if let known = memory.object(forKey: name as NSString) { return known }
    if let task = fetching[name] { return await task.value }
    let task = Task { await fetch(name, request) }
    fetching[name] = task
    let image = await task.value
    fetching[name] = nil
    return image
  }

  func deleteAll() throws {
    deletions += 1
    memory.removeAllObjects()
    addresses = [:]
    do {
      try FileManager.default.removeItem(at: folder)
    } catch CocoaError.fileNoSuchFile {
      // It is gone, which is what was asked for.
    }
  }

  private func name(of work: Work) -> String? {
    guard Trakt.details(of: work) != nil else { return nil }
    return work.numbers[.trakt].map { "\(work.kind.rawValue) \($0)" }
  }

  private func file(_ name: String) -> URL { folder.appending(path: name) }

  private func fetch(_ name: String, _ request: URLRequest?) async -> UIImage? {
    let before = deletions
    do {
      guard let url = try await address(name, request) else {
        // Without anything to ask, it is not known if there is one.
        if request != nil { missing.insert(name) }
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
      // The one from a list can be old, and Trakt then has another.
      addresses[name] = nil
      // The grey shape with the title says enough, and it is tried again the next time it is seen.
      return memory.object(forKey: name as NSString)
    }
  }

  private func address(_ name: String, _ request: URLRequest?) async throws -> URL? {
    if let address = addresses[name] { return address }
    guard let request else { return nil }
    return try Trakt.picture(in: await answer(to: request))
  }

  private struct Paused: Error {}

  private func answer(to request: URLRequest) async throws -> Data {
    if pausedUntil > .now { throw Paused() }
    do {
      return try await Web.data(for: request)
    } catch let error as Web.Refused {
      // Trakt lets everybody ask a certain number of times in five minutes.
      if error.status == 429 { pausedUntil = .now + 300 }
      throw error
    }
  }

  @concurrent private static func read(_ file: URL) async -> UIImage? {
    guard let data = try? Data(contentsOf: file) else { return nil }
    return await image(data)
  }

  @concurrent private static func image(_ data: Data) async -> UIImage? {
    await UIImage(data: data)?.byPreparingForDisplay()
  }
}
