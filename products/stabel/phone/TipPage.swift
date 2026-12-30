import StoreKit
import SwiftUI

/// The App Store has the names, the amounts and the payment. A tip unlocks nothing, so nothing is kept.
struct TipPage: View {
  var body: some View {
    StoreView(ids: ["ojb.stabel.tip.small", "ojb.stabel.tip.medium", "ojb.stabel.tip.large"])
      .productViewStyle(.compact)
      .storeButton(.hidden, for: .cancellation)
      .tint(.primary)
      .safeAreaInset(edge: .bottom) {
        Text("Everything in the app is free. A tip unlocks nothing.")
          .font(.sans(15, .subheadline)).foregroundStyle(.secondary).padding(20)
      }
      .navigationTitle("Tip the developer").navigationBarTitleDisplayMode(.inline)
  }
  /// The App Store sends a tip again at each launch until it is finished. One that waited for a
  /// parent comes here too, so this runs as long as the app does.
  static func finish() async {
    for await tip in StoreKit.Transaction.updates { await tip.unsafePayloadValue.finish() }
  }
}
