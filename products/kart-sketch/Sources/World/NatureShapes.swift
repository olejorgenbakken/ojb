import Foundation
import Shapes

extension Nature {
  /// Everything that is drawn, each a mesh of its own. A thing where a part moves or is left out by itself is
  /// more than one shape in the same place. What ends in `Far` is the same thing with fewer triangles.
  enum Shape: Int, CaseIterable {
    case fir, firSnow, firFar, firSnowFar
    case stoop, stoopSnow, stoopFar, stoopSnowFar
    case rock, rockSnow, rockFar, rockSnowFar
    case cairn, cairnSnow
    case hut, hutRoof, hutSnow, hutDoor, hutWindow
    case snowman, snowmanFace
    case fence, chevron, chevronArrow
    case pylon, cable, cabin, cabinSnow
    case puff, pole, bracket, sock, toe

    private var paint: (paint: Paint, material: Material, strokes: SIMD2<Float>) {
      switch self {
      case .fir, .firFar, .stoop, .stoopFar: (.copy, .leaves, [3, 1])
      case .rock, .rockFar: (.copy, .blanket, [3, 12])
      case .cairn: (.copy, .blanket, .one)
      case .firSnow, .firSnowFar, .stoopSnow, .stoopSnowFar, .rockSnow, .rockSnowFar, .cairnSnow, .hutSnow,
        .cabinSnow, .snowman, .puff:
        (.snow, .snow, .zero)
      case .hut: (.copy, .wood, .one)
      case .hutRoof: (.iron, .wood, .one)
      case .hutDoor, .fence, .bracket: (.skiWood, .wood, .one)
      case .hutWindow: (.lamp, .lamp, .one)
      case .snowmanFace, .pylon, .cable: (.iron, .iron, .one)
      case .chevron, .pole: (.indigo, .iron, .one)
      case .chevronArrow: (.lamp, .plain, .one)
      case .cabin: (.iron, .enamel, .one)
      case .sock, .toe: (.copy, .cloth, .one)
      }
    }

    /// The mesh in its colours, with light painted into it.
    var painted: Mesh {
      let (paint, material, strokes) = paint
      var mesh = mesh.painted(paint, material, glow: self == .hutWindow ? 0.9 : self == .chevronArrow ? 0.6 : 0, strokes: strokes)
        .baked(reach: 0.6)
      mesh.name = "\(self)"
      return mesh
    }

    private var mesh: Mesh {
      switch self {
      case .fir: Self.tree(sides: 10, stoop: 0, isSnow: false)
      case .firSnow: Self.tree(sides: 10, stoop: 0, isSnow: true)
      case .firFar: Self.tree(sides: 5, stoop: 0, isSnow: false)
      case .firSnowFar: Self.tree(sides: 5, stoop: 0, isSnow: true)
      case .stoop: Self.tree(sides: 10, stoop: 0.3, isSnow: false)
      case .stoopSnow: Self.tree(sides: 10, stoop: 0.3, isSnow: true)
      case .stoopFar: Self.tree(sides: 5, stoop: 0.3, isSnow: false)
      case .stoopSnowFar: Self.tree(sides: 5, stoop: 0.3, isSnow: true)
      case .rock: Self.rock(sides: 8, columns: 3, isSnow: false)
      case .rockSnow: Self.rock(sides: 8, columns: 3, isSnow: true)
      case .rockFar: Self.rock(sides: 6, columns: 1, isSnow: false)
      case .rockSnowFar: Self.rock(sides: 6, columns: 1, isSnow: true)
      case .cairn: Self.cairnMesh
      case .cairnSnow: .ball(sides: 8).placed([0.12, 2.42, 0], scale: [0.75, 0.4, 0.7])
      case .hut:
        .roundedBox(size: [3, 3, 2.8], radius: 0.25, steps: 1).placed([0, 1.2, 0]).bent(Self.crooked)
      case .hutRoof: Self.hutRoofMesh.bent(Self.crooked)
      case .hutSnow: Self.hutSnowMesh.bent(Self.crooked)
      case .hutDoor: Self.hutDoorMesh.bent(Self.crooked)
      case .hutWindow:
        .roundedBox(size: [0.7, 0.7, 0.2], radius: 0.15, steps: 1).placed([0.65, 1.45, -1.42])
          .bent(Self.crooked)
      case .snowman: Self.snowmanMesh
      case .snowmanFace: Self.snowmanFaceMesh
      case .fence: Self.fenceMesh
      case .chevron: Self.chevronMesh
      case .chevronArrow: Self.chevronArrowMesh
      case .pylon: Self.pylonMesh
      case .cable: .roundedBox(size: [0.25, 0.25, 1], radius: 0.05, steps: 1)
      case .cabin: Self.cabinMesh
      case .cabinSnow: .ball(sides: 8).placed([0, -1.5, 0], scale: [1.9, 0.8, 2.3])
      case .puff: .ball(sides: 8)
      case .pole: Self.poleMesh
      case .bracket: Self.bracketMesh
      case .sock: Self.sockMesh
      case .toe: .ball(sides: 8)
      }
    }

    /// Three round tiers on a trunk, 6 metres high, each with its own lump of snow. `stoop` bends the
    /// top over, as if the snow is too heavy for it.
    private static func tree(sides: Int, stoop: Float, isSnow: Bool) -> Mesh {
      var mesh = Mesh()
      if !isSnow { mesh.add(.turned([[0.3, -0.5], [0.24, 1.8]], sides: max(5, sides / 2))) }
      for tier in 0..<3 {
        let share = Float(tier)
        let radius = 1.75 - 0.43 * share
        let height = 2.5 - 0.25 * share
        // The snow lies a little outside the needles, and stops before their edge.
        let outline: [SIMD2<Float>]
        if isSnow {
          outline =
            sides > 6
            ? [
              [radius * 0.8, height * 0.13], [radius * 0.97, height * 0.24], [radius * 0.72, height * 0.55],
              [radius * 0.3, height * 0.98], [0, height * 1.08],
            ] : [[radius * 0.95, height * 0.17], [radius * 0.65, height * 0.65], [0, height * 1.08]]
        } else {
          outline =
            sides > 6
            ? [[0, height * 0.12], [radius * 0.86, 0], [radius, height * 0.1], [radius * 0.55, height * 0.6]]
            : [[radius * 0.3, 0], [radius, height * 0.05], [radius * 0.55, height * 0.6]]
        }
        // Only seen when the snow is gone. The other tiers end inside the one above.
        let tip: [SIMD2<Float>] = !isSnow && tier == 2 ? [[0, height * 0.98]] : []
        let bend = stoop * share
        mesh.add(
          .turned(outline + tip, sides: sides),
          at: Transform(
            at: [bend * share * 0.75, 1.3 + share * (1.45 - stoop * 0.7), 0], roll: -bend * 1.5))
      }
      return mesh
    }

    /// A pillar with a radius of 1 and its top at 0. It goes so deep that its foot is never seen.
    private static func rock(sides: Int, columns: Int, isSnow: Bool) -> Mesh {
      var mesh = Mesh()
      let places: [(x: Float, y: Float, z: Float, size: Float)] = [
        (0, 0, 0, 1), (0.75, -1.9, -0.45, 0.6), (-0.7, -4.2, -0.5, 0.5),
      ]
      for place in places.prefix(columns) {
        let outline: [SIMD2<Float>]
        if isSnow {
          outline =
            columns > 1
            ? [[0.85, -0.9], [1.16, -0.6], [1.14, -0.15], [0.8, 0.15], [0, 0.25]]
            : [[1.15, -0.7], [1, 0.05], [0, 0.25]]
        } else {
          outline =
            columns > 1
            ? [[0.9, -0.3], [0.72, -2.2], [0.95, -4.4], [0.85, -7], [1.3, -13], [2.2, -60]]
            : [[0.9, -0.3], [0.75, -2.5], [2.2, -60]]
        }
        mesh.add(
          .turned(outline, sides: sides),
          at: Transform(at: [place.x, place.y, place.z], turn: place.x, scale: [place.size, 1, place.size]))
      }
      return mesh.bent(worn)
    }

    /// Takes the roundness off a pillar. The rock and its snow are worn the same way, so they still fit.
    private static func worn(_ point: SIMD3<Float>) -> SIMD3<Float> {
      let angle = atan2(point.z, point.x)
      let out = 1 + 0.14 * sin(2 * angle + 1 + point.y * 0.2) + 0.08 * sin(3 * angle - point.y * 0.5)
      return [point.x * out + 0.12 * sin(point.y * 0.6), point.y, point.z * out]
    }

    /// Wider at the top than at the foot, and leaning more the higher it gets.
    private static func crooked(_ point: SIMD3<Float>) -> SIMD3<Float> {
      let out = 0.84 + 0.08 * point.y
      return [point.x * out + 0.02 * point.y * point.y, point.y, point.z * (0.95 + 0.02 * point.y)]
    }

    private static var cairnMesh: Mesh {
      var mesh = Mesh()
      let stone = Mesh.roundedBox(size: [1, 1, 1], radius: 0.36, steps: 1)
      mesh.add(stone, at: Transform(at: [0, 0.4, 0], turn: 0.4, roll: 0.08, scale: [1.9, 1.1, 1.6]))
      mesh.add(stone, at: Transform(at: [-0.1, 1.3, 0], turn: 1.1, roll: -0.12, scale: [1.3, 0.85, 1.2]))
      mesh.add(stone, at: Transform(at: [0.12, 2, 0], turn: 0.2, roll: 0.15, scale: [0.8, 0.7, 0.8]))
      return mesh
    }

    /// The gable is towards the player. The roof is half as wide again as the walls, and the chimney is
    /// too big for it.
    private static var hutRoofMesh: Mesh {
      var mesh = Mesh()
      let slab = Mesh.roundedBox(size: [2.9, 0.3, 3.8], radius: 0.12, steps: 1)
      for side in [Float(-1), 1] {
        mesh.add(slab, at: Transform(at: [side * 1.15, 3.05, 0], roll: -side * 0.62))
      }
      // The gable itself, between the walls and the roof.
      mesh.add(
        .roundedBox(size: [1.7, 1.7, 2.6], radius: 0.1, steps: 1),
        at: Transform(at: [0, 2.6, 0], roll: .pi / 4))
      mesh.add(
        .roundedBox(size: [0.9, 2.2, 0.9], radius: 0.15, steps: 1), at: Transform(at: [1, 3.9, 0.4], roll: -0.1))
      return mesh
    }

    private static var hutSnowMesh: Mesh {
      var mesh = Mesh()
      let slab = Mesh.roundedBox(size: [2.9, 0.6, 3.9], radius: 0.28, steps: 1)
      for side in [Float(-1), 1] {
        mesh.add(slab, at: Transform(at: [side * 1.3, 3.37, 0.05], roll: -side * 0.62))
      }
      mesh.add(
        .roundedBox(size: [1.15, 0.4, 1.15], radius: 0.18, steps: 1),
        at: Transform(at: [1.12, 5.05, 0.4], roll: -0.1))
      return mesh
    }

    /// The door, and the bars in the window.
    private static var hutDoorMesh: Mesh {
      var mesh = Mesh.roundedBox(size: [0.8, 1.6, 0.2], radius: 0.15, steps: 1).placed([-0.65, 0.8, -1.42])
      mesh.add(.roundedBox(size: [0.12, 0.8, 0.1], radius: 0.04, steps: 1).placed([0.65, 1.45, -1.54]))
      mesh.add(.roundedBox(size: [1, 0.14, 0.24], radius: 0.05, steps: 1).placed([0.65, 1.02, -1.5]))
      return mesh
    }

    /// Looks towards -z, as the huts do. The head is too small and sits a little to the side.
    private static var snowmanMesh: Mesh {
      var mesh = Mesh()
      mesh.add(.ball(sides: 10).placed([0, 0.75, 0], scale: [1.9, 1.7, 1.8]))
      mesh.add(.ball(sides: 10).placed([0.06, 1.95, 0], scale: [1.35, 1.25, 1.3]))
      mesh.add(.ball(sides: 10).placed([-0.04, 2.85, 0], scale: .one * 0.95))
      return mesh
    }

    /// A pail for a hat, eyes, a nose that is too long, and a stick for each arm.
    private static var snowmanFaceMesh: Mesh {
      var mesh = Mesh()
      mesh.add(
        .turned([[0, 0.65], [0.3, 0.65], [0.3, 0.65], [0.42, 0], [0.42, 0], [0, 0]], sides: 8),
        at: Transform(at: [-0.08, 3.12, 0.05], roll: 0.2))
      for side in [Float(-1), 1] {
        mesh.add(.ball(sides: 6).placed([side * 0.18 - 0.04, 2.95, -0.42], scale: .one * 0.17))
        mesh.add(
          log(1.3), at: Transform(at: [side * 1.1, 2.35, 0], roll: side * 0.6 - .pi / 2, scale: [0.7, 1, 0.7]))
      }
      mesh.add(.turned([[0.12, 0], [0, 0.75]], sides: 6), at: Transform(at: [-0.04, 2.8, -0.42], pitch: -.pi / 2))
      return mesh
    }

    /// Three metres along the track, on a post that is held by the side of the floor to the left.
    private static var fenceMesh: Mesh {
      var mesh = Mesh()
      mesh.add(log(3.2), at: Transform(at: [0, 0.45, 0], pitch: .pi / 2 + 0.04))
      mesh.add(log(3.2), at: Transform(at: [0, 0.95, 0], pitch: .pi / 2 - 0.05))
      mesh.add(.turned([[0.17, -1.8], [0.17, 1.15], [0.17, 1.15], [0, 1.25]], sides: 6))
      mesh.add(bracketMesh, at: Transform(scale: [-1.8, 1, 1]))
      return mesh
    }

    private static var chevronMesh: Mesh {
      var mesh = Mesh()
      mesh.add(.turned([[0.16, -1.8], [0.16, 1.6]], sides: 6))
      mesh.add(
        .roundedBox(size: [1.9, 1.3, 0.2], radius: 0.18, steps: 1), at: Transform(at: [0, 2, 0], roll: 0.06))
      return mesh
    }

    /// Points to the right, on the side towards the player.
    private static var chevronArrowMesh: Mesh {
      var mesh = Mesh()
      let bar = Mesh.roundedBox(size: [0.75, 0.28, 0.2], radius: 0.08, steps: 1)
      for side in [Float(-1), 1] {
        mesh.add(bar, at: Transform(at: [0.05, 2 + side * 0.2, -0.1], roll: -side * 0.75 + 0.06))
      }
      return mesh
    }

    /// A lift mast with one arm to each side, and the wheels under them. The cables hang at 11 metres.
    private static var pylonMesh: Mesh {
      var mesh = Mesh()
      mesh.add(.turned([[0.75, -1], [0.38, 11.4]], sides: 8))
      mesh.add(.roundedBox(size: [5, 0.5, 0.6], radius: 0.2, steps: 1).placed([0, 11.5, 0]))
      for side in [Float(-1), 1] {
        mesh.add(.roundedBox(size: [0.4, 0.5, 1.7], radius: 0.18, steps: 1).placed([side * 2.1, 11.1, 0]))
      }
      return mesh
    }

    /// Hangs from 0.
    private static var cabinMesh: Mesh {
      var mesh = Mesh()
      mesh.add(.roundedBox(size: [0.2, 1.7, 0.2], radius: 0.05, steps: 1).placed([0, -0.8, 0]))
      mesh.add(.roundedBox(size: [1.8, 1.8, 2.2], radius: 0.6, steps: 2).placed([0, -2.4, 0]))
      return mesh
    }

    /// Has a knob on top, and goes down to its bracket.
    private static var poleMesh: Mesh {
      var mesh = Mesh.turned([[0.13, -1.8], [0.13, 3.4]], sides: 8)
      mesh.add(.ball(sides: 8).placed([0, 3.5, 0], scale: [0.42, 0.42, 0.42]))
      return mesh
    }

    /// Holds a post out from the side of a floor: from the post at 0, and one metre to the right.
    private static var bracketMesh: Mesh {
      var mesh = Mesh()
      mesh.add(log(1), at: Transform(at: [0.5, -0.65, 0], roll: .pi / 2))
      mesh.add(log(1.35), at: Transform(at: [0.5, -1.15, 0], roll: 0.74 - .pi / 2))
      return mesh
    }

    /// Upright, with its middle at 0.
    private static func log(_ length: Float) -> Mesh {
      .turned([[0, -length / 2], [0.13, -length / 2], [0.13, length / 2], [0, length / 2]], sides: 6)
    }

    /// One ring of a wind sock, from 0 and half a metre to the right, a sixth narrower at its end.
    private static var sockMesh: Mesh {
      var mesh = Mesh()
      mesh.add(
        .turned([[0.95, 0], [1, 0.08], [0.88, 0.5], [0.83, 0.56]], sides: 10),
        at: Transform(roll: -.pi / 2))
      return mesh
    }
  }
}

extension Mesh {
  fileprivate func placed(_ place: SIMD3<Float>, scale: SIMD3<Float> = .one) -> Mesh {
    var mesh = Mesh()
    mesh.add(self, at: Transform(at: place, scale: scale))
    return mesh
  }

  /// Moves every point, and turns each normal as the surface around it was turned.
  fileprivate func bent(_ move: (SIMD3<Float>) -> SIMD3<Float>) -> Mesh {
    var mesh = self
    for index in vertices.indices {
      let (point, normal) = (vertices[index].position, vertices[index].normal)
      let along = normal.cross(abs(normal.y) < 0.9 ? [0, 1, 0] : [1, 0, 0]).normalized * 0.05
      let across = normal.cross(along)
      let moved = move(point)
      mesh.vertices[index].position = moved
      mesh.vertices[index].normal = (move(point + along) - moved).cross(move(point + across) - moved).normalized
    }
    return mesh
  }
}
