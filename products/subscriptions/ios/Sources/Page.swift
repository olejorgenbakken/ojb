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
    List { content }
      .scrollContentBackground(.hidden)
      .background(Color("bg", bundle: .tokens))
      .navigationTitle(title)
  }
}

/// A name with what is known about it, and an amount at the end.
struct Row: View {
  let title: String
  var details: String?
  let amount: String

  @Environment(\.dynamicTypeSize) private var size

  var body: some View {
    // Not `LabeledContent`: it moves the amount below a label that wraps, and
    // the amounts then no longer line up.
    let layout =
      size.isAccessibilitySize
      ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
    layout {
      VStack(alignment: .leading) {
        Text(title).step(.base, emphasis: true)
        if let details {
          Text(details).step(.sm)
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      Text(amount)
    }
    .accessibilityElement(children: .combine)
  }
}
