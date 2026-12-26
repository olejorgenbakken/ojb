import OJBTokens
import SwiftUI

/// A titled list on the page colour.
struct Page<Content: View>: View {
  let title: String
  let content: Content

  init(_ title: String, @ViewBuilder content: () -> Content) {
    self.title = title
    self.content = content()
  }

  var body: some View {
    List { content.listRowBackground(Color.clear) }
      .listStyle(.plain)
      .scrollContentBackground(.hidden)
      .background(Color("bg", bundle: .tokens))
      .navigationTitle(title)
  }
}

/// A name with what is known about it, and an amount at the end.
struct Row: View {
  var position: Int?
  var picture: Picture?
  let title: String
  var details: String?
  var amount: String?

  @Environment(\.dynamicTypeSize) private var size
  /// Room for two digits, so the names line up.
  @ScaledMetric private var positionWidth = 24
  @ScaledMetric private var pictureHeight = 56

  var body: some View {
    // Not `LabeledContent`: it moves the amount below a label that wraps, and
    // the amounts then no longer line up.
    let layout =
      size.isAccessibilitySize
      ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
    layout {
      if let position {
        Text(position.formatted())
          .monospacedDigit()
          .frame(minWidth: positionWidth, alignment: .leading)
      }
      picture?.frame(height: pictureHeight)
      VStack(alignment: .leading) {
        Text(title).step(.base, emphasis: true)
        if let details {
          Text(details).step(.sm)
            .foregroundStyle(Color("fg-muted", bundle: .tokens))
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      if let amount {
        Text(amount)
      }
    }
    .accessibilityElement(children: .combine)
  }
}
