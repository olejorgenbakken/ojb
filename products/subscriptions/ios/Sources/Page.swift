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
  var details: [PlacedDetail] = []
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
        if !details.isEmpty {
          Details(of: details).step(.sm)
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

/// What is known about a row, in one line.
struct Details: View {
  let details: [PlacedDetail]

  init(of details: [PlacedDetail]) { self.details = details }

  var body: some View {
    text.imageScale(.small).accessibilityLabel(details.map(\.spoken).joined(separator: ", "))
  }

  private var text: Text {
    var line = Text(verbatim: "")
    var previous: PlacedDetail?
    for detail in details {
      // An icon is separator enough.
      let separator =
        previous.map { $0.icon == nil && detail.icon == nil ? ", " : "  " } ?? ""
      line = Text("\(line)\(separator)\(piece(detail))")
      previous = detail
    }
    return line
  }

  private func piece(_ detail: PlacedDetail) -> Text {
    guard let icon = detail.icon else { return Text(verbatim: detail.text) }
    let image = Text(Image(systemName: icon.symbol))
    return detail.text.isEmpty ? image : Text("\(image)\u{A0}\(detail.text)")
  }
}
