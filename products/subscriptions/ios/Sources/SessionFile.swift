#if DEBUG && os(macOS)
  import Foundation
  import Supabase

  /// Where a development build on a Mac keeps the session. It is signed without a
  /// certificate, so the keychain takes every build for a new app and asks for the
  /// password. The file is in the app's own container and only the user can read it.
  nonisolated struct SessionFile: AuthStorage {
    private func file(_ key: String) -> URL {
      .applicationSupportDirectory.appending(path: key)
    }

    func load(key: String) throws -> Data? {
      do {
        return try Data(contentsOf: file(key))
      } catch CocoaError.fileReadNoSuchFile {
        return nil
      }
    }

    func save(_ data: Data, key: String) throws {
      let files = FileManager.default
      try files.createDirectory(at: .applicationSupportDirectory, withIntermediateDirectories: true)
      try data.write(to: file(key), options: .atomic)
      try files.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file(key).path)
    }

    func remove(key: String) throws {
      do {
        try FileManager.default.removeItem(at: file(key))
      } catch CocoaError.fileNoSuchFile {
        // Already gone, which is what was asked for.
      }
    }
  }
#endif
