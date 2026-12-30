import Foundation

/// Copies of the pictures the widgets and the Live Activity show. The extension has none of its own, since
/// there are close to a thousand. They can be read while iPhone is locked, as the Lock Screen needs them.
nonisolated enum WidgetPicture {
  static func muscle(_ name: String) -> String { "muscle-\(name)-near" }

  private static var folder: URL {
    get throws { try WidgetData.folder.appending(path: "pictures", directoryHint: .isDirectory) }
  }

  static func data(_ name: String) -> Data? {
    (try? folder).flatMap { try? Data(contentsOf: $0.appending(path: name)) }
  }

  /// Copies those that are missing, and removes the rest when asked to.
  static func keep(_ pictures: [String: URL], removesOthers: Bool) throws {
    let files = FileManager.default
    var folder = try folder
    try files.createDirectory(at: folder, withIntermediateDirectories: true)
    var values = URLResourceValues()
    values.isExcludedFromBackup = true
    try folder.setResourceValues(values)
    let old = Set(try files.contentsOfDirectory(atPath: folder.path))
    for (name, url) in pictures where !old.contains(name) {
      try Data(contentsOf: url).write(
        to: folder.appending(path: name),
        options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }
    guard removesOthers else { return }
    for name in old where pictures[name] == nil {
      try files.removeItem(at: folder.appending(path: name))
    }
  }
}
