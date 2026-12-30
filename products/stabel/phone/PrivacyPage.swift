import SwiftUI

/// The same text that is published on the website, so the two never differ. A group with parts is a
/// page, and one without stands on the first page.
struct PrivacyPage: View {
  private let text = PrivacyText.read
  /// Closes Settings after everything is deleted. Nothing before there is anything to choose.
  private let close: (() -> Void)?
  init(close: (() -> Void)? = nil) { self.close = close }
  var body: some View {
    List {
      Section {
        ForEach(text.first.items) { item in
          IconRow {
            Icon(.symbol(item.symbol, item.color), size: 40)
            VStack(alignment: .leading, spacing: 1) {
              Text(item.name).fontWeight(.medium)
              Text(item.about).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
            }
          }.accessibilityElement(children: .combine)
        }
      }
      Section {
        ForEach(text.groups.filter { !$0.parts.isEmpty }) { group in
          NavigationLink {
            GroupPage(group: group)
          } label: {
            PrivacyRow(symbol: group.symbol, name: group.name, about: group.lines.first ?? "")
          }
        }
      } header: {
        Head("list.bullet", "Details")
      }
      ForEach(text.groups.filter(\.parts.isEmpty)) { group in
        Section {
          ForEach(group.items) { PrivacyLink(item: $0, close: close) }
        } header: {
          Head(group.symbol, group.name)
        } footer: {
          if !group.lines.isEmpty {
            Text(group.lines.joined(separator: "\n\n")).foregroundStyle(.secondary)
          }
        }
      }
    }
    .listSectionSpacing(22)
    .navigationTitle("Privacy").navigationBarTitleDisplayMode(.inline)
  }
}
/// What there is to say about one thing: the short of it, and the full text one tap in.
private struct GroupPage: View {
  var group: PrivacyText.Group
  var body: some View {
    List {
      ForEach(group.parts) { part in
        if part.items.isEmpty || part.id == group.parts.last?.id {
          NavigationLink {
            FullText(name: group.name, part: part)
          } label: {
            PrivacyRow(symbol: part.symbol, name: part.name, about: "")
          }
        } else {
          Section {
            ForEach(part.items) { PrivacyLink(item: $0, close: nil) }
          } header: {
            Head(part.symbol, part.name)
          }
        }
      }
    }
    .listSectionSpacing(22)
    .navigationTitle(group.name).navigationBarTitleDisplayMode(.inline)
  }
}
private struct FullText: View {
  var name: String, part: PrivacyText.Group
  var body: some View {
    List { ForEach(part.all, id: \.self) { Text($0) } }
      .navigationTitle(name).navigationBarTitleDisplayMode(.inline)
  }
}
private struct PrivacyRow: View {
  var symbol: String, name: String, about: String
  var body: some View {
    Label {
      VStack(alignment: .leading, spacing: 1) {
        Text(name)
        if !about.isEmpty {
          Text(about).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
        }
      }
    } icon: {
      Image(systemName: symbol)
    }.labelStyle(.row).tint(.primary)
  }
}
/// A line, which opens the place it is about when it has one.
private struct PrivacyLink: View {
  var item: PrivacyText.Item
  var close: (() -> Void)?
  @Environment(\.openURL) private var open
  private var row: PrivacyRow { .init(symbol: item.symbol, name: item.name, about: item.about) }
  var body: some View {
    switch item.link {
    case nil: row.accessibilityElement(children: .combine)
    case "stabel:features":
      NavigationLink {
        FeaturesPage()
      } label: {
        row
      }
    case "stabel:reset":
      // The welcome has nothing to delete yet.
      if let close {
        NavigationLink {
          ResetPage(close: close)
        } label: {
          row
        }
      }
    case "stabel:access": button(UIApplication.openSettingsURLString)
    case .some(let link): button(link)
    }
  }
  private func button(_ link: String) -> some View {
    Button {
      if let url = URL(string: link) { open(url) }
    } label: {
      HStack {
        row
        Spacer()
        Sign("arrow.up.right")
      }
    }.foregroundStyle(.primary).accessibilityAddTraits(.isLink)
  }
}

/// `store/privacy.md` as groups. A name in braces is an icon, by its name in Lucide as on the web.
private struct PrivacyText {
  struct Item: Identifiable {
    var id: Int, icon: String, name: String, about: String, link: String?
    var symbol: String { PrivacyText.symbols[icon] ?? "info.circle" }
    var color: Color {
      switch icon {
      case "send": .weight
      case "eye-off": .recovery
      case "hand": .heart
      default: .brand
      }
    }
  }
  struct Group: Identifiable {
    var id: Int, icon: String, name: String
    var items: [Item] = [], lines: [String] = [], parts: [Group] = []
    /// Every line as it is written, for the full text.
    var all: [String] = []
    var symbol: String { PrivacyText.symbols[icon] ?? "info.circle" }
  }
  /// The lines before the first group.
  var first = Group(id: 0, icon: "", name: "")
  var groups: [Group] = []

  static let read: PrivacyText = {
    let text = Bundle.main.url(forResource: "privacy", withExtension: "md")
      .flatMap { try? String(contentsOf: $0, encoding: .utf8) }
    return PrivacyText(text ?? "")
  }()
  private init(_ text: String) {
    for (at, line) in text.split(separator: "\n").map(String.init).enumerated() {
      if line.hasPrefix("# ") { continue }
      if line.hasPrefix("## ") || line.hasPrefix("### ") {
        let words = line.drop { $0 == "#" || $0 == " " }.split(separator: "{")
        let group = Group(
          id: at, icon: words.count > 1 ? String(words[1].dropLast()) : "",
          name: words[0].trimmingCharacters(in: .whitespaces))
        if line.hasPrefix("## ") {
          groups.append(group)
        } else {
          groups[groups.count - 1].parts.append(group)
        }
      } else if groups.isEmpty {
        Self.add(line, at, to: &first)
      } else if groups[groups.count - 1].parts.isEmpty {
        Self.add(line, at, to: &groups[groups.count - 1])
      } else {
        let last = groups[groups.count - 1].parts.count - 1
        Self.add(line, at, to: &groups[groups.count - 1].parts[last])
      }
    }
  }
  private static func add(_ line: String, _ at: Int, to group: inout Group) {
    group.all.append(line.hasPrefix("- ") ? String(line.dropFirst(2)) : line)
    guard
      let found = line.wholeMatch(of: /- \{([a-z0-9-]+)\} (?:\[(.+?)\]\((.+?)\)|(.+?))(?:: (.+))?/)
    else {
      group.lines.append(line)
      return
    }
    let words = found.output
    group.items.append(
      Item(
        id: at, icon: String(words.1), name: String(words.2 ?? words.4 ?? ""),
        about: words.5.map(String.init) ?? "", link: words.3.map(String.init)))
  }
  /// The SF Symbol that means the same as each icon in the text.
  static let symbols = [
    "activity": "waveform.path.ecg", "bandage": "bandage", "barcode": "barcode",
    "bed": "bed.double", "bell": "bell", "building-2": "building.2", "camera": "camera",
    "circle-check": "checkmark.circle", "credit-card": "creditcard",
    "download": "square.and.arrow.down", "dumbbell": "dumbbell", "eye": "eye",
    "eye-off": "eye.slash.fill", "file-text": "doc.text", "footprints": "figure.walk",
    "globe": "globe", "hand": "hand.raised.fill", "heart": "heart", "image": "photo",
    "info": "info.circle", "layout-grid": "square.grid.2x2", "mail": "envelope",
    "map-pin": "mappin.and.ellipse", "rotate-ccw-clock": "clock.arrow.circlepath",
    "scale": "building.columns", "send": "paperplane.fill", "settings": "gearshape",
    "share": "square.and.arrow.up", "shield": "lock.shield",
    "sliders-horizontal": "slider.horizontal.3", "smartphone": "iphone", "table": "tablecells",
    "target": "target", "trash-2": "trash", "upload": "square.and.arrow.up.on.square",
    "utensils": "fork.knife", "watch": "applewatch", "weight": "scalemass",
  ]
}
