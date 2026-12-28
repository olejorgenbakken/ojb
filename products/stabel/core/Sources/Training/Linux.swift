#if !canImport(Darwin)
  import Foundation
  nonisolated extension URL {
    static var applicationSupportDirectory: URL {
      FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
    }
  }
  nonisolated extension FileManager {
    func containerURL(forSecurityApplicationGroupIdentifier id: String) -> URL? { nil }
  }
#endif
