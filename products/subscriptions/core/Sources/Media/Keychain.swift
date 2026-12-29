#if canImport(Security)
  import Foundation
  import Security

  /// The first builds could sign in at Trakt, and kept a token here.
  public enum Keychain {
    public struct Failure: Error, Equatable {
      public let status: Int32
    }

    /// Goes when no device has a build from before 30 December 2026.
    public static func deleteToken() throws {
      let item: [CFString: Any] = [
        kSecClass: kSecClassGenericPassword,
        kSecAttrService: "token",
        kSecAttrAccount: Service.trakt.rawValue,
        kSecUseDataProtectionKeychain: true,
      ]
      let status = SecItemDelete(item as CFDictionary)
      guard status == errSecSuccess || status == errSecItemNotFound else {
        throw Failure(status: status)
      }
    }
  }
#endif
