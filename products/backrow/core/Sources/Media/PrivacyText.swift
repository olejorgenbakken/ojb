/// The privacy text as groups. The braces after a heading, or first in a line, name a symbol.
public struct PrivacyText: Hashable, Sendable {
  /// A short line, which opens the place it is about when it has a link.
  public struct Row: Hashable, Sendable {
    public let symbol: String, name: String, about: String, link: String?
  }

  public private(set) var name = "", symbol = ""
  public private(set) var rows: [Row] = [], lines: [String] = [], parts: [PrivacyText] = []
  /// If nothing in it is still to be decided. That stands in square brackets.
  public private(set) var isWhole = false

  public init(_ text: String) {
    for line in text.split(separator: "\n").map(String.init) {
      if let title = line.wholeMatch(of: /# (.+)/) {
        name = String(title.1)
      } else if let heading = line.wholeMatch(of: /(##|###) (.+) \{(.+)\}/) {
        let part = PrivacyText(name: String(heading.2), symbol: String(heading.3))
        if heading.1 == "##" || parts.isEmpty {
          parts.append(part)
        } else {
          parts[parts.count - 1].parts.append(part)
        }
      } else {
        add(line)
      }
    }
    isWhole = !parts.isEmpty && !text.contains(/\[[a-z]+\](?!\()/)
  }

  private init(name: String, symbol: String) {
    self.name = name
    self.symbol = symbol
  }

  /// What Trakt is asked, which Settings opens by itself too.
  public var asked: PrivacyText? { parts.first { $0.name == "What Trakt is asked" } }

  /// The line under its name. What has no parts is only text, and shows it on its own page.
  public var about: String { parts.isEmpty ? "" : lines.first ?? "" }

  private mutating func add(_ line: String) {
    if !parts.isEmpty {
      parts[parts.count - 1].add(line)
    } else if let row = line.wholeMatch(
      of: /- \{(.+?)\} (?:\[(.+?)\]\((.+?)\)|(.+?))(?:: (.+))?/)
    {
      rows.append(
        Row(
          symbol: String(row.1), name: String(row.2 ?? row.4 ?? ""),
          about: String(row.5 ?? ""), link: row.3.map(String.init)))
    } else {
      lines.append(line.hasPrefix("- ") ? String(line.dropFirst(2)) : line)
    }
  }
}
