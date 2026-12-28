/// One thing in the network. It needs no fact, so it can be something the person has not met.
/// An episode is not there by itself, only its series.
public enum Node: Codable, Comparable, Hashable, Sendable {
  case work(Work.ID)
  case person(String)
  case genre(String)
}

/// One claim about two things, from one source. It reads from one to the other, such as "Ada
/// composed for The Film".
public struct Link: Codable, Hashable, Sendable {
  public enum Role: String, Codable, Sendable {
    case directed, wrote, created, acted, voiced, composed, performed, developed
    case memberOf, basedOn, hasGenre
  }

  public var from: Node
  public let role: Role
  public var to: Node
  /// What the person added is theirs and goes to iCloud. The rest stays on the device.
  public let source: Fact.Source

  public init(_ from: Node, _ role: Role, _ to: Node, source: Fact.Source) {
    self.from = from
    self.role = role
    self.to = to
    self.source = source
  }
}

/// How things hang together. A link is found from both of its ends.
public struct Network: Sendable {
  /// The links of each node, by the node at the other end.
  private let links: [Node: [Node: Set<Link>]]
  private let same: [Work.ID: Work.ID]

  /// Works that are the same thing become one node.
  public init(_ claims: some Sequence<Link>, of works: [Work] = []) {
    let same = Work.same(in: works)
    var links: [Node: [Node: Set<Link>]] = [:]
    for var link in claims {
      link.from = link.from.known(as: same)
      link.to = link.to.known(as: same)
      guard link.from != link.to else { continue }
      links[link.from, default: [:]][link.to, default: []].insert(link)
      links[link.to, default: [:]][link.from, default: []].insert(link)
    }
    self.links = links
    self.same = same
  }

  public var nodes: Set<Node> { Set(links.keys) }

  /// What stands behind the line between two nodes.
  public func links(between one: Node, and other: Node) -> Set<Link> {
    links[one.known(as: same)]?[other.known(as: same)] ?? []
  }

  /// The nodes at most so many steps away, with the steps to each. The nearest are chosen first,
  /// and then those with the most lines to what is already there.
  public func around(_ start: Node, steps: Int, limit: Int) -> [Node: Int] {
    let start = start.known(as: same)
    guard links[start] != nil, limit > 0 else { return [:] }
    var found = [start: 0]
    var edge = [start]
    for step in stride(from: 1, through: steps, by: 1) {
      var lines: [Node: Int] = [:]
      for node in edge {
        for next in (links[node] ?? [:]).keys where found[next] == nil {
          lines[next, default: 0] += 1
        }
      }
      edge = lines.sorted { ($1.value, $0.key) < ($0.value, $1.key) }
        .prefix(limit - found.count).map(\.key)
      for node in edge { found[node] = step }
    }
    return found
  }

  /// Every way from one node to another in at most so many links, the shortest first. Each has both
  /// ends, and no node twice.
  public func paths(from start: Node, to end: Node, longest: Int) -> [[Node]] {
    let start = start.known(as: same)
    let end = end.known(as: same)
    let near = around(end, steps: longest - 1, limit: .max)
    var found: [[Node]] = []
    var open = [[start]]
    for left in stride(from: longest - 1, through: 0, by: -1) {
      var next: [[Node]] = []
      for path in open {
        for node in (links[path[path.count - 1]] ?? [:]).keys.sorted() where !path.contains(node) {
          if node == end {
            found.append(path + [node])
          } else if let steps = near[node], steps <= left {
            next.append(path + [node])
          }
        }
      }
      open = next
    }
    return found
  }
}

extension Node {
  fileprivate func known(as same: [Work.ID: Work.ID]) -> Node {
    guard case .work(let id) = self else { return self }
    return .work(same[id] ?? id)
  }
}
