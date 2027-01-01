/// `store/privacy.md` as the page shows it: the lines before the first group are the whole answer, and then come the
/// groups, where `###` is a part of one. A name in braces is an SF Symbol.
public struct Privacy: Equatable, Sendable {
  public struct Item: Equatable, Sendable, Identifiable {
    public let id: Int
    public let symbol: String
    public let name: String
    public let about: String
    public let link: String?
  }

  public struct Group: Equatable, Sendable, Identifiable {
    public let id: Int
    public let symbol: String
    public let name: String
    public fileprivate(set) var items: [Item] = []
    public fileprivate(set) var lines: [String] = []
    public fileprivate(set) var parts: [Group] = []
  }

  public private(set) var answer = Group(id: 0, symbol: "", name: "")
  public private(set) var groups: [Group] = []

  /// Nothing while something in square brackets is left to fill in, so the page is not shown.
  public init?(_ text: String) {
    guard !text.isEmpty, !text.contains(#/\[[^\]]*\](?!\()/#) else { return nil }
    for (at, line) in text.split(separator: "\n").enumerated() where !line.hasPrefix("# ") {
      if line.hasPrefix("##") {
        let words = line.drop { $0 == "#" || $0 == " " }.split(separator: "{")
        let group = Group(
          id: at, symbol: words.count > 1 ? String(words[1].dropLast()) : "",
          name: words[0].split(separator: " ").joined(separator: " "))
        if line.hasPrefix("###") { groups[groups.count - 1].parts.append(group) } else { groups.append(group) }
      } else if groups.isEmpty {
        Self.add(line, at, to: &answer)
      } else if groups[groups.count - 1].parts.isEmpty {
        Self.add(line, at, to: &groups[groups.count - 1])
      } else {
        Self.add(line, at, to: &groups[groups.count - 1].parts[groups[groups.count - 1].parts.count - 1])
      }
    }
  }

  private static func add(_ line: Substring, _ at: Int, to group: inout Group) {
    guard let found = line.wholeMatch(of: #/- \{([a-z0-9.]+)\} (?:\[(.+?)\]\((.+?)\)|(.+?))(?:: (.+))?/#) else {
      group.lines.append(String(line))
      return
    }
    let (_, symbol, linked, link, plain, about) = found.output
    group.items.append(
      Item(id: at, symbol: String(symbol), name: String(linked ?? plain ?? ""), about: about.map(String.init) ?? "", link: link.map(String.init)))
  }
}
