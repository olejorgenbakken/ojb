public import Foundation

#if canImport(FoundationNetworking)
  public import FoundationNetworking
#endif
#if canImport(CryptoKit)
  import CryptoKit
#endif

extension Trakt {
  /// Lets one device read one account. It lies in the Keychain of that device only.
  public struct Token: Codable, CustomReflectable, CustomStringConvertible, Equatable, Sendable {
    let access: String
    /// Works once. The answer has the next one, which is saved before anything else is asked.
    let refresh: String
    public let ends: Date

    /// The time is counted from the clock here, since Trakt's can be another.
    public init(from answer: Data, now: Date) throws {
      struct Answer: Decodable {
        let accessToken: String, refreshToken: String
        let expiresIn: Double
      }
      let answer = try Trakt.decoder.decode(Answer.self, from: answer)
      access = answer.accessToken
      refresh = answer.refreshToken
      ends = now + answer.expiresIn
    }

    /// So that it never ends up in a log.
    public var description: String { "Token" }
    public var customMirror: Mirror { Mirror(self, children: []) }

    func signing(_ request: URLRequest) -> URLRequest {
      var request = request
      request.setValue("Bearer \(access)", forHTTPHeaderField: "Authorization")
      return request
    }

    /// Asks for the next token.
    public var renewal: URLRequest {
      Trakt.post(
        "token",
        [
          "grant_type": "refresh_token", "refresh_token": refresh, "client_id": Trakt.clientID,
          "redirect_uri": Trakt.returnAddress,
        ])
    }

    /// Ends the access at Trakt.
    public var revocation: URLRequest {
      Trakt.post("revoke", ["token": access, "client_id": Trakt.clientID])
    }
  }

  /// One sign-in, from the address that is opened until Trakt has answered. It has no secret, but a
  /// random text that only this app knows (PKCE). Used once.
  public struct SignIn: Sendable {
    public enum Failure: Error, Equatable {
      /// The person said no at Trakt.
      case declined
      /// Something went wrong at Trakt.
      case failed
      /// The answer belongs to another sign-in, or has no code.
      case notOurs
    }

    let state: String
    let verifier: String

    public init() {
      self.init(state: Self.random(), verifier: Self.random())
    }

    init(state: String, verifier: String) {
      self.state = state
      self.verifier = verifier
    }

    #if canImport(CryptoKit)
      /// The page where the person signs in.
      public var address: URL {
        address(challenge: Self.text(Data(SHA256.hash(data: Data(verifier.utf8)))))
      }
    #endif

    func address(challenge: String) -> URL {
      var address = URLComponents(string: "https://auth.trakt.tv/oauth/authorize")!
      address.queryItems = [
        URLQueryItem(name: "response_type", value: "code"),
        URLQueryItem(name: "client_id", value: Trakt.clientID),
        URLQueryItem(name: "redirect_uri", value: Trakt.returnAddress),
        URLQueryItem(name: "state", value: state),
        URLQueryItem(name: "code_challenge", value: challenge),
        URLQueryItem(name: "code_challenge_method", value: "S256"),
      ]
      return address.url!
    }

    /// Asks for the token, from the address Trakt sent the person back to.
    public func request(from answer: URL) throws(Failure) -> URLRequest {
      let address = URLComponents(url: answer, resolvingAgainstBaseURL: false)
      let ours = URLComponents(string: Trakt.returnAddress)
      guard address?.scheme == ours?.scheme, address?.host == ours?.host else { throw .notOurs }
      let items = address?.queryItems ?? []
      func value(_ name: String) -> String? { items.first { $0.name == name }?.value }
      guard value("state") == state else { throw .notOurs }
      if let error = value("error") { throw error == "access_denied" ? .declined : .failed }
      guard let code = value("code"), !code.isEmpty else { throw .notOurs }
      return Trakt.post(
        "token",
        [
          "grant_type": "authorization_code", "code": code, "code_verifier": verifier,
          "client_id": Trakt.clientID, "redirect_uri": Trakt.returnAddress,
        ])
    }

    private static func random() -> String {
      var generator = SystemRandomNumberGenerator()
      return text(Data((0..<32).map { _ in UInt8.random(in: .min ... .max, using: &generator) }))
    }

    /// Base64 in the form that can stand in an address.
    static func text(_ data: Data) -> String {
      data.base64EncodedString()
        .replacing("+", with: "-").replacing("/", with: "_").replacing("=", with: "")
    }
  }

  fileprivate static func post(_ path: String, _ body: [String: String]) -> URLRequest {
    var request = URLRequest(url: URL(string: "https://auth.trakt.tv/oauth/\(path)")!)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    // Text to text can always be written as JSON.
    request.httpBody = try! JSONEncoder().encode(body)
    return request
  }
}
