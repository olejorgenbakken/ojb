#if os(macOS)
  import OJBTokens
  import Supabase
  import SwiftUI
  import UserNotifications

  /// One line in the log of what is new.
  nonisolated struct Update: Decodable, Sendable {
    let id: String
    let what: String
    let title: String
    let happenedAt: Date
    let isUrgent: Bool
    let titleLink: String?

    enum CodingKeys: String, CodingKey {
      case id, what, title
      case happenedAt = "happened_at"
      case isUrgent = "is_urgent"
      case titleLink = "title_link"
    }

    static func decode(_ body: Data) throws -> [Update] {
      let decoder = JSONDecoder()
      decoder.dateDecodingStrategy = .custom {
        let text = try $0.singleValueContainer().decode(String.self)
        // Postgres leaves the fraction out when there is none.
        return try (try? Date(text, strategy: .iso8601.time(includingFractionalSeconds: true)))
          ?? Date(text, strategy: .iso8601)
      }
      return try decoder.decode([Update].self, from: body)
    }
  }

  nonisolated struct Notice: Equatable {
    let id: String
    let title: String
    let body: String
    /// The page to open, or nothing for the log.
    var link: String?
  }

  /// What has been told already, and the day of the last summary.
  nonisolated struct Told: Codable, Equatable {
    var ids: Set<String>
    var summary: Date

    private static let summaryHour = 18
    private static let inSummary = 3

    /// What to say now. Something urgent is said at once while it is less than a
    /// day old, and the rest once a day. Everything there is the first time is
    /// old news.
    static func decide(
      _ updates: [Update], told: Told?, now: Date, calendar: Calendar = .current
    ) -> (notices: [Notice], told: Told) {
      let today = calendar.startOfDay(for: now)
      let all = Set(updates.map(\.id))
      guard let told else { return ([], Told(ids: all, summary: today)) }

      let fresh = updates.filter { !told.ids.contains($0.id) }
      let isAtOnce = { (update: Update) in
        update.isUrgent && now.timeIntervalSince(update.happenedAt) < 24 * 60 * 60
      }
      var notices = fresh.filter(isAtOnce).map {
        Notice(id: $0.id, title: $0.title, body: $0.what, link: $0.titleLink)
      }
      let rest = fresh.filter { !isAtOnce($0) }
      let isDue =
        calendar.component(.hour, from: now) >= summaryHour && told.summary < today

      if isDue, !rest.isEmpty {
        notices.append(
          Notice(
            id: "summary/\(today.ISO8601Format())",
            title: rest.count == 1 ? "1 update" : "\(rest.count) updates",
            body: rest.prefix(inSummary).map { "\($0.what): \($0.title)" }
              .joined(separator: "\n")))
      }
      // What has left the log is forgotten here too.
      let waiting = Set(isDue ? [] : rest.map(\.id))
      return (notices, Told(ids: all.subtracting(waiting), summary: isDue ? today : told.summary))
    }
  }

  /// Tells what is new for as long as the app runs, also without a window.
  @Observable
  final class Notifier: NSObject, UNUserNotificationCenterDelegate {
    enum Opened: Equatable {
      case log
      case page(RecordPage)
    }

    static let shared = Notifier()

    private(set) var isOn = UserDefaults.standard.bool(forKey: "notifications")
    private(set) var error: String?
    /// Where a notification that was clicked leads, until a window has gone there.
    var opened: Opened?

    @ObservationIgnored private var isSignedIn = false
    @ObservationIgnored private var watching: Task<Void, Never>?

    private var told: Told? {
      get {
        UserDefaults.standard.data(forKey: "notified")
          .flatMap { try? JSONDecoder().decode(Told.self, from: $0) }
      }
      set {
        UserDefaults.standard.set(
          newValue.flatMap { try? JSONEncoder().encode($0) }, forKey: "notified")
      }
    }

    /// Before the app has finished opening, or a click that opened it is lost.
    func start() {
      UNUserNotificationCenter.current().delegate = self
      Task {
        for await change in supabase.auth.events() {
          switch change.status {
          case .loading: continue
          case .signedIn: isSignedIn = true
          case .signedOut:
            isSignedIn = false
            told = nil
          }
          update()
        }
      }
    }

    func set(_ isWanted: Bool) async {
      error = nil
      if isWanted {
        do {
          let isAllowed = try await UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound])
          guard isAllowed else {
            error = "Notifications failed: not allowed in System Settings (denied)"
            return
          }
        } catch {
          self.error = describe("Notifications", error)
          return
        }
      } else {
        told = nil
      }
      isOn = isWanted
      UserDefaults.standard.set(isWanted, forKey: "notifications")
      update()
    }

    private func update() {
      guard isOn, isSignedIn else {
        watching?.cancel()
        watching = nil
        return
      }
      if watching == nil {
        watching = Task { await watch() }
      }
    }

    private func watch() async {
      let live = Live<[Update]>()
      await withTaskGroup { group in
        group.addTask { await self.follow(live) }
        group.addTask {
          // Every read has a date of its own, also when the answer is the same.
          for await _ in Observations({ @MainActor in live.date }) { await self.tell(live) }
        }
        group.addTask {
          // An event comes closer without a row changing.
          while (try? await Task.sleep(for: .seconds(60 * 60))) != nil {
            await live.refresh()
          }
        }
      }
    }

    private func follow(_ live: Live<[Update]>) async {
      var tables: [String]?
      while tables == nil, !Task.isCancelled {
        do {
          let sections: [ListSection] = try await supabase.from("sections")
            .select("slug, title, lists, tables").eq("slug", value: "updates")
            .execute().value
          tables = sections.first?.tables ?? []
        } catch {
          // Without a connection now, there may be one in a minute.
          try? await Task.sleep(for: .seconds(60))
        }
      }
      let log = Query(
        view: "updates", columns: "id, what, title, happened_at, is_urgent, title_link",
        order: "happened_at")
      await live.follow(tables ?? [], [log]) { try Update.decode($0[0]) }
    }

    private func tell(_ live: Live<[Update]>) async {
      guard let updates = live.value, live.error == nil, !Task.isCancelled else { return }
      let (notices, next) = Told.decide(updates.reversed(), told: told, now: .now)
      told = next
      for notice in notices {
        let content = UNMutableNotificationContent()
        content.title = notice.title
        content.body = notice.body
        content.sound = .default
        if let link = notice.link { content.userInfo = ["link": link] }
        do {
          try await UNUserNotificationCenter.current()
            .add(UNNotificationRequest(identifier: notice.id, content: content, trigger: nil))
        } catch {
          self.error = describe("Notifications", error)
        }
      }
    }

    // Shown also while the app is in front, because the log may not be.
    nonisolated func userNotificationCenter(
      _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
      [.banner, .list, .sound]
    }

    nonisolated func userNotificationCenter(
      _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse
    ) async {
      let link = response.notification.request.content.userInfo["link"] as? String
      await open(link)
    }

    private func open(_ link: String?) {
      if case .page(let page) = link.flatMap({ RecordLink($0) }) {
        opened = .page(page)
      } else {
        opened = .log
      }
      NSApp.activate()
    }
  }

  /// The Settings window, where a Mac keeps such a choice.
  struct NotificationSettings: View {
    private let notifier = Notifier.shared

    var body: some View {
      Form {
        Toggle(
          isOn: Binding(get: { notifier.isOn }, set: { on in Task { await notifier.set(on) } })
        ) {
          Text("Notifications")
          Text("Events, renewals, lower prices and failing imports at once. The rest at 18:00.")
        }
        if let error = notifier.error {
          Text(error)
        }
      }
      .formStyle(.grouped)
      .frame(width: 440)
      .fixedSize(horizontal: false, vertical: true)
    }
  }
#endif
