import Driving
import Foundation
import Shapes

/// What stands where. It is decided once for each track, from its floors.
struct NaturePlaces {
  enum Kind {
    case fir, stoop, rock, cairn, hut, snowman, fence, chevron, pylon
  }

  struct Thing {
    var kind: Kind
    var foot: SIMD3<Float>
    var turn: Float
    var scale: SIMD3<Float>
    /// How far along the track it is, and which beat of its own it moves to.
    var z: Double
    var beat: Float
    /// What it takes from the place it is in.
    var paint: Paint
  }

  /// A cable between two masts, from one end to the other.
  struct Cable {
    var from: SIMD3<Float>
    var to: SIMD3<Float>
    var z: Double
  }

  /// What a stretch of the mountain is like, so that a player knows where they are.
  enum Stretch: CaseIterable {
    case forest, village, lift, bare
  }

  static let stretchLength = 170.0

  private(set) var things: [Thing] = []
  private(set) var cables: [Cable] = []
  private let path: Path
  private let length: Double
  private let view: OpenView
  private var dice: SeededRandom

  init(track: Track, path: Path) {
    self.path = path
    length = track.length
    view = OpenView(track: track, path: path)
    // The same track always gets the same mountain.
    dice = SeededRandom(state: track.floors.reduce(track.length.bitPattern) { ($0 &* 31) ^ $1.centre.x.bitPattern })
    let order = Stretch.allCases.shuffled(using: &dice)
    let count = Int((track.length + 100) / Self.stretchLength) + 1

    for bend in track.bends { addFence(along: bend, track) }
    for index in 0..<count where order[index % order.count] == .lift {
      addLift(from: Double(index) * Self.stretchLength, track)
    }
    // At a fork, a sign on each side says that there are two ways.
    if let fork = track.fork {
      let floor = track.floors[fork.leftFloor - 1]
      for side in [-1.0, 1] { addSign(beside: floor, side: side, pointing: side, z: floor.end - 14) }
    }
    // A pair of trees like a gate, where a long floor begins.
    for floor in track.floors where floor.size.z >= 40 && floor.start > 0 {
      for side in [-1.0, 1] {
        let x = floor.centre.x + side * (floor.size.x / 2 + 4.3)
        addRock([x, floor.top - 0.8, floor.start + 3], radius: 1.9, with: .forest)
      }
    }
    for index in 0..<count {
      for z in stride(from: Double(index) * Self.stretchLength, to: Double(index + 1) * Self.stretchLength, by: 7) {
        // The run always ends in a village, and nothing stands close beyond it, where the valley opens.
        let stretch = z > track.length - 50 ? .village : order[index % order.count]
        let top = (track.floors.last { $0.start <= z } ?? track.floors[0]).top
        // Out over a bend there is only air, so that the valley opens now and then.
        let bend = track.bends.first { $0.start - 10 < z && z < $0.end + 10 }
        for side in [-1.0, 1] {
          let isOpen = bend.map { $0.sharpest * side < 0 } ?? (z > track.length + 35)
          if !isOpen, chance(stretch.nearness) {
            addRock(
              [side * number(6.5, 14), top - number(0.5, 6), z + number(0, 7)],
              radius: number(1.4, 3), with: stretch)
          }
          if chance(stretch.farness) {
            addRock(
              [side * number(19, 62), top - number(2, 11), z + number(0, 7)],
              radius: number(3.5, 7), with: stretch)
          }
        }
      }
    }
  }

  private mutating func chance(_ share: Double) -> Bool { number(0, 1) < share }

  private mutating func number(_ low: Double, _ high: Double) -> Double {
    Double.random(in: low...high, using: &dice)
  }

  /// A pillar with something on it, unless it would be in the way.
  private mutating func addRock(_ onTrack: SIMD3<Double>, radius: Double, with stretch: Stretch) {
    let place = path.place(onTrack)
    let isWide = radius > 3
    let hasHut = stretch == .village && radius > 2 && chance(0.8)
    let hasCairn = !hasHut && !isWide && (stretch == .bare || stretch == .lift) && chance(0.6)
    let height = hasHut ? 5.6 : hasCairn ? 2.8 : 8
    guard view.isFree(place, radius: Float(max(radius * 1.2, 2)), height: Float(height)) else { return }
    for thing in things where thing.kind == .rock || thing.kind == .pylon {
      let away = thing.foot - place
      let least = Float(radius) + thing.scale.x
      if away.x * away.x + away.z * away.z < least * least { return }
    }
    // The wider ones are also stretched, so that their edge has the same size of lumps.
    add(.rock, place, z: onTrack.z, scale: SIMD3(Float(radius), radius > 3 ? 1.6 : 1, Float(radius)))
    if hasHut {
      // Towards the player, who then sees the door and the window.
      let turn = path.heading(at: onTrack.z) + Float(number(-0.45, 0.45))
      let shape = SIMD3<Float>(chance(0.5) ? 1 : -1, Float(number(0.9, 1.3)), 1)
      add(.hut, place, z: onTrack.z, turn: turn, scale: shape * Float(number(1, 1.15)))
    }
    if stretch == .village, !hasHut, !isWide, chance(0.4) {
      add(.snowman, place, z: onTrack.z, scale: .one * Float(number(0.8, 1)))
      return
    }
    if hasCairn {
      add(.cairn, place, z: onTrack.z, scale: .one * Float(number(0.8, 1.15)))
      return
    }
    let trees = isWide ? Int(number(3, 6)) : hasHut ? 0 : stretch == .forest ? Int(number(2, 3.99)) : 1
    let first = number(0, 2 * .pi)
    for index in 0..<trees {
      // In a ring near the edge, with the middle free for a hut.
      let angle = first + Double(index) * 2 * .pi / Double(trees) + number(-0.3, 0.3)
      let out = trees == 1 ? 0 : radius * (isWide ? 0.78 : 0.6)
      let foot = place + SIMD3(Float(cos(angle) * out), 0, Float(sin(angle) * out))
      let size = Float(number(0.6, 1.25)) * (isWide || trees == 1 ? 1 : 0.8)
      add(chance(0.3) ? .stoop : .fir, foot, z: onTrack.z, scale: [size, size * Float(number(0.9, 1.15)), size])
    }
  }

  private mutating func add(
    _ kind: Kind, _ foot: SIMD3<Float>, z: Double, turn: Float? = nil, scale: SIMD3<Float> = .one
  ) {
    let palette = Palette(at: z, of: length)
    let isTree = kind == .fir || kind == .stoop
    things.append(
      Thing(
        kind: kind, foot: foot, turn: turn ?? Float(number(0, 2 * .pi)), scale: scale, z: z,
        beat: Float(number(0, 2 * .pi)), paint: isTree ? palette.tree : palette.rock))
  }

  /// Along the outside, so that it can be seen from afar which way the track goes.
  private mutating func addFence(along bend: Bend, _ track: Track) {
    guard let floor = track.floors.last(where: { $0.start < bend.start }) else { return }
    let side = bend.sharpest > 0 ? -1.0 : 1
    let x = floor.centre.x + side * (floor.size.x / 2 + 1.3)
    let pieces = Int(bend.length / 3)
    for piece in 0...pieces {
      let z = bend.start + Double(piece) * 3
      let place = path.place([x, floor.top - 0.2, z])
      // Made for the right side, and mirrored for the left.
      add(.fence, place, z: z, turn: path.heading(at: z), scale: [Float(side), 1, 1])
      if piece % 5 == 2 { addSign(beside: floor, side: side, pointing: -side, z: z) }
    }
  }

  private mutating func addSign(beside floor: Box, side: Double, pointing: Double, z: Double) {
    let x = floor.centre.x + side * (floor.size.x / 2 + 1.8)
    // Half a turn would put the arrow on the back, so a mirror turns it to the left.
    add(
      .chevron, path.place([x, floor.top, z]), z: z, turn: path.heading(at: z), scale: [Float(pointing), 1, 1])
  }

  /// A lift that has stopped, along one side of the track.
  private mutating func addLift(from start: Double, _ track: Track) {
    let side = chance(0.5) ? 1.0 : -1
    var last: Thing?
    for z in stride(from: start, to: start + Self.stretchLength, by: 38) {
      let top = (track.floors.last { $0.start <= z } ?? track.floors[0]).top - 2
      let place = path.place([side * 17, top, z])
      guard view.isFree(place, radius: 3, height: 12) else {
        last = nil
        continue
      }
      add(.rock, place, z: z, scale: [2.2, 1, 2.2])
      let turn = path.heading(at: z)
      add(.pylon, place, z: z, turn: turn)
      let mast = things[things.count - 1]
      if let last {
        for arm in [Float(-2.1), 2.1] {
          cables.append(
            Cable(
              from: last.foot + [cos(last.turn) * arm, 11, -sin(last.turn) * arm],
              to: mast.foot + [cos(turn) * arm, 11, -sin(turn) * arm], z: z))
        }
      }
      last = mast
    }
  }
}

extension NaturePlaces.Stretch {
  /// How often something stands close to the track, and far to the side.
  fileprivate var nearness: Double {
    switch self {
    case .forest: 0.55
    case .village: 0.45
    case .lift: 0.3
    case .bare: 0.22
    }
  }
  fileprivate var farness: Double {
    switch self {
    case .forest: 0.75
    case .village: 0.45
    case .lift: 0.3
    case .bare: 0.12
    }
  }
}

/// What must stay open: the floors with some air around them, and the lines from the camera to the
/// edge to jump from and the floors to land on.
struct OpenView {
  private var floors: [(middle: SIMD3<Float>, reach: Float)] = []
  private var lines: [(from: SIMD3<Float>, to: SIMD3<Float>)] = []

  init(track: Track, path: Path) {
    for (index, floor) in track.floors.enumerated() {
      for z in stride(from: floor.start, through: floor.end, by: 2) {
        floors.append((path.place([floor.centre.x, floor.top, z]), Float(floor.size.x / 2) + 2))
      }
      let side = floor.size.x / 2
      var seen = [SIMD3(floor.centre.x - side, floor.top, floor.end), [floor.centre.x + side, floor.top, floor.end]]
      // Three, since the two ways of a fork count as one.
      for next in track.floors.dropFirst(index + 1).prefix(3) {
        for z in [next.start, min(next.end, next.start + 12)] {
          for side in [-1, 0, 1.0] { seen.append([next.centre.x + side * next.size.x / 2, next.top, z]) }
        }
      }
      let targets = seen.map(path.place)
      for z in stride(from: floor.start, through: floor.end + 8, by: 3) {
        // Where `Camera` is when the sled is in the middle of the floor.
        let eye = path.place([floor.centre.x * 0.7, floor.top + 5, z - 7])
        lines += targets.map { (eye, $0) }
      }
    }
  }

  /// Whether something round can stand here without being in the way.
  func isFree(_ foot: SIMD3<Float>, radius: Float, height: Float) -> Bool {
    for floor in floors {
      let away = foot - floor.middle
      let least = floor.reach + radius
      if away.x * away.x + away.z * away.z < least * least { return false }
    }
    return !lines.contains { from, to in
      let along = SIMD2(to.x - from.x, to.z - from.z)
      let there = SIMD2(foot.x - from.x, foot.z - from.z)
      let share = max(0, min(1, (along * there).sum() / max((along * along).sum(), 1e-6)))
      let away = there - along * share
      return (away * away).sum() < radius * radius && from.y + (to.y - from.y) * share < foot.y + height
    }
  }
}
