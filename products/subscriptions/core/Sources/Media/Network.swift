import Foundation

/// How the titles that are liked and disliked hang together, through those who made them and what
/// they are.
public struct Network: Equatable, Sendable {
  public struct Node: Equatable, Identifiable, Sendable {
    public enum Thing: Equatable, Sendable {
      case title(Work)
      case name(Lead)
    }

    public let id: String
    public let thing: Thing
    /// Those it has a line to, the ones with most lines first.
    public fileprivate(set) var near: [Node.ID] = []

    public var isTitle: Bool { if case .title = thing { true } else { false } }
  }

  /// A line, and all that the name is for the title.
  public struct Line: Equatable, Sendable {
    public let title: Node.ID
    public let name: Node.ID
    public fileprivate(set) var kinds: [Lead.Kind]
  }

  public private(set) var nodes: [Node] = []
  public private(set) var lines: [Line] = []
  private var places: [Node.ID: Int] = [:]

  public static let empty = Network([], isKept: { _, _ in false })

  public subscript(id: Node.ID) -> Node? { places[id].map { nodes[$0] } }

  public func line(between one: Node.ID, and other: Node.ID) -> Line? {
    lines.first { ($0.title, $0.name) == (one, other) || ($0.title, $0.name) == (other, one) }
  }

  /// - Parameters:
  ///   - parts: each title, and what it is made of.
  ///   - isKept: if a name is there also when it has only one title.
  init(_ parts: [(work: Work, leads: [Lead])], isKept: (Work, Lead) -> Bool) {
    var counts: [String: Int] = [:]
    var kept = Set<String>()
    for part in parts {
      for key in Set(part.leads.map(\.key)) { counts[key, default: 0] += 1 }
      for lead in part.leads where isKept(part.work, lead) { kept.insert(lead.key) }
    }
    for part in parts {
      // A name with one title ties nothing together, and neither does a title without a name.
      let leads = part.leads.filter { counts[$0.key, default: 0] > 1 || kept.contains($0.key) }
      if leads.isEmpty { continue }
      let title = Node(id: part.work.id, thing: .title(part.work))
      add(title)
      for lead in leads {
        add(Node(id: lead.key, thing: .name(lead)))
        if let last = lines.lastIndex(where: { $0.title == title.id && $0.name == lead.key }) {
          if !lines[last].kinds.contains(lead.kind) { lines[last].kinds.append(lead.kind) }
        } else {
          lines.append(Line(title: title.id, name: lead.key, kinds: [lead.kind]))
        }
      }
    }
    var near: [Node.ID: [Node.ID]] = [:]
    for line in lines {
      near[line.title, default: []].append(line.name)
      near[line.name, default: []].append(line.title)
    }
    for place in nodes.indices {
      nodes[place].near = (near[nodes[place].id] ?? []).enumerated().sorted { one, other in
        let left = near[one.element, default: []].count
        let right = near[other.element, default: []].count
        return (right, one.offset) < (left, other.offset)
      }.map(\.element)
    }
  }

  private mutating func add(_ node: Node) {
    guard places[node.id] == nil else { return }
    places[node.id] = nodes.count
    nodes.append(node)
  }
}

// MARK: Where they stand

extension Network {
  public struct Point: Equatable, Sendable {
    public var x: Double, y: Double

    public init(x: Double, y: Double) {
      self.x = x
      self.y = y
    }
  }

  /// Half the height of a poster, or of a circle. A name with more titles is larger.
  public static func radius(of node: Node) -> Double {
    node.isTitle ? 30 : min(30, 12 + 4 * Double(node.near.count).squareRoot())
  }

  /// A place for each. It is the same every time for the same network.
  ///
  /// - Parameter old: those that stand already, which stay where they are.
  public func layout(keeping old: [Node.ID: Point] = [:]) -> [Node.ID: Point] {
    var bodies = nodes.enumerated().map { place, node in
      // Out in a spiral, or beside one that it has a line to.
      let angle = Double(place) * 2.399963
      let beside = node.near.lazy.compactMap { old[$0] }.first
      let away = beside == nil ? 60 * Double(place).squareRoot() : 90
      let start = beside ?? Point(x: 0, y: 0)
      return Body(
        at: old[node.id]
          ?? Point(x: start.x + cos(angle) * away, y: start.y + sin(angle) * away),
        radius: Self.radius(of: node), isStill: old[node.id] != nil)
    }
    guard bodies.contains(where: { !$0.isStill }) else { return old }
    let pairs = lines.compactMap { line in
      places[line.title].flatMap { one in
        places[line.name].map { other in
          let fewest = min(nodes[one].near.count, nodes[other].near.count)
          return (one: one, other: other, pull: 0.11 / Double(fewest).squareRoot())
        }
      }
    }
    // Fewer rounds for many, so that it takes no longer than it has to.
    var heat = 1.0
    for _ in 0..<(nodes.count > 200 ? 160 : 300) {
      Self.push(&bodies, pairs, heat)
      heat *= 0.985
    }
    for _ in 0..<100 where Self.part(&bodies) {}
    Self.settle(&bodies)
    return Dictionary(uniqueKeysWithValues: zip(nodes.map(\.id), bodies.map(\.at)))
  }

  private struct Body {
    var at: Point
    let radius: Double
    let isStill: Bool
    var speed = Point(x: 0, y: 0)
  }

  /// Moves those that still lie on each other apart, and leaves room for a name between them.
  private static func part(_ bodies: inout [Body]) -> Bool {
    var hasMoved = false
    for one in bodies.indices {
      for other in (one + 1)..<max(one + 1, bodies.count) {
        let x = bodies[one].at.x - bodies[other].at.x
        let y = bodies[one].at.y - bodies[other].at.y
        let gap = bodies[one].radius + bodies[other].radius + 16
        let away = max(0.1, (x * x + y * y).squareRoot())
        if away >= gap || bodies[one].isStill && bodies[other].isStill { continue }
        hasMoved = true
        let isShared = !bodies[one].isStill && !bodies[other].isStill
        let step = (gap - away + 0.5) / away * (isShared ? 0.5 : 1)
        // Two on the very same spot go up and down.
        let up = x == 0 && y == 0 ? 0.1 : y
        if !bodies[one].isStill {
          bodies[one].at.x += x * step
          bodies[one].at.y += up * step
        }
        if !bodies[other].isStill {
          bodies[other].at.x -= x * step
          bodies[other].at.y -= up * step
        }
      }
    }
    return hasMoved
  }

  /// Those that are shut in between some that stand still cannot be pushed apart, so each of them
  /// goes to the nearest place that is free.
  private static func settle(_ bodies: inout [Body]) {
    func isFree(_ point: Point, _ place: Int, room: Double) -> Bool {
      bodies.indices.allSatisfy { other in
        let gap = bodies[place].radius + bodies[other].radius + room
        let x = point.x - bodies[other].at.x
        let y = point.y - bodies[other].at.y
        return other == place || x * x + y * y >= gap * gap
      }
    }
    for place in bodies.indices
    where !bodies[place].isStill && !isFree(bodies[place].at, place, room: 15) {
      let from = bodies[place].at
      var turn = 1.0
      while !isFree(bodies[place].at, place, room: 16) {
        // Out in a spiral, a little further for each turn.
        let away = 5 * turn.squareRoot()
        bodies[place].at = Point(
          x: from.x + cos(turn * 2.399963) * away, y: from.y + sin(turn * 2.399963) * away)
        turn += 1
      }
    }
  }

  /// All push each other away, lines pull together, and the middle pulls a little on them all.
  private static func push(
    _ bodies: inout [Body], _ pairs: [(one: Int, other: Int, pull: Double)], _ heat: Double
  ) {
    for one in bodies.indices {
      for other in (one + 1)..<max(one + 1, bodies.count) {
        var x = bodies[one].at.x - bodies[other].at.x
        var y = bodies[one].at.y - bodies[other].at.y
        if x * x + y * y > 250_000 { continue }
        if x * x + y * y < 1 { (x, y) = (Double(one - other) * 0.1, 0.1) }
        let away = max(1, (x * x + y * y).squareRoot())
        let gap = bodies[one].radius + bodies[other].radius + 40
        let force = heat * (2600 / (away * away) + max(0, gap - away) * 0.35) / away
        bodies[one].speed.x += x * force
        bodies[one].speed.y += y * force
        bodies[other].speed.x -= x * force
        bodies[other].speed.y -= y * force
      }
    }
    for pair in pairs {
      let x = bodies[pair.other].at.x - bodies[pair.one].at.x
      let y = bodies[pair.other].at.y - bodies[pair.one].at.y
      let away = max(1, (x * x + y * y).squareRoot())
      let rest = 60 + bodies[pair.one].radius + bodies[pair.other].radius
      let force = heat * (away - rest) * pair.pull / away
      bodies[pair.one].speed.x += x * force
      bodies[pair.one].speed.y += y * force
      bodies[pair.other].speed.x -= x * force
      bodies[pair.other].speed.y -= y * force
    }
    let count = Double(bodies.count)
    let middle = 0.06 / count.squareRoot() * min(1, 65 / count) * heat
    for place in bodies.indices {
      var body = bodies[place]
      // More from the sides, so that it fills a tall screen.
      body.speed.x = (body.speed.x - body.at.x * middle * 1.7) * 0.62
      body.speed.y = (body.speed.y - body.at.y * middle) * 0.62
      let speed = (body.speed.x * body.speed.x + body.speed.y * body.speed.y).squareRoot()
      if speed > 40 {
        body.speed.x *= 40 / speed
        body.speed.y *= 40 / speed
      }
      if !body.isStill {
        body.at.x += body.speed.x
        body.at.y += body.speed.y
      }
      bodies[place] = body
    }
  }
}

// MARK: From the library

extension Library {
  /// The last hundred that have an opinion, and are seen.
  private var tasted: [Title] {
    Array(
      titles.lazy.filter { $0.isSeen && $0.opinion != nil && Trakt.details(of: $0.work) != nil }
        .prefix(100))
  }

  /// - Parameters:
  ///   - kinds: which names there are.
  ///   - centre: the title of a page, and what it is made of. It need not be in the library, and all
  ///     its names are there.
  public func network(
    _ answers: [Question.ID: Answer], _ following: Following, of kinds: Set<Lead.Kind>,
    around centre: (work: Work, leads: [Lead])? = nil
  ) -> Network {
    let middle = centre.map { known($0.work)?.id ?? $0.work.id }
    let others = tasted.filter { $0.id != middle }.map {
      (
        work: $0.work,
        leads: parts(of: $0, answers) + (answers["series \($0.id)"]?.leads ?? [])
      )
    }
    let first = centre.map { [(work: known($0.work)?.work ?? $0.work, leads: $0.leads)] } ?? []
    let all = (first + others).map { part in
      (work: part.work, leads: part.leads.filter { kinds.contains($0.kind) })
    }
    return Network(all) { work, lead in work.id == middle || following[lead] != nil }
  }

  /// The name that ties the most liked titles together, to show first. Not an actor, since two films
  /// with the same one say little.
  public func bestTie(in network: Network) -> (lead: Lead, titles: Int)? {
    let ties = network.nodes.compactMap { node -> (lead: Lead, titles: Int)? in
      guard case .name(let lead) = node.thing,
        [.director, .creator, .writer, .cinematographer, .composer, .series].contains(lead.kind)
      else { return nil }
      let titles = node.near.count { id in
        self[id]?.opinion == .like
          && network.line(between: id, and: node.id)?.kinds.contains(lead.kind) == true
      }
      return titles > 1 ? (lead, titles) : nil
    }
    // The first of those that are alike, so that it is the same each time.
    return ties.enumerated().max {
      ($0.element.titles, -$0.offset) < ($1.element.titles, -$1.offset)
    }?.element
  }

  /// What to ask so that all of them have their names. The series of films are those that
  /// suggestions have found.
  public func networkToAsk(
    _ answers: [Question.ID: Answer], of kinds: Set<Lead.Kind>
  ) -> [Question] {
    tasted.map(\.work).flatMap { work in
      [
        kinds.contains(.actor) ? Question(.makers(work)) : nil,
        kinds.isDisjoint(with: [.genre, .subgenre, .country, .channel, .language])
          ? nil : Question(.groups(work)),
        kinds.contains(.studio) ? Question(.studios(work)) : nil,
      ].compactMap(\.self)
    }.filter { answers[$0.id] == nil }
  }
}
