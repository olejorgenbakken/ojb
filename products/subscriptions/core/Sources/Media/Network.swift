/// One thing in the network. A series is a work, and its episodes are not there by themselves.
public enum Node: Codable, Comparable, Hashable, Sendable {
  case work(Work.ID)
  case person(String)
  case genre(String)
}

/// One claim about a work, from one source: who made it, or what genre it has.
public struct Link: Codable, Hashable, Sendable {
  public enum Role: String, Codable, Sendable {
    case director, writer, creator, actor, composer, developer, genre
  }

  public let work: Work.ID
  public let role: Role
  public let node: Node
  /// What the person added is theirs and goes to iCloud. The rest stays on the device.
  public let source: Fact.Source

  public init(work: Work.ID, role: Role, node: Node, source: Fact.Source) {
    self.work = work
    self.role = role
    self.node = node
    self.source = source
  }
}

/// How works, people and genres hang together. The same from every side, and also for a work that
/// is not seen yet.
public struct Network: Sendable {
  /// The links of each node, by the node at the other end.
  private let links: [Node: [Node: Set<Link>]]
  private let same: [Work.ID: Work.ID]

  /// Works that are the same thing become one node.
  public init(_ claims: some Sequence<Link>, of works: [Work] = []) {
    let same = Work.same(in: works)
    var links: [Node: [Node: Set<Link>]] = [:]
    for claim in claims {
      let work = Node.work(same[claim.work] ?? claim.work)
      links[work, default: [:]][claim.node, default: []].insert(claim)
      links[claim.node, default: [:]][work, default: []].insert(claim)
    }
    self.links = links
    self.same = same
  }

  private func known(_ node: Node) -> Node {
    guard case .work(let id) = node else { return node }
    return .work(same[id] ?? id)
  }

  public var nodes: Set<Node> { Set(links.keys) }

  /// What stands behind the line between two nodes.
  public func links(between one: Node, and other: Node) -> Set<Link> {
    links[known(one)]?[known(other)] ?? []
  }

  /// The nodes at most so many steps away, with the steps to each. The nearest are chosen first,
  /// and then those with the most lines to what is already there.
  public func around(_ start: Node, steps: Int, limit: Int) -> [Node: Int] {
    let start = known(start)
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

  /// The other works that share something with this one, and what they share.
  public func related(to work: Work.ID) -> [Work.ID: Set<Node>] {
    let start = known(.work(work))
    var shared: [Work.ID: Set<Node>] = [:]
    for between in (links[start] ?? [:]).keys {
      for case .work(let other) in (links[between] ?? [:]).keys where .work(other) != start {
        shared[other, default: []].insert(between)
      }
    }
    return shared
  }
}
