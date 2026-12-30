import Media
import SwiftUI

extension PrivacyText {
  /// `store/privacy.md`, which is in the app as it is written.
  static let inApp = PrivacyText(
    Bundle.main.url(forResource: "privacy", withExtension: "md")
      .flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? "")
}

/// The text, or a part of it. What is short stands here, and the rest is a page of its own.
struct PrivacyPage: View {
  let text: PrivacyText

  var body: some View {
    List {
      if !text.rows.isEmpty {
        Section { PrivacyRows(rows: text.rows) }
        Section {
          pages
        } header: {
          Heading(name: "Details", symbol: "list.bullet")
        }
      }
      if text.parts.isEmpty { ForEach(text.lines, id: \.self) { Text($0) } }
      ForEach(text.parts.filter { !$0.rows.isEmpty }, id: \.self) { part in
        Section {
          PrivacyRows(rows: part.rows)
        } header: {
          Heading(name: part.name, symbol: part.symbol)
        } footer: {
          if !part.lines.isEmpty {
            Text(part.lines.joined(separator: "\n\n")).foregroundStyle(Color.grey)
          }
        }
      }
      if text.rows.isEmpty { Section { pages } }
    }
    .navigationTitle(text.name).navigationBarTitleDisplayMode(.inline)
  }

  private var pages: some View {
    ForEach(text.parts.filter(\.rows.isEmpty), id: \.self) { part in
      NavigationLink(value: Route.privacy(part)) {
        PrivacyWords(symbol: part.symbol, name: part.name, about: part.about)
      }
    }
  }
}

private struct PrivacyRows: View {
  @Environment(Model.self) private var model
  @Environment(\.dismiss) private var dismiss
  @Environment(\.openURL) private var openURL
  let rows: [PrivacyText.Row]

  var body: some View {
    ForEach(rows, id: \.self) { row in
      let words = PrivacyWords(symbol: row.symbol, name: row.name, about: row.about)
      if let link = row.link {
        // Settings is the page before this one, and has the rows with these names.
        let isInSettings = link.hasPrefix("backrow:") && link != "backrow:system"
        Button {
          if isInSettings {
            model.rowInSettings = link
            dismiss()
          } else if let address = URL(
            string: link == "backrow:system" ? UIApplication.openSettingsURLString : link)
          {
            openURL(address)
          }
        } label: {
          HStack {
            words
            Spacer()
            Image(systemName: isInSettings ? "chevron.backward" : "arrow.up.forward")
              .imageScale(.small).foregroundStyle(Color.grey).accessibilityHidden(true)
          }
        }
        .accessibilityAddTraits(isInSettings ? [] : .isLink)
      } else {
        words.accessibilityElement(children: .combine)
      }
    }
  }
}

private struct PrivacyWords: View {
  let symbol: String, name: String, about: String

  var body: some View {
    Label {
      VStack(alignment: .leading) {
        Text(name)
        if !about.isEmpty { Text(about).font(.subheadline).foregroundStyle(Color.grey) }
      }
    } icon: {
      Image(systemName: symbol).foregroundStyle(Color.grey)
    }
  }
}
