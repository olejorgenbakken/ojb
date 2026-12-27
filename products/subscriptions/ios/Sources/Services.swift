import AuthenticationServices
import OJBTokens
import Supabase
import SwiftUI

/// Something data comes from, and how it goes with it.
nonisolated struct Service: Decodable, Sendable {
  let key: String
  let id: String
  let name: String
  let brings: String
  let status: String
  let isOn: Bool
  let isConnected: Bool
  let connectedAs: String?
  let signsInWith: String?
  let needsApp: Bool
  let asksForKey: Bool
  let keyPage: URL?
  let canSwitch: Bool
  let canFetch: Bool
  let lastFetchedAt: Date?
  let lastError: String?

  enum CodingKeys: String, CodingKey {
    case name, brings, status
    case key = "source_key"
    case id = "source_id"
    case isOn = "is_on"
    case isConnected = "is_connected"
    case connectedAs = "connected_as"
    case signsInWith = "signs_in_with"
    case needsApp = "needs_app"
    case asksForKey = "asks_for_key"
    case keyPage = "key_page"
    case canSwitch = "can_switch"
    case canFetch = "can_fetch"
    case lastFetchedAt = "last_fetched_at"
    case lastError = "last_error"
  }

  var needsAttention: Bool { status == "Failing" || status == "Not connected" }
  var hasAccount: Bool { signsInWith != nil || asksForKey }
}

extension Live<[Service]> {
  fileprivate func follow() async {
    await follow(
      ["settings"], [Query("services", function: "services", [String: String]())]
    ) {
      try JSONDecoder.database.decode([Service].self, from: $0[0])
    }
  }
}

private struct ServiceLink: View {
  let service: Service

  var body: some View {
    NavigationLink(value: Step.screen(.service(service.key))) {
      LabeledContent {
        Text(service.status)
      } label: {
        Label(service.name, systemImage: RecordIcon(service: service.status).symbol)
      }
    }
  }
}

private struct ServicePlaceholders: View {
  var body: some View {
    ForEach(0..<4, id: \.self) { _ in LabeledContent("A service", value: "Working") }
  }
}

/// Everything data comes from. What needs him comes first.
struct ServicesPage: View {
  @State private var live = Live<[Service]>()

  var body: some View {
    Panel(title: "Services") {
      Fetched(live, "services") { services in
        let waiting = services.filter(\.needsAttention)
        if !waiting.isEmpty {
          Section { ForEach(waiting, id: \.key) { ServiceLink(service: $0) } }
        }
        Section {
          ForEach(services.filter { !$0.needsAttention }, id: \.key) { ServiceLink(service: $0) }
        }
      } placeholder: {
        ServicePlaceholders()
      }
    }
    .refreshable { await live.refresh() }
    .focusedSceneValue(\.refresh, live.refresh)
    .task { await live.follow() }
  }
}

/// Those that need him, and the way to the rest.
struct ServicesShelf: View {
  let open: (Destination) -> Void

  @State private var live = Live<[Service]>()
  @Space(.sm) private var gap

  var body: some View {
    #if os(macOS)
      VStack(alignment: .leading, spacing: gap) {
        Button {
          open(.services)
        } label: {
          HStack(alignment: .firstTextBaseline) {
            heading
            Image(systemName: "chevron.forward")
              .foregroundStyle(Color("fg-muted", bundle: .tokens))
              .accessibilityHidden(true)
          }
          .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .help("Show all")
        rows
      }
      .task { await live.follow() }
    #else
      NavigationLink(value: Step.screen(.services)) { heading }
        .listRowSeparator(.hidden)
        // On one row, because a list drops those that are scrolled away.
        .task { await live.follow() }
      rows
    #endif
  }

  private var heading: some View {
    HStack(alignment: .firstTextBaseline) {
      Image(systemName: RecordIcon(section: "services").symbol).imageScale(.small)
      Text("Services")
    }
    .step(.lg, emphasis: true)
    .accessibilityElement()
    .accessibilityLabel("Services")
    .accessibilityAddTraits(.isHeader)
  }

  private var rows: some View {
    Fetched(live, "services") { services in
      let waiting = services.filter(\.needsAttention)
      if waiting.isEmpty {
        Text("Every service works").listRowSeparator(.hidden)
      }
      ForEach(waiting, id: \.key) { service in
        #if os(macOS)
          Button {
            open(.service(service.key))
          } label: {
            HStack {
              Label(service.name, systemImage: RecordIcon(service: service.status).symbol)
              Spacer()
              Text(service.status)
              Image(systemName: "chevron.forward")
                .foregroundStyle(Color("fg-muted", bundle: .tokens))
                .accessibilityHidden(true)
            }
            .contentShape(.rect)
          }
          .buttonStyle(.plain)
          .frame(maxWidth: 400)
        #else
          ServiceLink(service: service)
        #endif
      }
    } placeholder: {
      ServicePlaceholders()
    }
  }
}

nonisolated private struct ServiceRequest: Encodable {
  let service_key: String
  var turn_on: Bool?
  var new_key: String?
}

nonisolated private struct SignInAnswer: Decodable {
  let address: URL
}

/// One service: what it brings, its account, and whether it is used.
struct ServicePage: View {
  let key: String

  private static let scheme = "party.lmfaole.subscriptions"
  private static let providers = [
    "google": "Google", "spotify": "Spotify", "steam": "Steam", "tmdb": "TMDB", "trakt": "Trakt",
  ]

  @State private var live = Live<[Service]>()
  @State private var error: String?
  @State private var isBusy = false
  /// The switch where it was put, until the answer is there.
  @State private var turned: Bool?
  /// When it was last fetched, while a new fetch is waited for.
  @State private var since: Date??
  @State private var pasted = ""

  private var service: Service? { live.value?.first { $0.key == key } }
  private var isFetching: Bool {
    if let since { since == service?.lastFetchedAt } else { false }
  }

  var body: some View {
    Panel(title: service?.name ?? "") {
      Fetched(live, "services") { _ in
        if let service {
          about(service)
          if service.hasAccount { account(service) }
          if service.isConnected, service.hasAccount { disconnect(service) }
        } else {
          Text("Not found")
        }
      } placeholder: {
        ServicePlaceholders()
      }
    }
    .refreshable { await live.refresh() }
    .focusedSceneValue(\.refresh, live.refresh)
    .task { await live.follow() }
    // A fetch is a job in a queue, so its end is not in the answer.
    .task(id: isFetching) {
      guard isFetching else { return }
      for _ in 0..<24 {
        guard (try? await Task.sleep(for: .seconds(5))) != nil else { return }
        await live.refresh()
      }
      since = nil
    }
  }

  @ViewBuilder private func about(_ service: Service) -> some View {
    Section {
      if service.canSwitch, service.status != "Not connected" {
        Toggle(
          "Use \(service.name)",
          isOn: Binding {
            turned ?? service.isOn
          } set: { isOn in
            turned = isOn
            Task {
              await act("Turn \(isOn ? "on" : "off") \(service.name)") {
                try await call("switch_service", ServiceRequest(service_key: key, turn_on: isOn))
              }
              turned = nil
            }
          }
        )
        .disabled(isBusy)
      }
      LabeledContent("Status") {
        // Not a label, which takes all the height it is offered here.
        HStack {
          Image(systemName: RecordIcon(service: service.status).symbol)
            .accessibilityHidden(true)
          Text(isFetching ? "Fetching" : service.status)
        }
      }
      if let date = service.lastFetchedAt {
        let row = LabeledContent(
          "Fetched", value: date.formatted(date: .abbreviated, time: .shortened))
        if case .page(let page) = RecordLink("source/\(service.id)") {
          NavigationLink(value: Step.page(Visit(page: page))) { row }
        } else {
          row
        }
      }
      if service.canFetch {
        Button("Fetch now", systemImage: "arrow.clockwise") { Task { await fetch(service) } }
          .disabled(isBusy || isFetching)
      }
      if let cause = service.lastError {
        Text("Fetch from \(service.name) failed: \(cause)")
      }
      if let error {
        Text(error)
      }
    } footer: {
      Text(service.brings)
    }
  }

  @ViewBuilder private func account(_ service: Service) -> some View {
    Section {
      if let account = service.connectedAs {
        LabeledContent("Connected as", value: account)
      }
      if service.needsApp {
        Text("Trakt wants an app of your own. Create it with this redirect address:")
        address
        if let page = URL(string: "https://app.trakt.tv/settings/apps/api/new") {
          Link(destination: page) { Label("Create it", systemImage: "arrow.up.forward") }
        }
        TextField("Client ID", text: $pasted)
          .autocorrectionDisabled()
          #if !os(macOS)
            .textInputAutocapitalization(.never)
          #endif
          .onSubmit { save(service) }
        saveButton(service)
      } else if let provider = service.signsInWith {
        let name = Self.providers[provider] ?? provider
        if provider == "google", !service.isConnected {
          Text("Google Cloud needs this redirect address first:")
          address
        }
        SignInButton(service.isConnected ? "Sign in with \(name) again" : "Sign in with \(name)") {
          await signIn(with: provider, name, in: $0)
        }
        .disabled(isBusy)
      } else {
        SecureField(service.isConnected ? "New key" : "Key", text: $pasted)
          .onSubmit { save(service) }
        saveButton(service)
        if let page = service.keyPage {
          Link(destination: page) { Label("Get the key", systemImage: "arrow.up.forward") }
        }
      }
    } header: {
      Text("Account")
    } footer: {
      switch service.signsInWith {
      case "google": Text("One sign-in covers YouTube, Gmail and Google Calendar.")
      case "spotify": Text("Spotify ends on a page of its own. Close it when it says it is done.")
      default: EmptyView()
      }
    }
  }

  private var address: some View {
    Text(verbatim: callbackAddress).monospaced().textSelection(.enabled)
  }

  private func saveButton(_ service: Service) -> some View {
    Button("Save") { save(service) }
      .disabled(isBusy || pasted.trimmingCharacters(in: .whitespaces).isEmpty)
  }

  private func disconnect(_ service: Service) -> some View {
    Section {
      Button("Disconnect", role: .destructive) {
        Task {
          await act("Disconnect \(service.name)") {
            try await call("disconnect_service", ServiceRequest(service_key: key))
          }
        }
      }
      .disabled(isBusy)
    } footer: {
      Text("What it has fetched stays")
    }
  }

  @discardableResult
  private func act(_ operation: String, _ work: () async throws -> Void) async -> Bool {
    isBusy = true
    defer { isBusy = false }
    do {
      try await work()
      error = nil
    } catch {
      self.error = describe(operation, error)
    }
    let isDone = error == nil
    await live.refresh()
    return isDone
  }

  private func call(_ function: String, _ request: some Encodable & Sendable) async throws {
    try await supabase.rpc(function, params: request).execute()
  }

  private func save(_ service: Service) {
    let value = pasted.trimmingCharacters(in: .whitespaces)
    guard !value.isEmpty, !isBusy else { return }
    Task {
      let isSaved =
        if service.needsApp {
          await act("Save the client ID") { try await call("save_trakt_app", ["client_id": value]) }
        } else {
          await act("Save the key") {
            try await call("save_service_key", ServiceRequest(service_key: key, new_key: value))
          }
        }
      if isSaved { pasted = "" }
    }
  }

  private func fetch(_ service: Service) async {
    let before = service.lastFetchedAt
    let isStarted = await act("Fetch from \(service.name)") {
      try await call("fetch_service", ServiceRequest(service_key: key))
    }
    if isStarted { since = .some(before) }
  }

  /// Starts at the service, in a window over this one, and ends here again.
  private func signIn(
    with provider: String, _ name: String, in webSession: WebAuthenticationSession
  ) async {
    await act("Sign-in with \(name)") {
      let answer: SignInAnswer = try await supabase.functions.invoke(
        "service-sign-in",
        body: .json(["provider": provider, "return_to": "\(Self.scheme)://services"]))
      do {
        let end = try await webSession.authenticate(
          using: answer.address, callback: .customScheme(Self.scheme), additionalHeaderFields: [:])
        let returned = URLComponents(url: end, resolvingAgainstBaseURL: false)?.queryItems
        if let problem = returned?.first(where: { $0.name == "problem" })?.value {
          throw SignInProblem(errorDescription: problem)
        }
      } catch let error as ASWebAuthenticationSessionError where error.code == .canceledLogin {
        // The window was closed, which is an answer and not a failure.
      }
    }
  }
}

/// Alone in reading the web session, because a whole page that reads it is
/// drawn again without end.
private struct SignInButton: View {
  let title: String
  let signIn: (WebAuthenticationSession) async -> Void

  @Environment(\.webAuthenticationSession) private var webSession

  init(_ title: String, signIn: @escaping (WebAuthenticationSession) async -> Void) {
    self.title = title
    self.signIn = signIn
  }

  var body: some View {
    Button(title) { Task { await signIn(webSession) } }
  }
}

nonisolated private struct SignInProblem: LocalizedError {
  let errorDescription: String?
}
