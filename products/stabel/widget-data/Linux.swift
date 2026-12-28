#if !canImport(Darwin)
  import Foundation

  nonisolated extension FileManager {
    func containerURL(forSecurityApplicationGroupIdentifier id: String) -> URL? { nil }
  }
#endif
