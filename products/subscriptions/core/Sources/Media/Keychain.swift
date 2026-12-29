#if canImport(Security)
  import Foundation
  import Security

  /// Where the token for each service lies: on this device only, and readable after the first unlock.
  public enum Keychain {
    public struct Failure: Error, Equatable {
      public let status: Int32
    }

    public static func token(for service: Service) throws -> Trakt.Token? {
      var query = item(for: service)
      query[kSecReturnData] = true
      var found: CFTypeRef?
      let status = SecItemCopyMatching(query as CFDictionary, &found)
      if status == errSecItemNotFound { return nil }
      guard status == errSecSuccess, let data = found as? Data else {
        throw Failure(status: status)
      }
      return try JSONDecoder().decode(Trakt.Token.self, from: data)
    }

    /// Puts it in place of the one before, in one step.
    public static func save(_ token: Trakt.Token, for service: Service) throws {
      let content: [CFString: Any] = [
        kSecValueData: try JSONEncoder().encode(token),
        kSecAttrAccessible: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
      ]
      var status = SecItemUpdate(
        item(for: service) as CFDictionary, content as CFDictionary)
      if status == errSecItemNotFound {
        status = SecItemAdd(
          item(for: service).merging(content) { $1 } as CFDictionary, nil)
      }
      guard status == errSecSuccess else { throw Failure(status: status) }
    }

    public static func delete(_ service: Service) throws {
      let status = SecItemDelete(item(for: service) as CFDictionary)
      guard status == errSecSuccess || status == errSecItemNotFound else {
        throw Failure(status: status)
      }
    }

    private static func item(for service: Service) -> [CFString: Any] {
      [
        kSecClass: kSecClassGenericPassword,
        kSecAttrService: "token",
        kSecAttrAccount: service.rawValue,
        // The same kind of Keychain on the Mac as on the iPhone.
        kSecUseDataProtectionKeychain: true,
      ]
    }
  }
#endif
