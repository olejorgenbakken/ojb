import Driving
import SwiftUI

extension Privacy {
  /// Nothing while the text in the app has something left to fill in.
  static let page = Bundle.klippe.url(forResource: "privacy", withExtension: "md")
    .flatMap { try? String(contentsOf: $0, encoding: .utf8) }
    .flatMap(Privacy.init)
}

/// The answer on the first page, then the details. A group with parts is a page of its own.
struct PrivacyView: View {
  let menu: Menu
  let page: Privacy
  @Environment(\.fit) private var fit
  @Environment(\.openURL) private var open

  var body: some View {
    let group = page.groups.first { $0.id == menu.privacyGroup }
    VStack(spacing: 16) {
      ScrollView {
        VStack(alignment: .leading, spacing: 16) {
          Text(group?.name ?? "Privacy").displayFont(32, .largeTitle).accessibilityAddTraits(.isHeader)
          if let group {
            section(group)
          } else {
            ForEach(page.answer.items, content: row)
            ForEach(page.groups.filter { !$0.parts.isEmpty }) { one in
              WideButton(act: { menu.privacyGroup = one.id }) { Worded(one.name, symbol: one.symbol) }
            }
            ForEach(page.groups.filter(\.parts.isEmpty)) { one in
              head(one)
              section(one)
            }
          }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
      }
      // A page of its own starts at its top.
      .id(menu.privacyGroup)
      WideButton(isMain: true, act: menu.goBack) { Worded("Done", symbol: "checkmark") }
    }
    .padding(16)
    .frame(maxWidth: 640 * fit.scale)
    .frame(maxWidth: .infinity)
    .textFont()
    .foregroundStyle(.words)
    .background(.page)
  }

  private func head(_ group: Privacy.Group) -> some View {
    Label(group.name, systemImage: group.symbol).displayFont(17).accessibilityAddTraits(.isHeader)
  }

  @ViewBuilder private func section(_ group: Privacy.Group) -> some View {
    ForEach(group.items, content: row)
    ForEach(group.lines, id: \.self) { Text($0) }
    ForEach(group.parts) { part in
      head(part)
      ForEach(part.items, content: row)
      ForEach(part.lines, id: \.self) { Text($0) }
    }
  }

  @ViewBuilder private func row(_ item: Privacy.Item) -> some View {
    let words = HStack(alignment: .firstTextBaseline, spacing: 12) {
      Image(systemName: item.symbol).frame(width: 24 * fit.scale).accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 2) {
        Text(item.name).textFont(isStrong: true)
        if !item.about.isEmpty { Text(item.about) }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      if item.link != nil { Image(systemName: "arrow.up.right").accessibilityHidden(true) }
    }
    if let link = item.link.flatMap({ URL(string: $0) }) {
      Button { open(link) } label: { words.frame(minHeight: 44) }
        .buttonStyle(Held())
        .accessibilityRemoveTraits(.isButton)
        .accessibilityAddTraits(.isLink)
    } else {
      words.accessibilityElement(children: .combine)
    }
  }
}
