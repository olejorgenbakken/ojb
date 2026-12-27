import SwiftUI
import WatchConnectivity

/// What the phone and the watch tell each other. Each value has a name, and only the newest is kept.
/// It arrives also when the other app is closed, the next time that one opens.
@MainActor final class Pair: NSObject {
  static let shared = Pair()
  private var sending: [String: Data] = [:]
  private var hearing: [String: (Data) -> Void] = [:]

  /// Called once, after `hear`.
  func open() {
    guard WCSession.isSupported() else { return }
    WCSession.default.delegate = self
    WCSession.default.activate()
  }
  func send(_ value: some Encodable, as name: String) {
    sending[name] = try? JSONEncoder().encode(value)
    flush()
  }
  func hear<Value: Decodable>(_ name: String, _ act: @escaping (Value) -> Void) {
    hearing[name] = { data in
      if let value = try? JSONDecoder().decode(Value.self, from: data) { act(value) }
    }
    take(WCSession.default.receivedApplicationContext.compactMapValues { $0 as? Data })
  }

  /// What cannot be sent now, such as when the watch does not have the app, goes the next time.
  private func flush() {
    let session = WCSession.default
    guard session.activationState == .activated, !sending.isEmpty else { return }
    var all = session.applicationContext.merging(sending) { $1 }
    // The same content twice is not delivered, which an app that was installed again needs.
    all["sent"] = Date.now
    try? session.updateApplicationContext(all)
  }
  private func take(_ values: [String: Data]) {
    for (name, data) in values { hearing[name]?(data) }
  }
}

extension Pair: WCSessionDelegate {
  nonisolated func session(
    _ session: WCSession, activationDidCompleteWith state: WCSessionActivationState,
    error: (any Error)?
  ) {
    let values = session.receivedApplicationContext.compactMapValues { $0 as? Data }
    Task { @MainActor in
      take(values)
      flush()
    }
  }
  nonisolated func session(
    _ session: WCSession, didReceiveApplicationContext context: [String: Any]
  ) {
    let values = context.compactMapValues { $0 as? Data }
    Task { @MainActor in take(values) }
  }
  #if os(iOS)
    nonisolated func sessionWatchStateDidChange(_ session: WCSession) {
      Task { @MainActor in flush() }
    }
    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}
    /// Another watch is worn now.
    nonisolated func sessionDidDeactivate(_ session: WCSession) { session.activate() }
  #endif
}

extension Shown {
  private struct Told: Codable {
    var off: [String], chosen: Date
  }
  /// Phone and watch follow each other from here on.
  static func connect() {
    Pair.shared.hear("shown") { (told: Told) in
      guard told.chosen > chosen ?? .distantPast else { return }
      withAnimation { for one in allCases { one.set(!told.off.contains(one.rawValue)) } }
      chosen = told.chosen
    }
    onChoice = {
      guard let chosen else { return }
      Pair.shared.send(Told(off: off.map(\.rawValue), chosen: chosen), as: "shown")
    }
    onChoice()
    Pair.shared.open()
  }
}
