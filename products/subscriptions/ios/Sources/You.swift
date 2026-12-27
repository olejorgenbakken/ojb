import OJBTokens
import Supabase
import SwiftUI

/// Who is signed in, first among the profiles.
struct You: View {
  let signOut: () -> Void

  @ScaledMetric private var size = 56
  @Space(.sm) private var gap

  var body: some View {
    #if os(macOS)
      person
    #else
      person.listRowSeparator(.hidden)
      NavigationLink(value: Step.screen(.settings)) {
        Label("Settings", systemImage: RecordIcon.settings.symbol)
      }
      .listRowSeparator(.hidden)
    #endif
  }

  private var person: some View {
    let user = supabase.auth.currentSession?.user
    // Not the same from every provider.
    let known = { (names: [String]) in
      names.lazy.compactMap { user?.userMetadata[$0]?.stringValue }.first
    }
    return HStack(spacing: gap) {
      if let address = known(["avatar_url", "picture"]).flatMap(URL.init(string:)) {
        AsyncImage(url: address) {
          $0.resizable().scaledToFill()
        } placeholder: {
          Color("surface", bundle: .tokens)
        }
        .frame(width: size, height: size)
        .clipShape(.circle)
        .accessibilityHidden(true)
      }
      VStack(alignment: .leading) {
        Text(known(["full_name", "name", "user_name"]) ?? "You")
          .step(.lg, emphasis: true)
          .accessibilityAddTraits(.isHeader)
        if let email = user?.email {
          Text(email).step(.sm).foregroundStyle(Color("fg-muted", bundle: .tokens))
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      #if os(macOS)
        SettingsLink { Label("Settings", systemImage: RecordIcon.settings.symbol) }
      #else
        Button("Sign out", systemImage: "rectangle.portrait.and.arrow.right", action: signOut)
          .labelStyle(.iconOnly)
          .buttonStyle(.borderless)
          .frame(minWidth: 44, minHeight: 44)
      #endif
    }
  }
}
