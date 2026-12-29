import Driving
import Shapes

// The outlines at the end of this file are taken from the road signs of the Finnish Transport Infrastructure
// Agency, github.com/finnishtransportagency/liikennemerkit, which are in the public domain under CC0 1.0. They
// follow the Vienna Convention on Road Signs and Signals. All else here is drawn for this game. Where a real
// sign is named, only what it shows is the same.

/// The pictures on the signs and the badges, in metres on a board that is one metre across. Those on a square or a
/// green board have their middle in the middle of it, and are 0.72 along the longest side, as on the real
/// ones. Those on a triangle are where they are on the real one. On the signs of the game itself a bolt is a
/// boost, a hexagon with a hole is nuts, four squares are parts, and an arrow is something that moves.
public enum Pictures {
  private static func draw(_ draw: (inout Pen) -> Void) -> Pen {
    var pen = Pen(width: 0.085)
    draw(&pen)
    return pen
  }

  /// In the middle of the board, and as large as a picture is.
  private static func centred(_ draw: (inout Pen) -> Void) -> Pen {
    let drawn = Self.draw(draw).shapes
    let points = drawn.joined()
    let low = points.reduce(SIMD2(repeating: .infinity)) { pointwiseMin($0, $1) }
    let high = points.reduce(SIMD2(repeating: -.infinity)) { pointwiseMax($0, $1) }
    let scale = 0.72 / (high - low).max()
    return Self.draw { pen in
      for shape in drawn { pen.fill(shape.map { ($0 - (low + high) / 2) * scale }) }
    }
  }

  /// To be filled together, as one path. Up is up.
  public static func shapes(of change: Change) -> [[SIMD2<Float>]] { drawing(of: change).shapes }
  public static func shapes(of road: RoadType) -> [[SIMD2<Float>]] { drawing(of: road).shapes }
  public static func shapes(of weather: Weather, in biome: Biome) -> [[SIMD2<Float>]] { drawing(of: weather, in: biome).shapes }
  static func mesh(of change: Change) -> Mesh { drawing(of: change).mesh }
  static func mesh(of road: RoadType) -> Mesh { drawing(of: road).mesh }
  static func mesh(of weather: Weather, in biome: Biome) -> Mesh { drawing(of: weather, in: biome).mesh }
  static func mesh(of daytime: Daytime) -> Mesh {
    centred { pen in
      switch daytime {
      case .night: night(&pen)
      case .morning: morning(&pen)
      case .midday: midday(&pen)
      case .evening: evening(&pen)
      }
    }.mesh
  }

  private static func nut(_ middle: SIMD2<Float>, _ radius: Float) -> [SIMD2<Float>] {
    stride(from: Float(30), to: 390, by: 60).map { middle + Pen.arc(.zero, [radius, radius], $0, $0 + 1)[0] }
  }

  // MARK: What more than one picture has

  private static func sun(_ pen: inout Pen, at middle: SIMD2<Float>, size: Float) {
    pen.disc(middle, 0.15 * size)
    for angle in stride(from: Float(0), to: 360, by: 45) {
      let ray = Pen.arc(.zero, [size, size], angle, angle + 1)[0]
      pen.bow([middle + ray * 0.25, middle + ray * 0.34], width: 0.07 * size)
    }
  }

  /// The shape without a line of `gap` through `middle`, which goes the way `along`. In up to two pieces.
  private static func cut(
    _ shape: [SIMD2<Float>], along: SIMD2<Float>, through middle: SIMD2<Float> = .zero, gap: Float
  ) -> [[SIMD2<Float>]] {
    let across = SIMD2(-along.y, along.x) / (along * along).sum().squareRoot()
    return [across, -across].map { across in
      zip(shape, shape.dropFirst() + shape.prefix(1)).flatMap { from, to -> [SIMD2<Float>] in
        let (one, two) = (((from - middle) * across).sum() - gap / 2, ((to - middle) * across).sum() - gap / 2)
        let kept = one >= 0 ? [from] : []
        return one * two < 0 ? kept + [from + (to - from) * one / (one - two)] : kept
      }
    }.filter { $0.count > 2 }
  }

  // MARK: The time of the day

  private static func night(_ pen: inout Pen) {
    // Between two arcs that meet in the horns, in slices.
    let steps = 24
    func at(_ middle: Float, _ radius: Float, _ from: Float, _ step: Int) -> SIMD2<Float> {
      let angle = from + (360 - 2 * from) * Float(step) / Float(steps)
      return Pen.arc([middle, 0], [radius, radius], angle, angle + 1)[0]
    }
    for step in 0..<steps {
      pen.fill([at(0.02, 0.33, 45, step), at(0.02, 0.33, 45, step + 1), at(0.17, 0.2466, 71.1, step + 1), at(0.17, 0.2466, 71.1, step)])
    }
  }

  /// The sun is on its way over the edge of the world.
  private static func morning(_ pen: inout Pen) {
    halfSun(&pen)
    pen.fill([[-0.12, -0.23], [0.12, -0.23], [0, -0.09]])
    pen.line([[0, -0.32], [0, -0.22]], width: 0.075)
  }

  private static func midday(_ pen: inout Pen) {
    sun(&pen, at: [0, 0.07], size: 0.86)
    pen.line([[-0.32, -0.33], [0.32, -0.33]], width: 0.075)
  }

  /// And under it.
  private static func evening(_ pen: inout Pen) {
    halfSun(&pen)
    pen.fill([[-0.12, -0.22], [0.12, -0.22], [0, -0.36]])
    pen.line([[0, -0.23], [0, -0.12]], width: 0.075)
  }

  private static func halfSun(_ pen: inout Pen) {
    pen.line([[-0.34, 0], [0.34, 0]], width: 0.075)
    pen.fill(Pen.arc([0, 0.085], [0.15, 0.14], 0, 180))
    for angle in [Float(15), 52, 90, 128, 165] {
      let ray = Pen.arc(.zero, [1, 1], angle, angle + 1)[0]
      pen.bow([ray * 0.235 + SIMD2(0, 0.075), ray * 0.29 + SIMD2(0, 0.075)], width: 0.065)
    }
  }

  private static func drawing(of change: Change) -> Pen {
    centred { pen in
      switch change {
      // Arrows ahead.
      case .turbo:
        for up in [Float(-0.26), -0.03, 0.2] { pen.line([[-0.24, up - 0.1], [0, up + 0.12], [0.24, up - 0.1]]) }
      // A steering wheel.
      case .steering:
        pen.ring(.zero, 0.3)
        pen.disc(.zero, 0.09)
        pen.line([[-0.3, 0], [0.3, 0]])
        pen.line([[0, 0], [0, -0.3]])
      case .springs:
        pen.line([[-0.22, 0.33], [0.22, 0.33]])
        pen.line([[-0.2, 0.2], [0.2, 0.1], [-0.2, 0], [0.2, -0.1], [-0.2, -0.2]])
        pen.line([[-0.22, -0.33], [0.22, -0.33]])
      // A jump, and one more from the air.
      case .airjump:
        pen.bow(Pen.arc([-0.17, -0.28], [0.14, 0.32], 180, 30))
        pen.bow(Pen.arc([0.12, -0.08], [0.17, 0.38], 175, 0))
        pen.fill([[0.16, -0.06], [0.42, -0.06], [0.29, -0.26]])
      case .wings:
        pen.line([[0, 0.28], [0, -0.28]], width: 0.12)
        for side in [Float(-1), 1] {
          pen.fill([[0, 0.14], [side * 0.38, 0.24], [side * 0.32, 0.02], [0, -0.12]])
        }
      // A wing over the back of a car.
      case .spoiler:
        pen.line([[-0.3, 0.2], [0.3, 0.2]], width: 0.13)
        for side in [Float(-1), 1] {
          pen.line([[side * 0.33, 0.3], [side * 0.33, 0.06]], width: 0.07)
          pen.line([[side * 0.14, 0.16], [side * 0.14, -0.08]], width: 0.07)
        }
        pen.fill([[-0.28, -0.08], [0.28, -0.08], [0.34, -0.3], [-0.34, -0.3]])
      case .catapult:
        pen.line([[-0.32, -0.3], [0.32, -0.3]])
        pen.line([[0.12, -0.28], [-0.24, 0.04]])
        pen.bow(Pen.arc([-0.04, -0.02], [0.24, 0.26], 150, 60))
        pen.disc([0.2, 0.18], 0.11)
      // A drop.
      case .splash:
        pen.disc([0, -0.1], 0.23)
        pen.fill([[-0.205, 0.005], [0, 0.36], [0.205, 0.005]])
      // A lamp that shines ahead.
      case .lamps:
        pen.fill(Pen.arc([-0.06, 0], [0.26, 0.26], 90, 270))
        for up in [Float(0.2), 0, -0.2] { pen.line([[0.08, up], [0.34, up * 1.25]]) }
      case .sail:
        pen.fill([[0.03, 0.34], [0.3, -0.08], [0.03, -0.08]])
        pen.fill([[-0.05, 0.22], [-0.05, -0.08], [-0.24, -0.08]])
        pen.fill([[-0.32, -0.16], [0.32, -0.16], [0.2, -0.34], [-0.2, -0.34]])
      // Sun over dunes.
      case .nomad:
        pen.disc([0.14, 0.2], 0.11)
        pen.fill([[-0.38, -0.3], [-0.12, 0.08], [0.16, -0.3]])
        pen.fill([[-0.02, -0.3], [0.18, -0.04], [0.38, -0.3]])
      // Down on the road, and ahead from there.
      case .piston:
        pen.line([[-0.3, -0.28], [0.3, -0.28]])
        pen.line([[-0.14, 0.32], [-0.14, -0.02]])
        pen.fill([[-0.3, 0.02], [0.02, 0.02], [-0.14, -0.2]])
        pen.line([[0.12, -0.12], [0.28, 0.06], [0.12, 0.24]])
      case .rocket:
        pen.fill([[-0.12, -0.12], [0.12, -0.12], [0.12, 0.14], [0, 0.36], [-0.12, 0.14]])
        for side in [Float(-1), 1] { pen.fill([[side * 0.14, 0.02], [side * 0.28, -0.2], [side * 0.14, -0.12]]) }
        pen.line([[0, -0.22], [0, -0.33]])
      // A nut with a piece on its way off.
      case .scrap:
        let corners = nut([-0.04, -0.04], 0.26)
        pen.line([(corners[0] + corners[5]) / 2, corners[5], corners[4], corners[3], corners[2], corners[1]], width: 0.14)
        pen.fill([[0.12, 0.34], [0.34, 0.3], [0.3, 0.1]])
      // Higher and higher.
      case .streak:
        for (index, x) in [Float(-0.27), -0.09, 0.09, 0.27].enumerated() {
          pen.line([[x, -0.28], [x, -0.18 + Float(index) * 0.16]], width: 0.11)
        }
      // A boost, and one more part.
      case .dynamo:
        pen.fill([[-0.05, 0.36], [-0.34, -0.06], [-0.12, -0.06]])
        pen.fill([[-0.21, -0.36], [0.08, 0.06], [-0.14, 0.06]])
        pen.line([[0.08, -0.18], [0.36, -0.18]], width: 0.1)
        pen.line([[0.22, -0.32], [0.22, -0.04]], width: 0.1)
      // The same again, weaker each time.
      case .echo:
        pen.disc([-0.24, 0], 0.09)
        for radius in [Float(0.22), 0.38, 0.54] { pen.bow(Pen.arc([-0.24, 0], [radius, radius], -40, 40)) }
      // A gate that opens for a nut.
      case .toll:
        pen.line([[-0.24, -0.32], [-0.24, 0.06]], width: 0.13)
        pen.line([[-0.24, 0.04], [0.3, 0.26]])
        pen.fill(from: nut([0.12, -0.16], 0.18), to: nut([0.12, -0.16], 0.08))
      // A pile of nuts.
      case .hoarder:
        for middle: SIMD2<Float> in [[0, 0.17], [-0.19, -0.16], [0.19, -0.16]] {
          pen.fill(from: nut(middle, 0.18), to: nut(middle, 0.08))
        }
      // One part left of four.
      case .brink:
        for middle: SIMD2<Float> in [[-0.18, 0.18], [0.18, 0.18], [0.18, -0.18]] {
          pen.fill(
            from: Pen.rounded([0.27, 0.27], radius: 0.03).map { $0 + middle },
            to: Pen.rounded([0.14, 0.14], radius: 0.001).map { $0 + middle })
        }
        pen.fill(Pen.rounded([0.27, 0.27], radius: 0.03).map { $0 - 0.18 })
      case .twin:
        for x in [Float(-0.17), 0.17] {
          pen.line([[x, -0.28], [x, 0.1]], width: 0.12)
          pen.fill([[x - 0.16, 0.06], [x, 0.34], [x + 0.16, 0.06]])
        }
      // Over a gap.
      case .hopper:
        pen.line([[-0.36, -0.28], [-0.12, -0.28]])
        pen.line([[0.12, -0.28], [0.36, -0.28]])
        pen.bow(Pen.arc([0, -0.1], [0.22, 0.36], 180, 20))
        pen.fill([[0.08, 0.04], [0.36, 0.04], [0.22, -0.17]])
      // A platform in the sights.
      case .homing:
        pen.ring(.zero, 0.24)
        pen.disc([0, 0], 0.08)
        for way: SIMD2<Float> in [[1, 0], [-1, 0], [0, 1], [0, -1]] { pen.line([way * 0.22, way * 0.36]) }
      // An hourglass.
      case .focus:
        pen.fill([[-0.24, 0.32], [0.24, 0.32], [0, 0]])
        pen.fill([[-0.24, -0.32], [0.24, -0.32], [0, 0]])
      // A telescope.
      case .scout:
        pen.line([[-0.28, -0.02], [0.02, 0.1]], width: 0.14)
        pen.line([[0.02, 0.1], [0.3, 0.22]], width: 0.24)
        pen.line([[-0.04, 0.04], [-0.18, -0.34]], width: 0.07)
        pen.line([[-0.04, 0.04], [0.12, -0.34]], width: 0.07)
      // Two that belong together.
      case .insight:
        for x in [Float(-0.14), 0.14] { pen.ring([x, 0], 0.19) }
      // Heavy rain.
      case .monsoon:
        for (index, x) in [Float(-0.24), -0.06, 0.12, 0.3].enumerated() {
          let shift: Float = index % 2 == 0 ? 0 : -0.08
          pen.line([[x, 0.32 + shift], [x - 0.08, 0.1 + shift]], width: 0.07)
          pen.line([[x - 0.06, -0.06 + shift], [x - 0.14, -0.26 + shift]], width: 0.07)
        }
      // A weight, crossed out.
      case .paper:
        pen.line([[-0.24, -0.28], [0.24, -0.28], [0.17, 0.08], [-0.17, 0.08]], isClosed: true)
        pen.ring([0, 0.17], 0.09, width: 0.06)
        pen.line([[-0.33, 0.33], [0.33, -0.33]])
      // A car from above, with a wheel gone.
      case .tripod:
        pen.line([[0, 0.24], [0, -0.24]], width: 0.18)
        pen.line([[-0.24, 0.19], [0.24, 0.19]], width: 0.06)
        pen.line([[0, -0.19], [0.24, -0.19]], width: 0.06)
        for wheel: SIMD2<Float> in [[-0.24, 0.19], [0.24, 0.19], [0.24, -0.19]] {
          pen.line([wheel + SIMD2(0, 0.08), wheel - SIMD2(0, 0.08)], width: 0.13)
        }
      case .shelter: pen.trace(Outlines.shelter)
      case .towing: pen.trace(Outlines.towing)
      case .garage: pen.trace(Outlines.garage)
      case .ferry: pen.trace(Outlines.ferry)
      case .highway: pen.trace(Outlines.highway)
      case .fuel: pen.trace(Outlines.fuel)
      case .chains: pen.trace(Outlines.chains)
      // A road with a lane straight ahead to a bed of gravel, as on the Swiss and French signs for it.
      case .escape:
        pen.trace([
          """
          210 -360 210 60 110 60 110 -90 92 -39 72 12 50 62 26 112 -1 162 -30 212 -61 262 -94 311 -130 360 \
          -330 360 -274 297 -223 234 -177 172 -136 111 -99 50 -68 -10 -41 -70 -19 -129 -2 -188 10 -246 18 -303 \
          20 -360
          """
        ])
        for row in 0..<5 {
          for column in 0..<3 where (row + column).isMultiple(of: 2) {
            let low = SIMD2(Float(column), Float(row)) * 0.066 + [0.061, 0.06]
            pen.fill([low, low + [0.066, 0], low + 0.066, low + [0, 0.066]])
          }
        }
      case .ramp: pen.trace(Outlines.ramp)
      // A tower and a wall, as on the British and Hungarian signs for one.
      case .castle:
        pen.trace([
          """
          -260 -360 -170 -360 -170 -230 -150 -185 -110 -165 -70 -185 -50 -230 -50 -360 350 -360 350 20 280 20 \
          280 -50 230 -50 230 20 160 20 160 -50 110 -50 110 20 40 20 40 170 90 170 90 360 20 360 20 280 -20 280 \
          -20 360 -90 360 -90 280 -110 280 -110 130 -80 105 -80 20 -140 20 -140 105 -110 130 -110 280 -130 280 \
          -130 360 -200 360 -200 280 -240 280 -240 360 -310 360 -310 170 -260 170
          """
        ])
      case .circuit: pen.trace(Outlines.circuit)
      }
    }
  }

  private static func drawing(of road: RoadType) -> Pen {
    switch road {
    case .road: centred { $0.trace(Outlines.road) }
    case .easy: centred { $0.trace(Outlines.easy) }
    case .bends: draw { $0.trace(Outlines.bends) }
    case .bumps: draw { $0.trace(Outlines.bumps) }
    case .slope: draw { $0.trace(Outlines.slope) }
    case .narrow: draw { $0.trace(Outlines.narrow) }
    case .hard: draw { $0.trace(Outlines.hard) }
    }
  }

  private static func drawing(of weather: Weather, in biome: Biome) -> Pen {
    if weather.contains(.rain), biome == .peaks {
      draw { flake(&$0) }
    } else if weather.contains(.rain) {
      draw { $0.trace(Outlines.rain) }
    } else if weather.contains(.dust) {
      draw { $0.trace(Outlines.dust) }
    } else if weather.contains(.windy) {
      draw { $0.trace(Outlines.windy) }
    } else {
      centred { noWeather(&$0) }
    }
  }

  /// Snow or ice, as on the German sign for it: three bars that cross, with two angles on each arm.
  private static func flake(_ pen: inout Pen) {
    for angle in stride(from: Float(30), to: 390, by: 60) {
      let way = Pen.arc(.zero, [1, 1], angle, angle + 1)[0]
      let across = SIMD2(-way.y, way.x)
      func at(_ out: Float, _ side: Float) -> SIMD2<Float> { [0, -0.084] + way * out + across * side }
      pen.fill([at(0, -0.022), at(0.242, -0.022), at(0.242, 0.022), at(0, 0.022)])
      for out in [Float(0.085), 0.155] {
        for side in [Float(-1), 1] {
          pen.fill([at(out, 0), at(out + 0.05, 0), at(out + 0.08, side * 0.06), at(out + 0.03, side * 0.06)])
        }
      }
    }
  }

  /// A cloud, struck out as on the signs for the end of something.
  private static func noWeather(_ pen: inout Pen) {
    let slash: [SIMD2<Float>] = [[-0.3, -0.33], [0.3, 0.33]]
    var cloud = Pen(width: 0)
    cloud.disc([-0.2, -0.07], 0.15)
    cloud.disc([0, 0.07], 0.2)
    cloud.disc([0.2, -0.07], 0.15)
    cloud.fill([[-0.2, -0.22], [0.2, -0.22], [0.2, 0], [-0.2, 0]])
    for piece in cloud.shapes.flatMap({ cut($0, along: slash[1] - slash[0], gap: 0.2) }) { pen.fill(piece) }
    pen.line(slash, width: 0.09)
  }
}

extension Pen {
  fileprivate mutating func ring(_ middle: SIMD2<Float>, _ radius: Float, width: Float = 0.085) {
    let (outer, inner) = (radius + width / 2, radius - width / 2)
    fill(from: Self.arc(middle, [outer, outer], 0, 360), to: Self.arc(middle, [inner, inner], 0, 360))
  }

  /// A line that bends a little at a time, or not at all, with fewer triangles than `line`.
  fileprivate mutating func bow(_ points: [SIMD2<Float>], width: Float = 0.085) {
    func side(_ index: Int) -> SIMD2<Float> {
      let along = points[min(index + 1, points.count - 1)] - points[max(index - 1, 0)]
      return SIMD2(-along.y, along.x) / (along * along).sum().squareRoot() * width / 2
    }
    for index in points.indices.dropLast() {
      let (from, to) = (points[index], points[index + 1])
      fill([from + side(index), to + side(index + 1), to - side(index + 1), from - side(index)])
    }
    // Half a disc at each end.
    for (index, way) in [(0, Float(-1)), (points.count - 1, 1)] {
      let side = side(index)
      fill(Self.arc(.zero, [1, 1], 0, 180).map { points[index] + side * $0.x + SIMD2(side.y, -side.x) * $0.y * way })
    }
  }

  /// What is between two outlines with as many corners.
  fileprivate mutating func fill(from outer: [SIMD2<Float>], to inner: [SIMD2<Float>]) {
    for index in outer.indices {
      let next = (index + 1) % outer.count
      if outer[index] != outer[next] { fill([outer[index], outer[next], inner[next], inner[index]]) }
    }
  }

  /// Fills outlines that may bulge inwards, as triangles. One with a hole goes in to it and back the same way.
  fileprivate mutating func trace(_ outlines: [String]) {
    for outline in outlines {
      let numbers = outline.split { $0 == " " || $0 == "\n" }.map { Float($0)! / 1000 }
      var rest = stride(from: 0, to: numbers.count, by: 2).map { SIMD2(numbers[$0], numbers[$0 + 1]) }
      func turn(_ a: SIMD2<Float>, _ b: SIMD2<Float>, _ c: SIMD2<Float>) -> Float {
        (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)
      }
      // A corner that bulges outwards, with none of the others in it, can be cut off.
      while rest.count > 2 {
        let count = rest.count
        let ear = rest.indices.first { index in
          let (a, b, c) = (rest[(index + count - 1) % count], rest[index], rest[(index + 1) % count])
          return turn(a, b, c) >= 0
            && !rest.contains { point in
              point != a && point != b && point != c && turn(a, b, point) >= 0 && turn(b, c, point) >= 0
                && turn(c, a, point) >= 0
            }
        }
        guard let ear else { break }
        let corners = [rest[(ear + count - 1) % count], rest[ear], rest[(ear + 1) % count]]
        if turn(corners[0], corners[1], corners[2]) > 0 { fill(corners) }
        rest.remove(at: ear)
      }
      assert(rest.count < 3, "An outline crosses itself")
    }
  }
}

/// Outlines in thousandths of a metre, x and y after each other. Those with a number are the shapes of that
/// Finnish sign.
private enum Outlines {
  /// A parking garage: F46.2.
  static let shelter = [
    "-372 182 0 302 372 182 372 245 0 365 -372 245",
    """
    69 -142 112 -131 148 -110 178 -79 198 -42 208 0 108 11 102 -10 90 -27 72 -38 56 -41 -93 -41 -93 70 63 69 87 \
    58 98 47 105 33 108 11 208 0 205 46 196 75 173 114 152 135 127 152 83 168 52 171 -194 171 -194 -365 -93 -365 \
    -93 -142
    """,
  ]
  /// A tow truck with a car: I13.
  static let towing = [
    """
    344 17 329 9 345 -34 341 -36 277 -17 276 -14 262 -12 186 9 186 14 224 37 272 24 262 -12 276 -14 284 18 289 \
    20 329 9 344 17 219 52 159 20 99 36 88 36 78 27 69 -4 71 -7 88 -12 102 2 113 5 125 4 133 1 142 -8 148 -19 \
    149 -29 299 -71 313 -57 324 -54 336 -55 344 -59 353 -67 359 -78 360 -88 376 -92 390 -45
    """,
    """
    347 -74 341 -67 332 -64 322 -64 313 -67 307 -74 303 -83 303 -93 307 -101 313 -108 322 -112 332 -112 341 -108 \
    347 -101 351 -93 351 -83
    """,
    """
    -356 -66 -354 -50 -345 -30 -329 -15 -308 -8 -285 -9 -261 -22 -246 -44 -242 -67 -112 -67 -108 -44 -97 -26 -74 \
    -10 -52 -7 -30 -13 -13 -26 -1 -44 2 -67 28 -67 28 24 -154 24 -80 98 49 98 49 -67 134 -67 134 -52 120 -52 135 \
    -44 139 -36 140 -26 137 -17 130 -8 118 -4 109 -5 96 -15 92 -31 99 -46 112 -52 63 -52 63 112 -85 112 -211 24 \
    -234 24 -234 101 -362 101 -390 24 -361 24 -345 75 -279 75 -279 24 -361 24 -390 24 -390 -67
    """,
    """
    -24 -27 -40 -18 -60 -16 -78 -21 -92 -33 -101 -49 -103 -69 -97 -87 -85 -101 -69 -110 -50 -112 -32 -106 -17 \
    -95 -9 -78 -7 -59 -12 -41
    """,
    """
    -262 -33 -276 -21 -294 -16 -313 -18 -330 -27 -342 -41 -347 -59 -345 -78 -336 -95 -322 -106 -304 -112 -285 \
    -110 -268 -101 -257 -87 -251 -69 -253 -49
    """,
  ]
  /// A car ferry: F40.
  static let ferry = [
    """
    370 -158 348 -172 326 -181 302 -187 278 -189 253 -187 229 -181 207 -172 185 -158 152 -177 129 -184 105 -188 \
    68 -187 45 -181 22 -172 0 -158 -33 -177 -56 -184 -80 -188 -117 -187 -140 -181 -163 -172 -185 -158 -206 -172 \
    -229 -181 -253 -187 -289 -188 -313 -184 -337 -177 -370 -158 -370 -189 -337 -207 -314 -215 -289 -218 -253 \
    -217 -229 -211 -206 -202 -185 -189 -152 -207 -129 -215 -105 -218 -68 -217 -44 -211 -21 -202 0 -189 22 -202 \
    45 -211 68 -217 105 -218 129 -215 152 -207 185 -189 207 -202 229 -211 253 -217 290 -218 314 -215 337 -207 \
    370 -189
    """,
    """
    -269 -158 -225 -149 -185 -128 -152 -147 -129 -154 -105 -158 -68 -157 -44 -151 -21 -141 0 -128 33 -147 56 \
    -154 80 -158 117 -157 141 -151 164 -141 185 -128 207 -141 241 -154 278 -158 314 -154 348 -141 370 -128 370 \
    -23 341 -23 325 7 -89 7 -80 38 309 38 292 68 258 68 258 143 196 143 153 68 -36 68 -62 95 -37 167 -5 167 -5 \
    188 -30 188 -20 219 -36 219 -108 95 -175 95 -204 38 -141 38 -158 7 -219 7 -235 -23 -370 -23 -282 -158
    """,
  ]
  /// A motorway: F37.
  static let highway = [
    "281 97 -281 97 -281 51 -187 51 -199 10 -141 10 -158 51 158 51 141 10 199 10 187 51 281 51",
    "19 -10 29 -360 140 -360 98 -10",
    "83 117 53 360 8 360 15 117",
    "-83 117 -15 117 -8 360 -53 360",
    "-98 -10 -140 -360 -29 -360 -19 -10",
  ]
  /// A pump: G11.1.
  static let fuel = [
    """
    302 210 294 226 278 243 261 251 242 254 234 190 234 81 61 81 61 190 234 190 242 254 242 284 235 307 220 326 \
    198 337 180 340 -173 340 -302 -143 -305 -169 -303 -194 -296 -218 -277 -250 -250 -275 -228 -288 -203 -296 \
    -177 -298 -152 -296 -128 -289 -150 -230 -175 -236 -201 -231 -222 -218 -237 -197 -242 -172 -125 277 54 277 54 \
    253 29 248 9 235 -4 215 -9 190 -63 190 -111 143 -111 -166 -115 -194 -129 -216 -150 -230 -128 -289 -96 -270 \
    -78 -253 -59 -221 -48 -182 -48 88 -8 88 -8 -340 305 -340 305 191
    """,
  ]
  /// A workshop, as on the Mexican sign for car repair.
  static let garage = [
    """
    -116 -190 190 116 209 111 233 108 258 111 281 118 303 129 322 145 337 164 349 186 356 209 358 233 356 258 \
    349 281 330 311 283 210 245 193 194 216 183 257 231 358 209 356 186 349 164 337 145 322 129 303 118 281 111 \
    258 108 233 111 209 116 190 -190 -116 -209 -111 -233 -108 -258 -111 -281 -118 -303 -129 -322 -145 -337 -164 \
    -349 -186 -356 -209 -358 -233 -356 -258 -349 -281 -330 -311 -283 -210 -245 -193 -194 -216 -183 -257 -231 \
    -358 -209 -356 -186 -349 -164 -337 -145 -322 -129 -303 -118 -281 -111 -258 -108 -233 -111 -209
    """,
  ]
  /// A tyre with snow chains, as on the Swiss and French signs for them.
  static let chains = [
    "275 -94 300 -109 307 -63 310 0 307 63 300 109 275 94 273 84 263 73 263 -73 273 -84",
    "215 -301 235 -276 261 -231 290 -152 294 -136 261 -116 252 -118 201 -224 205 -237 199 -253",
    "252 118 261 116 294 136 282 180 261 231 235 276 215 301 199 253 205 237 201 224",
    """
    -37 10 -35 0 15 0 21 73 40 134 48 151 67 176 89 188 100 190 111 188 133 176 152 151 160 134 179 73 185 0 179 \
    -73 160 -134 152 -151 133 -176 111 -188 89 -188 67 -176 48 -151 40 -134 21 -73 15 0 -35 0 -37 -10 -42 -18 \
    -14 -152 -5 -158 1 -166 2 -181 67 -246 82 -246 89 -251 156 -231 162 -219 177 -212 229 -107 225 -94 227 -84 \
    237 -73 237 73 227 84 225 94 229 107 177 212 162 219 156 231 89 251 82 246 67 246 2 181 1 166 -5 158 -14 152 \
    -42 18
    """,
    "96 276 163 255 174 261 194 321 172 338 136 355 118 359 76 360 83 292 90 287",
    "83 -292 76 -360 118 -359 136 -355 172 -338 194 -321 174 -261 163 -255 96 -276 90 -287",
    "-49 -237 -45 -244 -23 -279 3 -308 30 -330 40 -336 52 -339 57 -289 49 -279 48 -264 -17 -200 -24 -201",
    "-24 201 -17 200 48 264 49 279 57 289 52 339 40 336 27 328 0 305 -25 275 -49 237",
    "-126 325 1 354 1 360 -118 359 -154 348 -186 328 -185 325",
    "-102 -304 -8 -325 -6 -322 -35 -289 -60 -251",
    "-60 251 -38 285 -6 322 -8 325 -102 304",
    "-80 13 -68 24 -39 157 -45 166 -47 176 -45 186 -62 210 -77 168 -90 119 -98 68 -102 13",
    "-102 -13 -99 -56 -85 -141 -62 -210 -45 -186 -47 -176 -45 -166 -39 -157 -68 -24 -80 -13",
    "-221 136 -80 234 -131 299 -217 299 -235 276 -261 231 -294 136",
    "-131 -299 -80 -234 -221 -136 -294 -136 -282 -180 -261 -231 -248 -255 -217 -299",
    "-154 -348 -117 -359 -116 -350 -111 -344 -81 -342 -80 -335 -126 -325 -185 -325 -186 -328",
    "-198 -121 -88 -197 -85 -195 -108 -111 -117 -31 -119 -30",
    "-109 105 -98 156 -85 195 -88 197 -198 121 -119 30 -117 31",
    "-223 -110 -129 -2 -129 2 -223 110 -300 110 -307 63 -310 0 -300 -110",
  ]
  /// The car of A3.2, on its way off a ramp.
  static let ramp = [
    "105 -92 -315 -282 105 -282",
    """
    -102 50 -119 50 -134 43 -146 30 -151 15 -151 -1 -144 -17 -131 -28 -116 -34 -100 -34 -84 -27 -73 -14 -67 1 \
    -67 18 -74 33 -87 45
    """,
    """
    -197 -8 -189 -11 -166 -1 -167 15 -161 34 -150 50 -134 62 -118 66 -97 65 -77 56 -65 44 184 155 183 171 188 \
    190 199 206 215 217 231 222 253 221 272 212 285 200 313 212 315 219 292 269 283 278 272 282 253 280 153 235 \
    40 277 36 249 108 219 110 210 -11 155 -16 155 -42 210 -63 202 -39 149 -40 142 -147 94 -154 95 -156 102 -137 \
    174 -70 204 -63 202 -42 210 -42 215 31 249 36 249 40 277 -164 186 -228 66
    """,
    """
    243 206 227 204 212 196 202 182 197 166 199 150 208 136 221 125 237 121 254 123 268 131 279 145 283 161 281 \
    177 272 192 259 202
    """,
  ]
  /// A racing car, as on the Mexican sign for a racing track.
  static let circuit = [
    """
    110 -15 45 2 30 -22 -65 -22 -74 42 -105 60 -182 18 -159 1 -145 -15 -135 -34 -129 -54 -127 -75 -129 -96 -135 \
    -116 -145 -135 120 -135 110 -108 110 -72 124 -39 135 -25
    """,
    "280 -135 360 -135 360 -112 291 -85 290 -108",
    "-332 86 -332 104 -360 104 -360 58 -322 58 -318 0 -312 0 -288 19 -288 58 -255 58 -255 86",
    """
    -197 -154 -180 -144 -166 -130 -156 -113 -149 -95 -147 -75 -149 -55 -156 -37 -166 -20 -180 -6 -197 4 -215 11 \
    -235 13 -255 11 -273 4 -290 -6 -304 -20 -314 -37 -321 -55 -323 -75 -321 -95 -314 -113 -304 -130 -290 -144 \
    -273 -154 -255 -161 -235 -163 -235 -130 -252 -127 -267 -119 -279 -107 -287 -92 -290 -75 -287 -58 -279 -43 \
    -267 -31 -252 -23 -235 -20 -218 -23 -203 -31 -191 -43 -183 -58 -180 -75 -183 -92 -191 -107 -203 -119 -218 \
    -127 -235 -130 -235 -163 -215 -161
    """,
    """
    -223 -104 -213 -97 -206 -87 -203 -75 -206 -63 -213 -53 -223 -46 -235 -43 -247 -46 -257 -53 -264 -63 -267 -75 \
    -264 -87 -257 -97 -247 -104 -235 -107
    """,
    """
    257 -136 266 -122 271 -106 273 -90 271 -74 266 -58 257 -44 246 -33 232 -24 216 -19 200 -17 184 -19 168 -24 \
    154 -33 143 -44 134 -58 129 -74 127 -90 129 -106 134 -122 143 -136 154 -147 168 -156 184 -161 200 -163 200 \
    -135 186 -133 173 -127 163 -117 157 -104 155 -90 157 -76 163 -63 173 -53 186 -47 200 -45 214 -47 227 -53 237 \
    -63 243 -76 245 -90 243 -104 237 -117 227 -127 214 -133 200 -135 200 -163 216 -161 232 -156 246 -147
    """,
    """
    224 -100 226 -90 224 -80 219 -71 210 -66 200 -64 190 -66 181 -71 176 -80 174 -90 176 -100 181 -109 190 -114 \
    200 -116 210 -114 219 -109
    """,
    "25 36 21 47 14 56 -6 67 -18 69 -41 63 -57 46 -61 36 -61 12 -57 1 -50 -8 -30 -19 -6 -19 5 -15 21 2 25 12",
  ]
  /// A road for motor vehicles: E17.
  static let road = [
    """
    293 -274 301 -285 315 -289 361 -288 371 -283 378 -274 380 -167 394 -158 400 -145 400 -5 349 -5 353 -27 349 \
    -49 337 -67 319 -79 297 -83 275 -79 257 -67 245 -49 241 -27 192 -16 192 -44 192 -71 188 -74 -188 -74 -191 \
    -71 -191 -44 192 -44 192 -16 -191 -16 -241 -17 -241 -39 -249 -59 -264 -74 -284 -83 -306 -83 -326 -74 -341 \
    -59 -350 -39 -350 -17 -341 3 -326 18 -306 26 -284 26 -264 18 -249 3 -241 -17 -191 -16 -191 11 -188 14 188 14 \
    192 11 192 -16 241 -27 245 -5 257 12 275 24 297 29 319 24 337 12 349 -5 400 -5 393 23 349 99 307 77 -307 77 \
    -242 228 -237 235 -228 240 224 241 235 236 242 228 307 77 349 99 280 260 270 274 253 285 236 289 -236 289 \
    -253 285 -270 274 -280 260 -349 100 -391 27 -399 5 -400 -145 -394 -158 -380 -167 -380 -267 -373 -282 -358 \
    -288 -315 -289 -306 -287 -296 -280 -291 -267 -291 -175 291 -175
    """,
  ]
  /// A one-way street: E14.1.
  static let easy = [
    "0 350 -146 204 -146 100 -42 205 -42 -350 42 -350 42 205 146 100 146 204",
  ]
  /// Several bends: A2.1.
  static let bends = [
    """
    16 -47 -144 40 -166 44 -187 41 -207 32 -223 18 -236 -4 -241 -28 -241 -359 -175 -292 -108 -359 -108 -130 38 \
    -211 60 -218 81 -220 109 -212 126 -199 140 -181 146 -166 149 -147 149 161 83 227 16 161
    """,
  ]
  /// An uneven road: A9.
  static let bumps = [
    """
    -3 -259 -22 -255 -41 -239 -62 -215 -102 -157 -140 -120 -157 -111 -184 -103 -211 -102 -230 -105 -256 -116 \
    -280 -137 -308 -172 -332 -217 -400 -218 -400 -367 399 -367 399 -218 332 -217 308 -172 280 -137 256 -116 230 \
    -105 211 -102 184 -103 157 -111 140 -120 101 -157 59 -218 37 -242 19 -256
    """,
  ]
  /// A steep descent: A3.2.
  static let slope = [
    """
    195 -247 219 -247 233 -239 243 -227 247 -215 248 -202 243 -187 233 -174 222 -168 206 -165 194 -167 180 -174 \
    169 -187 164 -202 166 -219 174 -233 185 -243 -147 -102 -135 -103 -119 -98 -107 -88 -99 -73 -97 -61 -100 -45 \
    -109 -31 -123 -22 -139 -19 -151 -21 -166 -29 -176 -41 -181 -57 -180 -69 -174 -84 -163 -95 -314 -31 -518 -384 \
    518 -384
    """,
    """
    -177 63 -209 -9 -206 -17 -183 -27 -172 -15 -155 -6 -136 -3 -117 -7 -103 -15 -90 -32 -83 -52 -83 -69 162 -172 \
    173 -161 190 -152 209 -149 228 -153 242 -161 256 -177 262 -198 262 -214 289 -226 296 -223 316 -173 316 -161 \
    312 -150 298 -139 199 -96 153 12 130 -1 157 -75 155 -81 149 -82 30 -32 28 -25 9 -17 3 -20 -103 24 -106 30 \
    -103 35 -39 70 28 43 30 35 9 -17 28 -25 52 28 58 29 130 -1 153 12 -48 97
    """,
  ]
  /// A road that narrows: A4.
  static let narrow = [
    "116 -167 116 -367 233 -367 233 -118 149 -18 149 215 33 215 33 -68",
    "-150 215 -150 -18 -233 -118 -233 -367 -117 -367 -117 -167 -33 -68 -33 215",
  ]
  /// Other danger: A33.
  static let hard = [
    """
    57 -271 48 -250 32 -234 12 -225 -12 -225 -33 -234 -48 -250 -57 -271 -57 -294 -48 -315 -33 -331 -12 -339 12 \
    -339 32 -331 48 -315 57 -294
    """,
    """
    -29 -135 -23 -153 -14 -160 -3 -164 9 -163 18 -157 26 -149 29 -138 58 269 55 286 44 306 27 320 5 326 -18 323 \
    -37 313 -51 296 -58 275
    """,
  ]
  /// A slippery road: A13.
  static let rain = [
    """
    27 -167 -42 -173 -105 -185 -134 -195 -138 -205 -132 -211 -72 -226 188 -258 244 -269 265 -280 266 -285 262 \
    -290 219 -310 83 -359 305 -359 360 -311 375 -292 375 -281 368 -272 339 -258 310 -250 176 -226 -36 -199 -34 \
    -194 76 -166
    """,
    """
    -92 145 -107 138 -149 79 -134 66 -96 120 -91 124 94 84 97 79 110 14 -134 66 -149 79 -175 49 -190 -14 -187 \
    -22 -170 -31 102 -89 115 -90 125 -86 128 -81 140 -19 129 20 114 90 110 99 100 104
    """,
    "51 -134 58 -142 86 -148 92 -146 96 -141 106 -97 60 -87",
    """
    -81 -304 -50 -283 -48 -277 -50 -272 -98 -249 -219 -216 -248 -206 -253 -201 -254 -192 -248 -186 -202 -166 \
    -156 -151 -232 -156 -282 -167 -324 -181 -347 -194 -349 -204 -336 -214 -312 -224 -159 -265 -145 -272 -144 \
    -278 -158 -287 -185 -297 -421 -359 -184 -359
    """,
    "-175 -37 -184 -80 -183 -87 -177 -92 -149 -98 -144 -97 -139 -91 -130 -47",
  ]
  /// Side wind: A32.
  static let windy = [
    """
    331 -230 340 -214 347 -191 349 -167 347 -144 -67 48 -57 33 -1 5 -32 -32 -52 -75 -62 -121 -61 -169 -121 -158 \
    -123 -119 -118 -80 -101 -31 -116 -21 -132 -62 -140 -105 -141 -138 -220 -28 -87 26 -116 -21 -101 -31 -82 2 \
    -57 33 -67 48 -274 -36 -274 -384 -238 -384 -238 -39 -141 -172 313 -252 302 -239 242 -228 238 -207 182 -215 \
    121 -204 118 -177 122 -142 135 -109 158 -80 109 -48 78 -87 64 -124 58 -163 61 -193 1 -182 -2 -148 4 -105 20 \
    -64 39 -37 53 -20 109 -48 158 -80 164 -74 220 -101 197 -124 183 -152 178 -183 182 -215 238 -207 240 -179 250 \
    -153 268 -132 273 -127 325 -152 308 -176 301 -198 300 -221 302 -239 313 -252
    """,
  ]
  /// The car of A3.2 behind lines, as on the signs for fog in Bulgaria and Greece.
  static let dust = [
    "20 -276 20 -314 270 -314 270 -276",
    """
    -254 -230 -267 -245 -273 -264 -271 -284 -262 -301 -247 -314 -228 -320 -208 -318 -191 -309 -179 -294 -173 \
    -274 -174 -255 -183 -238 -198 -225 -218 -219 -237 -221
    """,
    "20 -210 20 -248 340 -248 340 -210",
    "20 -144 20 -182 280 -182 280 -144",
    """
    -158 -252 -10 -252 -10 -159 -102 -159 -106 -156 -108 -151 -106 -146 -44 -79 -10 -77 -10 -52 -65 -53 -163 \
    -151 -297 -151 -314 -157 -327 -174 -330 -188 -330 -245 -325 -251 -288 -252 -281 -233 -269 -218 -247 -204 \
    -228 -200 -208 -201 -190 -208 -172 -223 -162 -239
    """,
    "20 -78 20 -116 180 -116 180 -78",
    "20 -12 20 -50 220 -50 220 -12",
    "160 54 -150 54 -150 16 160 16",
    "100 120 -100 120 -100 82 100 82",
  ]
}
