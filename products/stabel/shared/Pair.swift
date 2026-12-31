import SwiftUI
import WatchConnectivity
import os

#if os(watchOS)
  import Synchronization
  private nonisolated let receivingTraining = Mutex(0)
#endif

/// What the phone and the watch tell each other. Each value has a name, and only the newest is kept.
/// It arrives also when the other app is closed, the next time that one opens.
@MainActor final class Pair: NSObject {
  static let shared = Pair()
  static var isPretending: Bool {
    #if DEBUG
      UserDefaults.standard.bool(forKey: "example") || UserDefaults.standard.bool(forKey: "new")
    #else
      false
    #endif
  }
  private var sending: [String: Data] = [:]
  private var hearing: [String: (Data) -> Void] = [:]
  private var answering: [String: (Data) -> Data?] = [:]
  private var opened: Date?
  private var onTraining: (() -> Void)?
  private var outbox = Outbox(
    folder: .applicationSupportDirectory.appending(
      path: "TrainingTransfer", directoryHint: .isDirectory))
  /// The latest session, until the other app has answered that it came.
  private var untold: Data?
  private var isRetelling = false
  private(set) var trainingError: String?
  /// How many times in a row the file did not get there.
  private var failures = 0
  private var retrying: Task<Void, Never>?
  /// Nothing when what was wrong is over.
  var onTrainingError: ((String?) -> Void)? {
    didSet {
      if let trainingError { onTrainingError?(trainingError) }
    }
  }

  private let trainingKind = "training-log"
  private let trainingKey = "kind"

  func sendTraining(_ log: Log) {
    guard !Self.isPretending else { return }
    untold = try? JSONEncoder().encode(log.latest)
    tellLatest()
    do {
      try outbox.keep(JSONEncoder().encode(log))
      retryTraining()
    } catch {
      trainingFailed("Training snapshot write failed: \(error)")
    }
  }

  /// The other app has it at once when it can be reached. A file can take minutes. It is what counts,
  /// and is sent again when it fails, so an error here is no loss.
  private func tellLatest() {
    guard !Self.isPretending, WCSession.isSupported() else { return }
    let session = WCSession.default
    guard session.activationState == .activated, session.isReachable, let data = untold else {
      return
    }
    session.sendMessage(["name": "latest", "data": data]) { @Sendable _ in
      Task { @MainActor in if self.untold == data { self.untold = nil } }
    } errorHandler: { @Sendable error in
      Logger(subsystem: "ojb.stabel", category: "pair")
        .error("The latest session was not told: \(error.localizedDescription, privacy: .public)")
      // Still in reach, nothing else would send it again before the next change.
      Task { @MainActor in
        guard !self.isRetelling else { return }
        self.isRetelling = true
        try? await Task.sleep(for: .seconds(5))
        self.isRetelling = false
        self.tellLatest()
      }
    }
  }

  /// Called when a log has been put in the inbox. One that came earlier is there already.
  func hearTraining(_ act: @escaping () -> Void) { onTraining = act }

  /// Retries the latest snapshot after activation or a transfer failure.
  func retryTraining() {
    guard !Self.isPretending else { return }
    guard WCSession.isSupported() else { return }
    let session = WCSession.default
    guard session.activationState == .activated else { return }
    #if os(iOS)
      // It waits until there is a watch with the app.
      guard session.isPaired, session.isWatchAppInstalled else { return }
    #endif
    do {
      if let file = try outbox.next(listed: trainingTransfers.map(\.file.fileURL)) {
        session.transferFile(file, metadata: [trainingKey: trainingKind])
      }
    } catch {
      trainingFailed("Training transfer preparation failed: \(error)")
    }
  }
  private var trainingTransfers: [WCSessionFileTransfer] {
    WCSession.default.outstandingFileTransfers.filter {
      $0.file.metadata?[trainingKey] as? String == trainingKind
    }
  }

  /// Sooner the first times, and then every five minutes while the app runs.
  private func retryLater() {
    retrying?.cancel()
    let wait = min(300, 5 * pow(4, Double(failures - 1)))
    retrying = Task {
      try? await Task.sleep(for: .seconds(wait))
      guard !Task.isCancelled else { return }
      guard WCSession.isSupported() else { return }
      if WCSession.default.activationState == .activated { retryTraining() } else { open() }
    }
  }

  /// The cause is only in the log of the system, since it can hold a path. One that fails now and
  /// then gets there by itself, so only what lasts is told.
  private func trainingFailed(_ cause: String) {
    Logger(subsystem: "ojb.stabel", category: "pair").error("\(cause)")
    failures += 1
    if failures >= 3 {
      reportTrainingError("Training has not synced. It is tried again by itself.")
    }
    retryLater()
  }
  private func reportTrainingError(_ message: String?) {
    trainingError = message
    onTrainingError?(message)
  }

  /// What waits to be sent is not sent, and the file is deleted. Called before the next one is saved,
  /// so that it goes at once in place of these.
  func cancelTraining() {
    guard !Self.isPretending, WCSession.isSupported() else { return }
    let transfers = trainingTransfers
    // Before they are cancelled, and here, since the system may never tell that they were.
    outbox.cancel(listed: transfers.map(\.file.fileURL))
    for transfer in transfers { transfer.cancel() }
  }
  private func finishTraining(_ file: URL, error: String?) {
    do {
      guard try outbox.finish(file, arrived: error == nil) else { return }
    } catch {
      trainingFailed("Training transfer completion failed: \(error)")
      return
    }
    if let error {
      trainingFailed("Training transfer failed: \(error)")
    } else {
      failures = 0
      reportTrainingError(nil)
      retryTraining()
    }
  }

  /// Called once, after `hear`.
  func open() {
    guard !Self.isPretending, WCSession.isSupported() else { return }
    opened = .now
    WCSession.default.delegate = self
    WCSession.default.activate()
  }
  #if os(watchOS)
    func settleTraining() async {
      guard !Self.isPretending, WCSession.isSupported() else { return }
      let session = WCSession.default
      var quiet = 0
      while quiet < 2, !Task.isCancelled {
        let settled =
          session.activationState == .activated && !session.hasContentPending
          && receivingTraining.withLock { $0 == 0 }
        quiet = settled ? quiet + 1 : 0
        if quiet < 2 { try? await Task.sleep(for: .milliseconds(100)) }
      }
      guard !Task.isCancelled else { return }
      Store.shared.read()
      if !Store.shared.isUnread {
        Store.shared.publishRecovery()
        Store.shared.publishTraining()
      }
    }
  #endif
  func send(_ value: some Encodable, as name: String) {
    guard !Self.isPretending else { return }
    sending[name] = try? JSONEncoder().encode(value)
    flush()
  }
  func hear<Value: Decodable>(_ name: String, _ act: @escaping (Value) -> Void) {
    guard !Self.isPretending else { return }
    hearing[name] = { data in
      if let value = try? JSONDecoder().decode(Value.self, from: data) { act(value) }
    }
    take(WCSession.default.receivedApplicationContext.compactMapValues { $0 as? Data })
  }

  func answer<Question: Decodable, Answer: Encodable>(
    _ name: String, _ act: @escaping (Question) -> Answer?
  ) {
    answering[name] = { data in
      guard let question = try? JSONDecoder().decode(Question.self, from: data) else { return nil }
      return act(question).flatMap { try? JSONEncoder().encode($0) }
    }
  }
  #if os(iOS)
    enum Watch { case none, away, near }
    /// Near means that its app is running. It takes a moment to know after this app has started.
    func watch() async -> Watch {
      guard !Self.isPretending, WCSession.isSupported() else { return .none }
      if opened == nil { open() }
      let session = WCSession.default
      while true {
        if session.activationState == .activated {
          if session.isReachable { return .near }
          if !session.isPaired || !session.isWatchAppInstalled { return .none }
        }
        guard let opened, Date.now < opened + 1.5,
          (try? await Task.sleep(for: .milliseconds(50))) != nil
        else { return .away }
      }
    }
  #endif
  /// Nothing when there is no answer within 3 seconds.
  func ask<Question: Encodable, Answer: Decodable & Sendable>(
    _ question: Question, as name: String
  ) async -> Answer? {
    guard let data = try? JSONEncoder().encode(question) else { return nil }
    let (answers, first) = AsyncStream.makeStream(of: Data?.self)
    WCSession.default.sendMessage(["name": name, "data": data]) { @Sendable in
      first.yield($0["data"] as? Data)
    } errorHandler: { @Sendable _ in
      first.yield(nil)
    }
    let wait = Task {
      try await Task.sleep(for: .seconds(3))
      first.yield(nil)
    }
    defer { wait.cancel() }
    for await answer in answers {
      return answer.flatMap { try? JSONDecoder().decode(Answer.self, from: $0) }
    }
    return nil
  }

  /// What cannot be sent now, such as when the watch does not have the app, goes the next time.
  private func flush() {
    guard !Self.isPretending else { return }
    let session = WCSession.default
    guard session.activationState == .activated, !sending.isEmpty else { return }
    var all = session.applicationContext.merging(sending) { $1 }
    // The same content twice is not delivered, which an app that was installed again needs.
    all["sent"] = Date.now
    try? session.updateApplicationContext(all)
  }
  private func take(_ values: [String: Data]) {
    guard !Self.isPretending else { return }
    for (name, data) in values { hearing[name]?(data) }
  }
}

extension Pair: WCSessionDelegate {
  nonisolated func session(
    _ session: WCSession, activationDidCompleteWith state: WCSessionActivationState,
    error: (any Error)?
  ) {
    let values = session.receivedApplicationContext.compactMapValues { $0 as? Data }
    let activationError = error.map { String(describing: $0) }
    Task { @MainActor in
      if let activationError {
        trainingFailed("WatchConnectivity activation failed: \(activationError)")
      } else {
        reportTrainingError(nil)
      }
      take(values)
      flush()
      tellLatest()
      retryTraining()
    }
  }
  /// What was logged out of reach is told as soon as the other app is there.
  nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
    Task { @MainActor in
      tellLatest()
      retryTraining()
    }
  }
  nonisolated func session(
    _ session: WCSession, didReceiveApplicationContext context: [String: Any]
  ) {
    let values = context.compactMapValues { $0 as? Data }
    Task { @MainActor in take(values) }
  }
  nonisolated func session(
    _ session: WCSession, didReceiveMessage message: [String: Any],
    replyHandler: @escaping ([String: Any]) -> Void
  ) {
    let (name, data) = (message["name"] as? String, message["data"] as? Data)
    // It can be called from any thread, and is called once.
    nonisolated(unsafe) let reply = replyHandler
    Task { @MainActor in
      let answer = name.flatMap { answering[$0] }.flatMap { act in data.flatMap(act) }
      reply(answer.map { ["data": $0] } ?? [:])
    }
  }
  nonisolated func session(_ session: WCSession, didReceive file: WCSessionFile) {
    guard file.metadata?["kind"] as? String == "training-log" else { return }
    #if os(watchOS)
      receivingTraining.withLock { $0 += 1 }
      defer { receivingTraining.withLock { $0 -= 1 } }
    #endif
    // The file is gone when this returns, so it is moved here. It is read when the log can be.
    do {
      try LogFiles.own.receive(file.fileURL, at: .now)
      Task { @MainActor in onTraining?() }
    } catch {
      Logger(subsystem: "ojb.stabel", category: "pair")
        .error("Training snapshot was not kept: \(String(describing: error))")
      // The other device takes it as arrived, so nothing sends it again before the next change there.
      Task { @MainActor in
        reportTrainingError("Training from the other device was not saved.")
      }
    }
  }
  nonisolated func session(
    _ session: WCSession, didFinish fileTransfer: WCSessionFileTransfer, error: (any Error)?
  ) {
    guard fileTransfer.file.metadata?["kind"] as? String == "training-log" else { return }
    let file = fileTransfer.file.fileURL
    let message = error.map { String(describing: $0) }
    Task { @MainActor in finishTraining(file, error: message) }
  }
  #if os(iOS)
    nonisolated func sessionWatchStateDidChange(_ session: WCSession) {
      Task { @MainActor in
        flush()
        retryTraining()
      }
    }
    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}
    /// Another watch is worn now.
    nonisolated func sessionDidDeactivate(_ session: WCSession) { session.activate() }
  #endif
}

extension Shown {
  private struct Told: Codable {
    var off: [String], dates: [String: Date]
  }
  /// Phone and watch follow each other from here on.
  static func connect() {
    Pair.shared.hear("shown") { (told: Told) in
      withAnimation {
        for one in allCases {
          guard let date = told.dates[one.rawValue] else { continue }
          one.hear(!told.off.contains(one.rawValue), at: date)
        }
      }
      #if os(iOS)
        Surfaces.shared.update(.current)
      #elseif os(watchOS)
        Store.shared.publishRecovery()
      #endif
    }
    onChoice = {
      let dates = allCases.compactMap { one in one.changed.map { (one.rawValue, $0) } }
      guard !dates.isEmpty else { return }
      Pair.shared.send(
        Told(off: off.map(\.rawValue), dates: Dictionary(uniqueKeysWithValues: dates)), as: "shown")
      #if os(iOS)
        Surfaces.shared.update(.current)
      #elseif os(watchOS)
        Store.shared.publishRecovery()
      #endif
    }
    onChoice()
    Pair.shared.open()
  }
}
