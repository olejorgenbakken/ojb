import Driving
import Foundation
import Shapes

// The first outlines at the end of this file are taken from the road signs of the Finnish Transport
// Infrastructure Agency, github.com/finnishtransportagency/liikennemerkit, which are in the public domain under
// CC0 1.0. They follow the Vienna Convention on Road Signs and Signals. Those in `Emoji` that say so are changed
// from Noto Emoji, github.com/googlefonts/noto-emoji, Copyright 2013 Google LLC, which is
// licensed under the SIL Open Font License 1.1, licences/noto-emoji.txt. All else here is drawn for this game. Where a
// real sign is named, only what it shows is the same.

/// The pictures on the signs and the badges, in metres on a board that is one metre across. Those on a square or a
/// green board have their middle in the middle of it, and are 0.72 along the longest side, as on the real
/// ones. Those on a triangle are where they are on the real one. What no real sign shows is one
/// thing that everybody knows, as an emoji is, and a hexagon with a hole is nuts.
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
  public static func shapes(of item: Item) -> [[SIMD2<Float>]] { drawing(of: item).shapes }
  public static func shapes(of road: RoadType) -> [[SIMD2<Float>]] { drawing(of: road).shapes }
  public static func shapes(of weather: Weather, in biome: Biome) -> [[SIMD2<Float>]] { drawing(of: weather, in: biome).shapes }
  public static func shapes(of daytime: Daytime) -> [[SIMD2<Float>]] { drawing(of: daytime).shapes }
  public static func shapes(of biome: Biome) -> [[SIMD2<Float>]] { drawing(of: biome).shapes }
  public static func shapes(of burden: Burden) -> [[SIMD2<Float>]] { drawing(of: burden).shapes }
  static func mesh(of change: Change) -> Mesh { drawing(of: change).mesh }
  static func mesh(of item: Item) -> Mesh { drawing(of: item).mesh }
  static func mesh(of road: RoadType) -> Mesh { drawing(of: road).mesh }
  static func mesh(of weather: Weather, in biome: Biome) -> Mesh { drawing(of: weather, in: biome).mesh }
  static func mesh(of daytime: Daytime) -> Mesh { drawing(of: daytime).mesh }

  private static func drawing(of daytime: Daytime) -> Pen {
    centred { pen in
      switch daytime {
      case .night: pen.trace(Emoji.moon)
      case .morning: pen.trace(Emoji.rooster)
      case .midday: pen.trace(Emoji.sun)
      case .evening: pen.trace(Emoji.sunset)
      }
    }
  }

  private static func drawing(of biome: Biome) -> Pen {
    centred { pen in
      switch biome {
      // The road at the bottom, between walls that go up in steps.
      case .canyon:
        for side in [Float(-1), 1] {
          for (near, up) in [(Float(0.13), Float(-0.14)), (0.22, 0.1), (0.31, 0.34)] {
            pen.fill([[side * near, -0.34], [side * 0.42, -0.34], [side * 0.42, up], [side * near, up]])
          }
        }
        pen.fill([[-0.42, -0.34], [0.42, -0.34], [0.42, -0.42], [-0.42, -0.42]])
      // A cactus.
      case .desert:
        pen.line([[0, -0.36], [0, 0.32]], width: 0.15)
        pen.line([[0, -0.08], [-0.24, -0.08], [-0.24, 0.12]], width: 0.1)
        pen.line([[0, 0.02], [0.24, 0.02], [0.24, 0.22]], width: 0.1)
        pen.line([[-0.3, -0.38], [0.3, -0.38]], width: 0.06)
      // A spruce.
      case .forest:
        for (up, half) in [(Float(0.38), Float(0.15)), (0.2, 0.22), (0, 0.29)] {
          pen.fill([[0, up], [-half, up - 0.27], [half, up - 0.27]])
        }
        pen.fill([[-0.045, -0.25], [0.045, -0.25], [0.045, -0.38], [-0.045, -0.38]])
      // Two mountains, and snow on the highest.
      case .peaks:
        pen.trace(["-60 360 -150 215 -100 235 -60 190 -20 235 30 215"])
        pen.trace(["-172 170 -400 -330 280 -330 52 170 -20 190 -60 145 -100 190"])
        pen.fill([[0.2, -0.05], [0.26, 0.06], [0.45, -0.33], [0.33, -0.33]])
      // Three waves.
      case .sea:
        for up in [Float(-0.24), 0, 0.24] { pen.line(wave(at: up), width: 0.09) }
      // A house with a chimney, and a door.
      case .roofs:
        pen.fill([[-0.44, 0.02], [0, 0.4], [0.44, 0.02]])
        pen.fill([[0.18, 0.2], [0.18, 0.42], [0.3, 0.42], [0.3, 0.1]])
        pen.fill([[-0.31, -0.03], [-0.31, -0.4], [-0.08, -0.4], [-0.08, -0.03]])
        pen.fill([[0.31, -0.03], [0.31, -0.4], [0.08, -0.4], [0.08, -0.03]])
        pen.fill([[-0.08, -0.03], [0.08, -0.03], [0.08, -0.16], [-0.08, -0.16]])
      }
    }
  }

  private static func wave(at up: Float) -> [SIMD2<Float>] {
    (0...24).map { index in
      let along = Float(index) / 24
      return [along * 0.76 - 0.38, up + 0.065 * sin(along * 5 * .pi)]
    }
  }

  private static func drawing(of burden: Burden) -> Pen {
    centred { pen in
      switch burden {
      // One axle, and a bar to the car.
      case .trailer:
        pen.fill([[-0.36, -0.12], [0.2, -0.12], [0.2, 0.26], [-0.36, 0.26]])
        pen.line([[0.2, -0.09], [0.38, -0.09], [0.38, -0.2]], width: 0.06)
        pen.ring([-0.08, -0.22], 0.09, width: 0.07)
      // A glass, as on a box that must not be dropped.
      case .fragile:
        pen.trace(["-210 380 -190 130 -130 40 -35 0 -35 -290 -170 -330 -170 -380 170 -380 170 -330 35 -290 35 0 130 40 190 130 210 380 80 380 20 270 80 190 -30 90 10 200 -50 270 0 380"])
      // Two arrows from the side, against a car seen from behind.
      case .crosswind:
        for up in [Float(0.16), -0.16] {
          pen.fill([[-0.4, up - 0.045], [-0.1, up - 0.045], [-0.1, up + 0.045], [-0.4, up + 0.045]])
          pen.fill([[-0.12, up - 0.13], [0.06, up], [-0.12, up + 0.13]])
        }
        pen.fill([[0.14, -0.3], [0.3, -0.3], [0.3, 0.3], [0.14, 0.3]])
      }
    }
  }

  private static func drawing(of change: Change) -> Pen {
    centred { pen in
      switch change {
      case .turbo: pen.trace(Emoji.flame)
      // A steering wheel.
      case .steering:
        pen.ring(.zero, 0.3)
        pen.disc(.zero, 0.09)
        pen.line([[-0.3, 0], [0.3, 0]])
        pen.line([[0, 0], [0, -0.3]])
      case .springs: pen.trace(Emoji.spring)
      case .airjump: pen.trace(Emoji.kangaroo)
      case .wings: pen.trace(Emoji.wings)
      case .spoiler: pen.trace(Emoji.spoiler)
      case .splash: pen.trace(Emoji.drops)
      case .lamps: pen.trace(Emoji.torch)
      case .sail:
        pen.fill([[0.03, 0.34], [0.3, -0.08], [0.03, -0.08]])
        pen.fill([[-0.05, 0.22], [-0.05, -0.08], [-0.24, -0.08]])
        pen.fill([[-0.32, -0.16], [0.32, -0.16], [0.2, -0.34], [-0.2, -0.34]])
      // A tent with its door open.
      case .camper:
        pen.fill([[-0.44, -0.32], [-0.13, -0.32], [0, -0.02], [0, 0.34]])
        pen.fill([[0.44, -0.32], [0.13, -0.32], [0, -0.02], [0, 0.34]])
        pen.line([[0, 0.3], [0.07, 0.42]], width: 0.05)
        pen.line([[0, 0.3], [-0.07, 0.42]], width: 0.05)
      // A horseshoe with its ends up, and a gap before each of them.
      // Three strips, closer and closer to the edge.
      case .rumble:
        for (low, half) in [(Float(-0.4), Float(0.4)), (-0.1, 0.34), (0.1, 0.3)] {
          pen.fill([[-half, low], [half, low], [half - 0.02, low + 0.1], [-half + 0.02, low + 0.1]])
        }
        pen.fill([[-0.26, 0.24], [0.26, 0.24], [0.22, 0.4], [-0.22, 0.4]])
      case .magnet:
        pen.fill(from: Pen.arc([0, -0.06], [0.32, 0.32], 180, 360), to: Pen.arc([0, -0.06], [0.14, 0.14], 180, 360))
        for side in [Float(-1), 1] {
          pen.fill([[side * 0.14, -0.06], [side * 0.32, -0.06], [side * 0.32, 0.14], [side * 0.14, 0.14]])
          pen.fill([[side * 0.14, 0.19], [side * 0.32, 0.19], [side * 0.32, 0.34], [side * 0.14, 0.34]])
        }
      // The diamond of a road with priority.
      case .priority:
        func diamond(_ half: Float) -> [SIMD2<Float>] { [[0, half], [half, 0], [0, -half], [-half, 0]] }
        pen.fill(from: diamond(0.42), to: diamond(0.33))
        pen.fill(diamond(0.25))
      // A wide road with a narrow one across it, as on the real sign.
      case .junction:
        pen.fill([[-0.1, -0.36], [0.1, -0.36], [0.1, 0.2], [0.2, 0.2], [0, 0.42], [-0.2, 0.2], [-0.1, 0.2]])
        pen.fill([[-0.36, -0.1], [-0.16, -0.1], [-0.16, 0.0], [-0.36, 0.0]])
        pen.fill([[0.16, -0.1], [0.36, -0.1], [0.36, 0.0], [0.16, 0.0]])
      case .piston: pen.trace(Emoji.piston)
      case .rocket: pen.trace(Emoji.rocket)
      case .scrap: pen.trace(Emoji.bolt)
      case .streak: pen.trace(Emoji.footprints)
      case .dynamo: pen.trace(Emoji.battery)
      case .echo: pen.trace(Emoji.loudspeaker)
      case .toll: pen.trace(Emoji.barrier)
      case .hoarder: pen.trace(Emoji.bag)
      case .brink: pen.trace(Emoji.cliff)
      case .hopper: pen.trace(Emoji.rabbit)
      case .homing: pen.trace(Emoji.target)
      case .monsoon: pen.trace(Emoji.cloudburst)
      case .tripod: pen.trace(Emoji.tricycle)
      case .towing: pen.trace(Outlines.towing)
      case .garage: pen.trace(Outlines.garage)
      // A camera in a box on a post, and what it sends out.
      case .radar:
        pen.fill([[-0.4, 0.32], [0.08, 0.32], [0.08, 0.4], [-0.4, 0.4]])
        pen.fill([[-0.4, -0.06], [0.08, -0.06], [0.08, 0.04], [-0.4, 0.04]])
        pen.fill([[-0.4, 0.04], [-0.28, 0.04], [-0.28, 0.32], [-0.4, 0.32]])
        pen.fill([[0, 0.04], [0.08, 0.04], [0.08, 0.32], [0, 0.32]])
        pen.disc([-0.14, 0.18], 0.09)
        pen.fill([[-0.21, -0.06], [-0.07, -0.06], [-0.07, -0.4], [-0.21, -0.4]])
        for out in [Float(0.12), 0.25] {
          let (far, near) = (Pen.arc([0.08, 0.18], [out + 0.06, out + 0.06], -45, 45), Pen.arc([0.08, 0.18], [out, out], -45, 45))
          for index in far.indices.dropLast() { pen.fill([far[index], far[index + 1], near[index + 1], near[index]]) }
        }
      }
    }
  }

  private static func drawing(of item: Item) -> Pen {
    centred { pen in
      switch item {
      // A cone with two bands.
      case .roadwork:
        func across(_ up: Float) -> Float { 0.05 + (0.36 - up) * 0.3 }
        for (low, high) in [(Float(0.2), Float(0.38)), (-0.02, 0.13), (-0.28, -0.09)] {
          pen.fill([[-across(low), low], [across(low), low], [across(high), high], [-across(high), high]])
        }
        pen.fill([[-0.38, -0.38], [0.38, -0.38], [0.38, -0.3], [-0.38, -0.3]])
      // Two hammers that cross, as on a map.
      case .quarry:
        for way in [Float(-1), 1] {
          let along = SIMD2<Float>(way * 0.7071, 0.7071)
          let across = SIMD2(-along.y, along.x)
          func at(_ up: Float, _ out: Float) -> SIMD2<Float> { along * up + across * out }
          pen.fill([at(-0.42, -0.035), at(-0.42, 0.035), at(0.24, 0.035), at(0.24, -0.035)])
          pen.fill([at(0.24, -0.17), at(0.24, 0.17), at(0.42, 0.17), at(0.42, -0.17)])
        }
      case .viewpoint: pen.trace(Emoji.telescope)
      // A stall with an awning.
      case .market:
        for stripe in 0..<4 {
          let left = -0.4 + 0.2 * Float(stripe)
          pen.fill([[left * 0.85, 0.36], [(left + 0.2) * 0.85, 0.36], [left + 0.2, 0.12], [left, 0.12]])
          if stripe.isMultiple(of: 2) { pen.fill([[left, 0.12], [left + 0.2, 0.12], [left + 0.2, 0.02], [left, 0.02]]) }
        }
        for side in [Float(-0.35), 0.35] { pen.line([[side, 0.02], [side, -0.36]], width: 0.05) }
        pen.fill([[-0.4, -0.2], [0.4, -0.2], [0.4, -0.12], [-0.4, -0.12]])
      // Out to the side, along, and back in again.
      case .detour:
        pen.line([[-0.16, -0.4], [-0.16, -0.26], [0.26, -0.14], [0.26, 0.02], [-0.16, 0.14], [-0.16, 0.2]], width: 0.09)
        pen.fill([[-0.33, 0.2], [0.01, 0.2], [-0.16, 0.42]])
        pen.fill([[-0.34, -0.1], [0.08, -0.1], [0.08, 0], [-0.34, 0]])
      // Straight ahead, where the road goes from side to side.
      case .shortcut:
        pen.fill([[-0.055, -0.4], [0.055, -0.4], [0.055, 0.18], [-0.055, 0.18]])
        pen.fill([[-0.18, 0.18], [0.18, 0.18], [0, 0.42]])
        for side in [Float(-1), 1] {
          pen.line([[side * 0.14, -0.34], [side * 0.34, -0.22], [side * 0.34, -0.06], [side * 0.14, 0.06]], width: 0.06)
        }
      // An umbrella.
      case .forecast:
        pen.fill(Pen.arc([0, 0], [0.42, 0.36], 0, 180))
        pen.line([[0, 0.34], [0, 0.42]], width: 0.05)
        pen.line([[0, 0.05], [0, -0.3], [0.07, -0.37], [0.15, -0.3]], width: 0.055)
      // The moon, and two stars.
      case .nightfall:
        var moon = Pen(width: 0)
        moon.trace(Emoji.moon)
        for shape in moon.shapes { pen.fill(shape.map { $0 * 0.85 + [-0.06, -0.04] }) }
        for (at, size) in [(SIMD2<Float>(-0.12, 0.2), Float(0.15)), ([-0.34, 0.06], 0.1)] { pen.spark(at, size, points: 4) }
      // Two plates, a seam and a spark.
      case .weld:
        pen.fill([[-0.42, -0.36], [-0.03, -0.36], [-0.11, -0.12], [-0.42, -0.12]])
        pen.fill([[0.42, -0.36], [0.03, -0.36], [0.11, -0.12], [0.42, -0.12]])
        pen.spark([0, 0.14], 0.3, points: 8)
      // One arrow each way.
      case .swap:
        for way in [Float(-1), 1] {
          pen.fill([[-0.38, 0.13], [0.1, 0.13], [0.1, 0.23], [-0.38, 0.23]].map { $0 * way })
          pen.fill([[0.1, 0.02], [0.4, 0.18], [0.1, 0.34]].map { $0 * way })
        }
      // A sheet on top of another.
      case .copy:
        pen.fill([[-0.34, -0.2], [-0.25, -0.2], [-0.25, 0.4], [-0.34, 0.4]])
        pen.fill([[-0.25, 0.31], [0.14, 0.31], [0.14, 0.4], [-0.25, 0.4]])
        pen.fill([[-0.18, -0.4], [0.3, -0.4], [0.3, 0.24], [-0.18, 0.24]])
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
    // A road with a lane straight ahead to a bed of gravel, as on the Swiss and French signs for it.
    case .escape:
      centred { pen in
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
      }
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
      centred { $0.trace(Emoji.sunAndCloud) }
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
}

extension Pen {
  fileprivate mutating func ring(_ middle: SIMD2<Float>, _ radius: Float, width: Float = 0.085) {
    let (outer, inner) = (radius + width / 2, radius - width / 2)
    fill(from: Self.arc(middle, [outer, outer], 0, 360), to: Self.arc(middle, [inner, inner], 0, 360))
  }

  /// What is between two outlines with as many corners.
  fileprivate mutating func fill(from outer: [SIMD2<Float>], to inner: [SIMD2<Float>]) {
    for index in outer.indices {
      let next = (index + 1) % outer.count
      if outer[index] != outer[next] { fill([outer[index], outer[next], inner[next], inner[index]]) }
    }
  }

  /// A star with so many points.
  fileprivate mutating func spark(_ middle: SIMD2<Float>, _ radius: Float, points: Int) {
    let corners = (0..<points * 2).map { index in
      let out = index.isMultiple(of: 2) ? radius : radius * 0.42
      return Self.arc(middle, [out, out], 90 + 180 * Float(index) / Float(points), 91 + 180 * Float(index) / Float(points))[0]
    }
    for index in stride(from: 0, to: corners.count, by: 2) {
      fill([middle, corners[(index + corners.count - 1) % corners.count], corners[index], corners[index + 1]])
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
  /// A tow truck with its hook. The real sign, I13, has a car behind, which is too small to see here.
  static let towing = [
    """
    -149 -192 -155 -163 -171 -138 -196 -121 -226 -115 -255 -121 -280 -138 -297 -163 -302 -192 -297 -221 -280 -246 \
    -255 -263 -226 -269 -196 -263 -171 -246 -155 -221
    """,
    """
    224 -207 224 -177 213 -149 191 -128 164 -117 134 -117 106 -128 85 -149 73 -177 73 -207 85 -235 106 -256 134 -267 \
    164 -267 191 -256 213 -235
    """,
    """
    -130 -48 -130 182 -293 182 -360 29 -307 29 -259 134 -182 134 -182 29 -307 29 -360 29 -360 -182 -325 -182 -319 \
    -153 -309 -136 -297 -121 -282 -108 -264 -99 -245 -93 -226 -91 -206 -93 -187 -99 -170 -108 -154 -121 -142 -136 \
    -132 -153 -126 -182 49 -182 56 -153 65 -136 78 -121 93 -108 110 -99 129 -93 149 -91 168 -93 187 -99 205 -108 220 \
    -121 233 -136 242 -153 249 -182 274 -182 274 -48 -5 -48 280 193 280 106 275 98 274 87 283 75 305 69 314 62 321 \
    49 320 34 314 24 305 17 293 14 284 16 274 22 268 29 259 56 251 61 242 62 232 57 227 50 229 23 235 9 247 -6 260 \
    -15 278 -22 294 -24 313 -21 327 -14 342 -2 357 23 360 51 354 71 342 89 326 102 305 109 305 230 302 238 302 269 \
    264 269 -82 -48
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

/// Those with a number are changed from that sign in Noto Emoji: filled, and with fewer lines.
private enum Emoji {
  /// U+1F525.
  static let flame = [
    """
    19 -359 12 -312 -25 -311 -49 -306 -70 -297 -98 -279 -119 -255 -129 -237 -135 -217 -137 -184 -126 -137 -117 -117 \
    -108 -105 -103 -132 -91 -149 -83 -154 -70 -155 -62 -153 -56 -147 -54 -129 -70 -86 -74 -64 -72 -37 -63 -5 -39 37 \
    -14 67 16 93 51 114 40 81 33 37 32 5 37 -22 46 -46 59 -67 110 -128 127 -154 136 -184 137 -211 133 -232 124 -251 \
    112 -267 97 -282 58 -303 12 -312 19 -359 73 -351 124 -334 154 -318 183 -299 208 -276 230 -251 256 -209 272 -163 \
    278 -114 274 -74 264 -35 244 6 224 31 218 36 211 18 200 4 191 -3 177 -8 161 -7 151 -2 136 15 132 27 131 47 142 \
    111 142 174 130 228 107 276 75 315 46 337 25 348 3 356 -32 360 -57 357 -76 349 -55 321 -41 291 -37 257 -40 228 \
    -49 203 -61 180 -116 108 -135 77 -148 41 -151 9 -164 33 -172 67 -171 100 -162 153 -183 142 -203 126 -222 105 \
    -245 69 -263 26 -271 -5 -278 -72 -275 -111 -263 -168 -242 -219 -211 -264 -173 -301 -128 -330 -76 -350 -39 -358
    """,
  ]
  static let spring = [
    "-324 -294 -324 -360 53 -360 53 -294",
    """
    -41 -95 -174 -71 18 -13 30 -2 36 13 34 29 24 42 13 48 0 50 -41 38 -174 62 21 122 33 137 36 153 30 168 19 179 6 \
    183 -7 181 -284 98 -295 92 -303 82 -307 70 -305 54 -295 41 -284 35 -268 34 -230 45 -98 21 -284 -35 -300 -45 -307 \
    -60 -306 -76 -298 -90 -284 -98 -268 -99 -230 -88 -98 -112 -293 -172 -303 -184 -307 -199 -304 -215 -290 -229 -278 \
    -232 -265 -231 18 -146 28 -137 33 -129 36 -116 35 -107 29 -95 21 -89 3 -83
    """,
    "58 183 152 183 152 -360 230 -360 230 183 324 183 191 360",
    "-324 271 -324 205 53 205 53 271",
  ]
  /// U+1F998.
  static let kangaroo = [
    """
    -264 190 -294 154 -336 138 -354 126 -359 118 -360 104 -350 78 -330 55 -304 43 -279 43 -228 58 -218 56 -188 13 \
    -171 -7 -154 -21 -133 -33 -119 -97 -111 -110 -102 -116 -91 -117 -82 -114 -70 -122 -49 -126 -26 -122 -13 -115 3 \
    -95 7 -77 -2 -60 -18 -51 -16 -38 2 -34 37 3 15 17 -10 20 -13 14 -31 9 -38 13 -79 15 -74 -7 -79 -12 -86 -12 -104 \
    8 -103 15 -91 22 -85 22 -79 15 -38 13 -48 61 -44 66 -28 72 -20 69 -11 32 -10 20 15 17 15 31 20 59 27 77 37 94 52 \
    110 65 121 73 121 85 108 86 101 63 76 56 63 49 43 46 8 37 3 2 -34 9 -56 20 -74 33 -87 67 -112 74 -123 69 -140 19 \
    -214 1 -251 0 -262 3 -269 15 -270 27 -263 31 -283 43 -294 56 -297 67 -295 88 -279 173 -155 189 -127 191 -118 189 \
    -110 165 -86 154 -67 150 -47 152 -20 176 -57 200 -86 226 -109 253 -126 293 -138 323 -138 347 -132 358 -119 360 \
    -105 351 -86 336 -71 300 -46 280 -28 187 119 154 155 124 176 101 187 75 193 36 195 8 191 -15 183 -41 169 -104 \
    117 -120 111 -132 112 -142 120 -147 132 -116 164 -95 192 -84 215 -80 241 -84 253 -95 265 -112 269 -128 264 -155 \
    223 -154 213 -183 169 -190 166 -197 170 -231 136 -228 124 -234 112 -244 110 -252 117 -252 125 -243 137 -237 139 \
    -231 136 -197 170 -200 176 -192 204 -175 229 -166 231 -155 223 -128 264 -131 277 -136 285 -148 293 -161 297 -177 \
    295 -188 291 -209 274 -230 242 -243 202
    """,
  ]
  /// U+1FABD, twice.
  static let wings = [
    """
    -219 -198 -186 -206 -158 -206 -135 -199 -113 -185 -74 -147 -40 -128 -26 -118 -12 -90 -9 -63 -17 -35 -29 -15 -70 \
    27 -116 62 -194 116 -206 80 -192 71 -190 60 -184 50 -150 24 -154 12 -158 9 -195 21 -207 21 -212 17 -203 2 -170 \
    -21 -176 -36 -196 -34 -200 -36 -202 -41 -199 -50 -189 -60 -154 -82 -159 -97 -168 -96 -177 -97 -174 -102 -181 \
    -115 -205 -108 -210 -108 -213 -112 -209 -119 -187 -132 -192 -147 -219 -145 -222 -149 -219 -157 -223 -161 -241 \
    -155 -243 -147 -241 -139 -229 -127 -234 -111 -259 -99 -267 -116 -279 -114 -280 -106 -273 -92 -259 -99 -234 -111 \
    -227 -94 -217 -89 -207 -88 -177 -97 -168 -96 -204 -73 -216 -60 -222 -45 -221 -29 -212 -17 -230 4 -234 20 -230 29 \
    -225 36 -206 44 -213 64 -210 77 -206 80 -194 116 -285 194 -305 205 -319 207 -333 198 -339 186 -340 175 -334 153 \
    -315 127 -293 102 -281 116 -276 115 -258 99 -264 84 -271 83 -293 97 -293 102 -315 127 -332 131 -344 128 -356 118 \
    -360 104 -357 88 -350 76 -333 58 -318 46 -288 30 -281 44 -267 35 -275 18 -288 22 -288 30 -318 46 -330 45 -338 41 \
    -345 32 -349 20 -346 6 -340 -5 -326 -18 -312 -26 -281 -45 -275 -25 -263 -28 -261 -35 -268 -48 -277 -47 -281 -45 \
    -312 -26 -328 -38 -334 -55 -328 -71 -310 -90 -322 -93 -332 -99 -338 -107 -340 -119 -334 -136 -324 -149 -300 -167 \
    -273 -180
    """,
    """
    300 -167 324 -149 334 -136 340 -119 338 -107 332 -99 322 -93 310 -90 276 -94 280 -113 267 -116 264 -114 259 -100 \
    234 -111 229 -127 241 -139 243 -147 241 -155 223 -161 219 -157 222 -149 219 -145 192 -147 187 -132 209 -119 213 \
    -111 205 -108 181 -115 174 -102 177 -97 175 -93 160 -98 154 -82 189 -60 199 -50 202 -41 200 -36 196 -34 176 -36 \
    169 -22 203 2 212 17 207 21 195 21 158 9 154 12 150 24 184 50 190 60 192 71 206 80 210 77 213 64 206 44 219 40 \
    228 32 233 23 233 12 228 0 212 -17 223 -36 218 -56 200 -77 175 -93 177 -97 207 -88 217 -89 227 -94 234 -111 259 \
    -100 261 -96 272 -91 276 -94 310 -90 328 -71 334 -55 328 -38 312 -26 278 -28 281 -44 271 -48 266 -45 261 -31 275 \
    -25 278 -28 312 -26 326 -18 340 -5 346 6 349 20 345 32 338 41 330 45 318 46 284 41 289 23 276 18 272 20 266 34 \
    268 38 280 44 284 41 318 46 333 58 350 76 357 88 360 104 356 118 344 128 332 131 315 127 281 116 293 98 269 82 \
    265 83 258 98 276 115 281 116 315 127 334 153 340 175 339 186 333 198 319 207 305 205 285 194 194 116 116 62 70 \
    27 29 -15 17 -35 9 -63 12 -90 26 -118 40 -128 74 -147 113 -185 135 -199 158 -206 186 -206 219 -198 272 -181
    """,
  ]
  /// A car with a large rear wing.
  static let spoiler = [
    """
    -84 -125 -89 -101 -102 -81 -122 -68 -146 -63 -169 -68 -189 -81 -203 -101 -207 -125 -203 -149 -189 -169 -169 -182 \
    -146 -187 -122 -182 -102 -169 -89 -149
    """,
    """
    292 -137 292 -113 282 -91 265 -74 243 -65 219 -65 197 -74 180 -91 171 -113 171 -137 180 -159 197 -176 219 -186 \
    243 -186 265 -176 282 -159
    """,
    """
    -119 -7 -129 97 -81 99 -81 145 -311 132 -321 187 -360 187 -354 86 -255 91 -243 -26 -266 -39 -269 -44 -269 -112 \
    -264 -118 -229 -117 -221 -94 -203 -68 -177 -50 -146 -44 -154 -11 -209 -16 -220 92 -165 95 -154 -11 -146 -44 -115 \
    -50 -88 -68 -71 -94 -65 -114 -59 -119 146 -118 151 -114 156 -94 164 -80 174 -68 200 -50 231 -44 262 -50 288 -68 \
    306 -94 312 -114 315 -118 353 -119 359 -114 355 -70 352 -65 296 -31 173 -5 89 72 78 52 140 -7 49 -7 26 -7 -77 -7 \
    -12 47 26 50 26 -7 49 -7 49 52 78 52 89 72 -31 65
    """,
  ]
  /// U+1F4A6.
  static let drops = [
    """
    170 -349 191 -356 215 -360 240 -360 263 -356 284 -349 302 -338 317 -324 330 -308 340 -289 347 -268 350 -246 349 \
    -214 341 -176 323 -141 298 -110 264 -83 223 -61 174 -43 118 -30 22 -22 38 -59 53 -105 78 -213 91 -255 110 -294 \
    136 -326
    """,
    """
    -305 -300 -284 -317 -259 -330 -232 -339 -202 -344 -151 -342 -104 -327 -66 -302 -45 -279 -28 -253 -12 -206 -7 \
    -152 -10 -109 -22 -66 -47 -11 -79 41 -125 98 -178 154 -236 204 -242 131 -254 79 -274 26 -328 -81 -347 -141 -351 \
    -181 -349 -213 -342 -241 -330 -267
    """,
    """
    44 53 65 35 102 13 129 2 159 -4 207 -6 236 -2 262 7 286 21 315 47 331 69 342 94 349 122 351 167 343 209 333 235 \
    319 259 301 281 281 301 257 318 230 333 201 345 170 353 136 358 101 360 53 358 -28 344 -105 321 -171 288 -126 \
    252 -81 208 15 84
    """,
  ]
  static let torch = [
    "191 1 183 -4 176 -11 173 -21 175 -31 183 -44 200 -49 342 -33 356 -22 360 -5 352 10 336 18",
    "9 -117 -84 16 -360 -177 -236 -166 -156 -110 -134 -142 -214 -198 -236 -166 -360 -177 -267 -310",
    "-8 169 -43 144 -73 34 29 -113 143 -122 178 -97",
    "124 94 119 85 117 75 119 65 125 57 141 50 156 53 277 139 284 155 279 171 268 181 250 181",
    "44 170 43 159 46 150 53 142 62 138 77 138 91 149 154 277 153 295 141 307 126 310 110 302",
  ]
  static let piston = [
    """
    -131 -349 -113 -338 -98 -323 -85 -306 -77 -287 -72 -266 -71 -245 -74 -224 -81 -206 17 -1 31 20 33 38 31 49 67 28 \
    37 -57 130 -111 201 13 -141 210 -212 86 -119 33 -61 102 -25 81 -35 77 -50 66 -60 43 -14 35 -14 35 -14 35 -14 35 \
    -60 43 -189 -144 -183 -197 -162 -200 -144 -211 -131 -228 -125 -248 -128 -269 -139 -287 -155 -300 -176 -306 -197 \
    -303 -215 -292 -228 -276 -234 -255 -231 -234 -220 -216 -203 -203 -183 -197 -189 -144 -207 -147 -227 -154 -245 \
    -166 -261 -180 -273 -197 -282 -217 -287 -237 -288 -259 -284 -280 -277 -300 -266 -318 -251 -333 -234 -346 -214 \
    -354 -194 -359 -172 -360 -151 -357
    """,
    "238 77 -104 275 -130 229 212 32",
    "-93 293 249 96 288 163 -54 360",
  ]
  /// U+1F680.
  static let rocket = [
    """
    -265 -286 -267 -313 -263 -317 -215 -302 -179 -282 -152 -259 -137 -241 -123 -211 -143 -167 -164 -182 -172 -181 \
    -182 -171 -183 -164 -168 -143 -162 -116 -134 -90 -125 -92 -111 -110 -91 -127 -92 -135 -117 -161 -143 -167 -123 \
    -211 -104 -215 -86 -200 -67 -178 -61 -179 -100 -267 -62 -359 -31 -359 52 -266 71 -126 21 -124 17 -157 13 -163 -3 \
    -170 -10 -169 -29 -138 -26 -131 9 -115 11 -109 -29 -84 -59 -58 -86 -26 -112 19 -121 14 -121 6 -135 -24 -143 -25 \
    -169 -9 -172 -4 -166 12 -130 19 -121 14 -112 19 -110 25 -89 47 -79 48 -52 4 -32 -20 -1 -47 42 -75 43 -85 18 -113 \
    21 -124 71 -126 138 -70 217 13 275 89 240 124 232 121 221 125 196 140 173 159 131 135 145 115 149 90 144 66 130 \
    45 110 32 85 27 61 32 40 46 27 67 22 91 27 116 41 136 62 150 86 154 111 149 131 135 173 159 144 190 118 240 120 \
    246 143 260 152 259 169 223 192 194 222 170 253 154 254 146 240 124 275 89 321 165 347 223 358 274 358 297 353 \
    317 339 341 314 355 293 359 269 360 215 348 155 323 77 276 31 242 -14 205 -82 137 -135 67 -267 44 -357 -43 -354 \
    -74 -275 -110 -181 -58 -180 -67 -197 -83 -215 -104 -212 -122 -253 -139 -271 -154 -287 -172 -300 -198 -321 -252 \
    -337 -286 -336 -290 -333 -292
    """,
  ]
  static let bolt = [
    """
    141 -284 314 -238 360 -66 262 -97 262 -127 251 -154 230 -175 202 -186 173 -186 145 -175 125 -154 113 -127 113 \
    -97 125 -70 145 -49 173 -37 202 -37 230 -49 251 -70 262 -97 360 -66 234 61 61 14 15 -158
    """,
    """
    -104 -188 -134 -157 -1 -24 -85 107 -242 -50 -274 -18 -284 -14 -297 -15 -308 -22 -354 -68 -360 -85 -358 -95 -352 \
    -104 -188 -268 -179 -274 -164 -275 -150 -268 -103 -220 -98 -207 -99 -197
    """,
    "21 -2 49 26 -34 157 -63 129",
    "100 77 16 208 -12 179 71 48",
    "122 99 150 127 67 258 38 230",
    "172 149 200 177 93 284 89 280",
  ]
  /// U+1F463.
  static let footprints = [
    """
    76 -324 88 -339 104 -351 131 -359 162 -357 192 -343 221 -317 247 -283 270 -241 288 -193 301 -142 307 -89 306 -45 \
    298 0 282 37 259 64 230 83 198 92 180 94 159 92 139 87 120 78 96 60 73 26 64 -4 64 -49 74 -80 101 -133 106 -158 \
    99 -192 71 -255 66 -278 67 -296
    """,
    """
    -212 -150 -192 -166 -172 -177 -141 -183 -113 -178 -96 -168 -76 -147 -69 -129 -66 -108 -69 -85 -101 -8 -106 19 \
    -101 44 -76 91 -67 114 -63 142 -64 173 -73 203 -90 229 -120 255 -148 267 -169 270 -198 269 -214 266 -245 252 \
    -271 229 -282 213 -298 177 -303 155 -307 106 -301 35 -293 0 -277 -49 -255 -93 -239 -118
    """,
    """
    -95 298 -95 275 -88 255 -76 245 -57 245 -37 253 -15 273 -3 292 -1 306 -5 323 -17 338 -35 347 -53 351 -72 346 -81 \
    339 -91 321
    """,
    "42 73 62 67 76 68 88 78 95 98 94 129 85 157 72 170 53 174 35 171 17 161 5 146 1 135 2 120 8 105 23 87",
    """
    -158 291 -151 283 -142 281 -131 287 -118 302 -109 321 -107 336 -113 350 -125 358 -138 360 -147 359 -160 352 -167 \
    337 -165 304
    """,
    """
    137 106 145 104 153 108 161 118 167 138 167 160 160 175 154 179 138 183 125 181 116 176 109 167 107 155 109 144 \
    115 129 125 116
    """,
    """
    -219 286 -211 286 -204 291 -199 303 -196 335 -201 348 -211 354 -233 352 -244 345 -250 337 -250 327 -248 318 -229 \
    293
    """,
    "209 110 219 109 229 116 242 130 251 153 248 163 241 171 230 176 217 178 211 177 201 171 196 149 202 117",
    "268 88 277 88 289 94 302 106 311 125 309 134 300 145 291 149 282 150 269 141 260 117 261 96",
    """
    -268 265 -263 269 -260 277 -260 294 -265 309 -272 321 -278 326 -288 327 -305 316 -310 308 -311 299 -300 280 -280 \
    266
    """,
    "-309 227 -303 229 -300 237 -300 248 -306 258 -316 267 -326 272 -334 271 -344 261 -345 246 -335 234 -319 227",
    "327 53 343 66 346 80 338 92 332 95 323 94 304 78 300 60 303 53 309 50",
  ]
  /// The bolt is Noto Emoji U+26A1.
  static let battery = [
    """
    200 230 193 252 179 265 160 270 52 154 55 142 27 5 112 36 124 32 128 17 -9 -230 -18 -241 -27 -246 -34 -246 -39 \
    -243 -43 -226 -17 -93 -112 -127 -124 -123 -127 -110 24 150 33 158 44 160 52 154 160 270 -160 270 -182 263 -195 \
    249 -200 230 -200 -320 -193 -342 -179 -355 -164 -360 160 -360 172 -358 185 -351 195 -339 199 -328
    """,
    "-90 290 90 290 90 360 -90 360",
  ]
  static let loudspeaker = [
    "-360 94 -360 -94 -245 -94 -78 -251 -78 251 -245 94",
    """
    -21 -110 -26 -124 -24 -136 -17 -147 -8 -154 4 -157 19 -154 29 -147 54 -115 67 -93 81 -56 86 -34 89 9 82 52 66 96 \
    44 130 27 149 16 155 4 157 -8 154 -17 147 -24 136 -26 124 -21 110 10 66 25 23 25 -23 10 -66
    """,
    """
    117 -154 72 -211 70 -223 73 -235 81 -245 91 -251 109 -252 123 -245 149 -216 187 -158 201 -125 213 -88 221 -52 \
    224 -16 224 20 220 56 203 122 188 155 168 189 147 218 120 247 100 253 86 248 77 240 71 226 71 214 77 203 117 154 \
    131 128 153 73 162 15 159 -44 153 -73 131 -128
    """,
    """
    231 -227 205 -263 169 -304 166 -316 168 -328 175 -339 184 -346 205 -348 221 -339 255 -301 284 -260 307 -220 328 \
    -174 344 -126 355 -74 360 -24 360 27 354 77 344 126 329 171 309 217 284 260 252 304 216 343 205 348 193 349 182 \
    344 171 334 167 322 168 307 231 227 252 190 270 150 284 108 293 65 297 22 297 -22 293 -65 284 -108 270 -150 252 \
    -190
    """,
  ]
  /// A gate that opens for a nut.
  static let barrier = [
    "-145 -257 -188 -257 -188 199 -317 199 -317 -257 -360 -257 -360 -318 -145 -318",
    """
    21 -236 148 -309 148 -227 124 -222 103 -208 89 -187 84 -163 89 -138 103 -117 124 -103 148 -98 173 -103 194 -117 \
    208 -138 213 -163 208 -187 194 -208 173 -222 148 -227 148 -309 275 -236 275 -89 148 -16 21 -89
    """,
    "-175 73 -75 102 -59 205 -175 172",
    "-9 219 -25 116 66 142 82 245",
    "131 260 115 156 206 183 222 286",
    "272 300 256 197 360 227 334 318",
  ]
  /// U+1F4B0.
  static let bag = [
    """
    -287 -267 -268 -289 -244 -308 -215 -324 -182 -337 -144 -347 -54 -359 0 -250 -113 -185 -113 -55 0 10 113 -55 113 \
    -185 0 -250 -54 -359 65 -358 150 -346 219 -325 256 -305 285 -282 306 -255 318 -223 322 -189 317 -148 302 -108 \
    286 -83 265 -60 240 -38 234 7 220 49 200 85 175 114 179 128 223 142 249 155 267 171 278 189 282 209 280 224 269 \
    249 253 265 258 283 257 303 252 321 241 336 225 348 207 356 186 360 165 360 130 350 114 341 95 323 70 336 46 340 \
    14 334 -2 323 -18 297 -26 267 -24 228 -10 184 -17 166 -61 157 -103 144 -141 127 -177 107 -209 83 -251 43 -274 13 \
    -293 -20 -313 -72 -322 -129 -320 -183 -314 -214 -303 -242
    """,
    "0 -60 -52 -90 -52 -150 0 -180 52 -150 52 -90",
  ]
  /// The car of the Finnish signs.
  static let cliff = [
    "-360 4 -360 -334 -25 -334 -43 -292 -4 -244 -25 -184 14 -130 -7 -79 23 -41 23 4",
    """
    277 22 265 34 248 42 230 42 213 35 201 23 194 7 193 -11 200 -28 212 -40 228 -48 247 -48 263 -41 276 -29 283 -13 \
    283 5
    """,
    """
    -177 296 -211 221 -208 213 -183 202 -171 214 -152 223 -131 226 -110 221 -95 212 -81 194 -74 172 -75 153 191 35 \
    203 48 222 57 243 60 263 55 278 46 293 28 300 6 299 -13 329 -26 336 -23 359 31 359 44 355 56 340 69 233 117 185 \
    237 161 220 187 142 187 137 183 134 52 190 48 194 73 254 52 265 27 208 21 205 -94 255 -98 261 -94 267 -23 304 49 \
    272 52 265 73 254 77 258 157 224 161 220 185 237 -33 334 -174 299
    """,
    """
    -95 184 -105 198 -121 206 -139 209 -156 204 -170 193 -178 178 -181 159 -176 142 -165 128 -150 120 -131 118 -114 \
    123 -100 133 -92 149 -90 167
    """,
  ]
  /// U+1F407.
  static let rabbit = [
    """
    -281 -53 -248 -29 -244 -51 -233 -72 -215 -89 -192 -100 -142 -97 -146 -74 -136 -68 -96 -78 -62 -79 -58 -71 -64 \
    -69 -103 -42 -124 -32 -137 -42 -140 -51 -149 -55 -160 -55 -172 -49 -185 -49 -196 -39 -195 -29 -181 -23 -191 -5 \
    -185 7 -177 8 -168 1 -152 8 -142 4 -140 -2 -143 -10 -163 -26 -159 -31 -148 -29 -143 -32 -137 -42 -124 -32 -127 \
    -25 -124 -12 -118 -8 -87 -8 -47 -13 -44 -22 -47 -34 -52 -41 -45 -49 -44 -55 -52 -68 -58 -71 -62 -79 -38 -75 -6 \
    -62 2 -66 12 -85 8 -93 -15 -104 -44 -112 -75 -115 -106 -112 -138 -102 -142 -97 -192 -100 -195 -130 -193 -160 \
    -188 -183 -168 -234 -165 -252 -166 -273 -175 -296 -176 -313 -167 -330 -146 -342 -121 -344 -95 -338 -73 -293 -96 \
    -285 -97 -279 -81 -243 -72 -240 -55 -247 -52 -256 -66 -289 -73 -293 -95 -338 -86 -350 -78 -354 -49 -360 -33 -358 \
    -20 -353 -9 -345 2 -332 6 -283 -1 -279 -2 -270 23 -245 17 -211 19 -192 25 -175 35 -160 48 -146 65 -137 84 -134 \
    88 -140 90 -166 66 -181 58 -193 54 -204 54 -226 63 -258 63 -265 33 -290 6 -283 2 -332 19 -346 48 -354 85 -353 \
    123 -342 156 -325 180 -304 193 -279 203 -242 229 -239 262 -224 286 -198 295 -176 297 -138 291 -114 279 -93 262 \
    -76 241 -64 217 -58 193 -58 172 -63 189 -109 195 -112 203 -147 205 -164 202 -170 197 -173 174 -173 167 -170 158 \
    -116 163 -112 189 -109 172 -63 152 -39 128 -20 100 -6 71 4 69 34 62 58 112 88 84 140 62 122 44 114 29 116 24 127 \
    29 145 9 159 -17 115 -22 111 -43 116 -52 62 -44 57 -36 47 -34 23 -39 11 -47 4 -56 1 -65 4 -76 20 -77 40 -67 58 \
    -59 62 -52 62 -43 116 -48 122 -38 181 -30 185 -13 176 5 171 9 166 9 159 29 145 40 163 76 205 113 233 126 236 137 \
    233 139 219 132 198 111 168 84 140 112 88 157 127 192 170 209 205 215 238 210 267 202 282 190 295 167 307 149 \
    309 126 307 88 293 63 277 39 258 5 221 5 256 0 288 -10 315 -24 337 -40 352 -59 359 -82 358 -101 349 -117 332 \
    -126 318 -137 291 -142 270 -143 213 -128 148 -159 129 -173 115 -197 78 -208 55 -225 36 -240 11 -270 10 -294 5 \
    -289 -16 -260 -13 -294 -33 -295 -39
    """,
  ]
  /// U+1F3AF.
  static let target = [
    """
    -126 -326 -74 -339 -39 -343 15 -342 68 -331 117 -312 163 -286 205 -253 241 -215 262 -186 288 -140 301 -106 311 \
    -72 318 -18 318 19 313 60 328 71 340 87 349 114 349 124 325 139 360 156 344 191 311 176 315 201 297 214 271 222 \
    252 221 240 217 192 265 133 305 101 320 68 331 16 342 -21 344 -57 342 -92 336 -126 326 -159 313 -190 296 -246 \
    254 -283 215 -304 187 -336 124 -348 90 -356 55 -360 19 -358 -36 -352 -72 -342 -106 -321 -155 -303 -186 -271 -165 \
    -300 -109 -317 -48 -320 17 -314 64 -293 124 -271 165 -231 214 -183 254 -128 283 -83 297 -37 304 11 303 57 293 \
    101 277 142 254 179 225 208 193 180 153 157 179 132 201 108 170 139 141 162 109 161 106 122 87 98 117 70 90 86 \
    70 21 40 2 54 -21 58 -43 54 -61 42 -69 31 -75 17 -75 -16 -65 -36 -55 -46 -43 -53 -28 -57 -13 -57 8 -50 19 -41 28 \
    -30 34 -16 35 3 102 35 106 12 106 -11 103 -34 95 -55 84 -74 62 -97 45 -109 25 -119 3 -124 -21 -126 -44 -124 -66 \
    -119 -86 -109 -104 -97 -125 -74 -136 -55 -144 -34 -147 -11 -146 23 -140 44 -131 64 -119 82 -95 103 -76 114 -55 \
    122 -32 125 -9 125 14 122 34 114 53 103 70 90 98 117 64 143 24 159 -21 165 -51 163 -79 155 -105 143 -139 117 \
    -165 84 -182 44 -187 16 -185 -30 -177 -58 -158 -96 -129 -127 -93 -150 -51 -163 -21 -165 10 -163 52 -150 88 -127 \
    108 -107 124 -84 140 -44 146 0 143 30 138 52 180 72 181 69 191 28 193 -15 186 -57 176 -83 156 -120 130 -152 98 \
    -178 61 -198 21 -211 -21 -215 -63 -211 -102 -198 -139 -178 -180 -142 -205 -108 -223 -70 -232 -29 -234 14 -227 56 \
    -211 95 -189 130 -160 161 -127 185 -89 203 -49 213 -21 215 21 211 48 203 74 192 108 170 132 201 105 219 76 234 \
    29 249 -4 254 -37 254 -86 245 -132 227 -174 201 -209 167 -230 141 -246 113 -265 66 -273 17 -271 -34 -260 -83 \
    -247 -113 -230 -142 -210 -167 -187 -191 -147 -219 -102 -240 -71 -249 -38 -254 -4 -254 30 -249 61 -240 92 -227 \
    120 -211 157 -179 179 -155 197 -128 212 -98 227 -51 232 -18 232 17 226 56 275 50 279 0 276 -48 264 -94 245 -138 \
    220 -178 190 -214 142 -253 101 -277 42 -297 -5 -304 -68 -300 -128 -283 -183 -253 -231 -213 -271 -165 -303 -186 \
    -282 -215 -246 -253 -205 -286 -174 -304
    """,
  ]
  /// U+1F52D.
  static let telescope = [
    """
    -285 321 -308 307 -329 281 -341 259 -354 224 -360 188 -358 159 -349 135 -341 127 -327 118 -287 157 -290 166 -268 \
    211 -257 259 -253 263 -247 264 -224 254 -225 233 -232 206 -248 169 -259 152 -268 150 -287 157 -327 118 -191 73 \
    -175 71 -161 76 -144 122 -149 127 -150 133 -137 161 -127 192 -119 196 -99 188 -95 181 -97 170 -118 120 -126 116 \
    -144 122 -161 76 -59 39 -59 22 -9 26 -12 58 -9 64 7 78 23 84 44 83 63 115 71 116 91 105 92 97 70 59 70 50 65 45 \
    45 42 32 49 22 48 14 41 11 22 3 18 -9 26 -59 22 -53 2 -45 -9 -32 -19 -162 -262 -162 -267 -139 -280 -134 -279 -5 \
    -36 -4 -323 24 -324 27 -321 28 -38 156 -279 161 -280 183 -267 184 -262 52 -15 62 -5 132 -30 151 -34 177 -32 167 \
    16 158 18 155 27 170 64 180 69 187 61 197 37 191 25 167 16 177 -32 212 -23 291 -48 357 22 354 27 312 41 323 67 \
    342 86 342 91 275 115 272 111 274 85 263 57 245 63 238 69 217 104 191 123 -97 240 -107 256 -118 263 -265 324
    """,
  ]
  /// U+1F327.
  static let cloudburst = [
    """
    -136 -348 -118 -347 -107 -340 -99 -329 -93 -314 -88 -270 -90 -242 -96 -232 -109 -233 -128 -247 -147 -267 -162 \
    -290 -169 -308 -169 -320 -164 -332 -154 -342
    """,
    """
    70 -346 85 -349 98 -347 109 -340 117 -329 127 -294 128 -270 126 -242 120 -232 106 -233 92 -243 73 -263 57 -286 \
    48 -304 46 -315 49 -328 58 -339
    """,
    """
    -246 -222 -228 -220 -217 -214 -209 -203 -203 -188 -198 -144 -200 -116 -207 -106 -220 -107 -238 -120 -257 -141 \
    -272 -164 -279 -181 -279 -194 -275 -206 -264 -216
    """,
    """
    -13 -222 5 -220 16 -214 24 -203 30 -188 35 -144 33 -116 27 -106 13 -107 -5 -120 -24 -141 -39 -164 -46 -181 -46 \
    -194 -41 -206 -31 -216
    """,
    """
    220 -222 238 -220 248 -214 257 -203 266 -168 267 -144 265 -116 259 -106 246 -107 227 -120 205 -145 191 -169 186 \
    -185 187 -198 194 -209 205 -218
    """,
    """
    -334 -53 -314 -66 -275 -76 259 -76 304 -65 316 -59 338 -42 352 -21 356 -9 359 31 349 64 327 92 296 111 270 118 \
    273 169 267 207 253 242 224 283 186 316 153 334 103 347 64 348 37 345 12 338 -36 313 -66 288 -83 268 -97 245 \
    -108 221 -136 221 -157 218 -194 201 -217 182 -235 157 -246 128 -250 108 -295 98 -330 78 -347 58 -357 36 -359 24 \
    -357 -14 -348 -36
    """,
  ]
  static let tricycle = [
    """
    -164 -256 -154 -237 -148 -217 -146 -196 -148 -175 -154 -155 -168 -132 -61 5 125 70 136 17 103 0 78 -21 57 -46 42 \
    -74 32 -105 29 -138 32 -170 42 -201 57 -230 78 -255 103 -275 131 -290 162 -300 195 -303 227 -300 258 -290 286 \
    -275 312 -255 332 -230 347 -201 357 -170 360 -138 357 -105 314 -114 316 -138 314 -161 307 -184 296 -205 281 -224 \
    262 -239 241 -250 218 -257 195 -259 171 -257 148 -250 127 -239 109 -224 93 -205 82 -184 75 -161 73 -138 75 -114 \
    82 -91 93 -70 109 -52 127 -37 145 -27 163 -119 158 -138 160 -152 174 -168 195 -175 209 -172 221 -164 229 -152 \
    232 -138 229 -124 216 -108 198 -16 218 -18 241 -25 262 -37 281 -52 296 -70 307 -91 314 -114 357 -105 347 -74 332 \
    -46 312 -21 286 0 258 15 227 25 189 27 145 249 188 249 204 257 211 268 212 279 208 291 200 298 185 303 49 303 31 \
    297 25 289 21 276 23 265 31 255 46 249 90 249 115 124 10 87 10 101 -156 101 -156 47 -97 47 -211 -98 -232 -91 \
    -253 -89 -274 -91 -294 -97 -312 -107 -329 -120 -342 -137 -352 -155 -358 -175 -360 -196 -358 -217 -352 -237 -342 \
    -256 -329 -272 -312 -285 -294 -295 -274 -301 -253 -303 -232 -301 -212 -295 -194 -285 -218 -249 -241 -258 -265 \
    -258 -288 -249 -306 -231 -315 -208 -315 -184 -306 -161 -288 -143 -265 -134 -241 -134 -280 -185 -282 -202 -277 \
    -212 -269 -220 -259 -225 -247 -225 -237 -220 -197 -168 -191 -184 -191 -208 -200 -231 -218 -249 -194 -285 -177 \
    -272
    """,
  ]
  /// U+1F319.
  static let moon = [
    """
    11 -349 84 -337 131 -321 195 -287 250 -241 296 -186 331 -123 347 -77 357 -29 359 48 349 121 327 185 293 241 246 \
    288 187 328 141 350 158 288 172 217 178 153 175 94 168 52 147 -5 116 -54 76 -96 27 -128 -30 -151 -94 -164 -140 \
    -166 -198 -161 -256 -147 -312 -124 -360 -93 -346 -146 -330 -178 -298 -224 -257 -264 -209 -297 -156 -323 -97 -341 \
    -57 -348
    """,
  ]
  /// U+1F413.
  static let rooster = [
    """
    -299 94 -305 79 -308 60 -306 44 -298 32 -283 23 -270 22 -279 -12 -281 -32 -276 -70 -267 -95 -247 -131 -219 -164 \
    -186 -193 -144 -218 -147 -226 -155 -231 -214 -246 -238 -257 -247 -267 -251 -276 -251 -298 -242 -310 -229 -313 \
    -220 -308 -200 -289 -192 -286 -175 -306 -164 -309 -157 -301 -152 -276 -104 -257 -99 -249 -98 -234 -66 -239 -46 \
    -239 -35 -267 -34 -282 -38 -297 -45 -308 -54 -316 -100 -329 -117 -339 -121 -348 -118 -355 -110 -359 -96 -360 -37 \
    -358 12 -360 27 -358 35 -354 38 -344 35 -333 6 -318 16 -266 6 -231 40 -218 60 -206 96 -173 128 -129 142 -102 169 \
    -40 186 -64 208 -82 229 -87 244 -81 250 -68 254 -50 252 -13 276 -13 289 -4 294 7 295 22 288 65 302 64 315 71 321 \
    81 323 97 322 128 311 160 298 179 274 203 242 221 218 228 191 232 154 231 133 227 97 211 67 185 44 148 36 125 29 \
    99 23 51 -16 117 -42 201 -53 218 -67 232 -113 249 -117 223 -100 195 -96 178 -96 150 -104 128 -118 108 -137 92 \
    -161 82 -196 76 -207 55 -191 40 -158 70 -151 71 -108 40 -80 62 -54 76 -47 73 -15 20 5 5 24 2 38 4 54 13 67 28 76 \
    28 84 19 86 10 74 -16 87 -28 90 -38 85 -56 71 -70 77 -89 73 -104 62 -117 45 -129 23 -138 -1 -143 -46 -144 -75 \
    -138 -90 -132 -102 -125 -122 -107 -130 -94 -140 -71 -143 -31 -133 10 -154 26 -185 -3 -195 -3 -220 17 -228 47 \
    -250 69 -250 76 -236 92 -230 105 -228 119 -231 139 -226 147 -226 165 -221 170 -207 175 -199 170 -187 175 -180 \
    190 -167 195 -155 186 -151 168 -159 153 -165 149 -172 149 -184 158 -187 175 -199 170 -195 116 -192 113 -161 119 \
    -148 127 -138 138 -130 159 -133 183 -140 194 -149 199 -182 207 -189 247 -184 253 -167 256 -154 263 -133 289 -127 \
    290 -103 281 -99 271 -113 249 -67 232 -47 250 -32 268 -20 287 -12 314 -12 333 -18 346 -32 357 -47 360 -73 353 \
    -100 331 -103 347 -112 357 -128 360 -142 358 -160 348 -172 337 -181 317 -183 303 -205 309 -219 306 -227 300 -237 \
    287 -241 269 -240 244 -233 218 -275 212 -295 203 -309 187 -318 165 -323 136 -322 120 -277 119
    """,
  ]
  static let sun = [
    "0 -360 69 -225 -69 -225",
    "255 -255 208 -110 110 -208",
    "-255 -255 -110 -208 -208 -110",
    """
    171 -71 181 -36 185 0 181 36 171 71 154 103 131 131 103 154 71 171 36 181 0 185 -36 181 -71 171 -103 154 -131 \
    131 -154 103 -171 71 -181 36 -185 0 -181 -36 -171 -71 -154 -103 -131 -131 -103 -154 -71 -171 -36 -181 0 -185 36 \
    -181 71 -171 103 -154 131 -131 154 -103
    """,
    "360 0 225 69 225 -69",
    "-360 0 -225 -69 -225 69",
    "-255 255 -208 110 -110 208",
    "208 110 255 255 110 208",
    "69 225 0 360 -69 225",
  ]
  static let sunset = [
    """
    -130 -187 -136 -202 -132 -218 -125 -224 -116 -228 -104 -227 -71 -210 -53 -208 -33 -214 25 -243 42 -247 63 -248 \
    87 -243 113 -231 130 -220 136 -208 136 -198 132 -190 125 -183 116 -180 104 -181 75 -196 56 -200 37 -196 -13 -170 \
    -42 -160 -57 -159 -78 -162 -113 -176
    """,
    """
    -238 -91 -246 -102 -247 -118 -242 -126 -235 -132 -219 -134 -183 -117 -161 -115 -144 -121 -87 -150 -58 -155 -24 \
    -150 32 -121 56 -114 79 -121 139 -151 166 -155 183 -154 211 -145 238 -130 245 -121 248 -112 244 -97 230 -87 216 \
    -88 183 -104 161 -106 144 -101 87 -71 58 -66 24 -71 -32 -101 -56 -107 -79 -101 -125 -76 -153 -67 -183 -67 -212 \
    -77
    """,
    """
    -348 4 -356 -4 -360 -13 -359 -22 -356 -31 -349 -38 -340 -41 -331 -41 -295 -24 -273 -22 -261 -25 -210 -52 -191 \
    -59 -169 -62 -143 -58 -123 -51 -75 -25 -52 -21 -28 -30 26 -57 49 -62 71 -61 95 -54 144 -27 168 -21 192 -27 245 \
    -55 265 -61 286 -62 312 -56 348 -38 356 -30 360 -19 356 -3 342 6 328 6 295 -11 273 -13 261 -9 210 18 191 25 169 \
    27 143 24 123 16 75 -9 52 -13 28 -5 -24 22 -47 27 -71 26 -91 20 -144 -7 -168 -13 -192 -7 -241 19 -262 25 -286 27 \
    -312 22
    """,
    """
    -185 125 -197 87 -201 48 201 48 197 87 185 125 167 159 142 190 111 215 77 233 39 245 0 249 -39 245 -77 233 -111 \
    215 -142 190 -167 159
    """,
  ]
  static let sunAndCloud = [
    "-198 -128 -198 -121 -232 -86 -242 -84 -249 -91 -277 -183 -272 -190 -265 -191 -219 -176 -213 -170",
    """
    -112 -302 -90 -309 -68 -311 240 -311 263 -309 286 -302 307 -291 325 -276 340 -257 351 -237 358 -214 360 -191 358 \
    -167 351 -145 340 -124 325 -106 307 -91 286 -79 263 -73 233 -71 228 -55 213 -28 194 -5 170 15 143 29 114 38 84 \
    41 53 38 24 29 -3 15 -27 -5 -46 -28 -60 -55 -68 -79 -90 -81 -112 -88 -132 -99 -150 -113 -164 -131 -175 -151 -182 \
    -172 -184 -195 -182 -218 -175 -239 -164 -259 -150 -277 -132 -291
    """,
    "-258 61 -264 70 -274 70 -359 24 -360 17 -355 10 -274 -32 -265 -32 -258 -26",
    """
    -149 -73 -127 -61 -93 -49 -70 -8 -49 18 -21 41 12 58 71 74 74 80 73 86 62 106 43 130 19 149 -8 164 -37 172 -68 \
    175 -98 172 -128 164 -155 149 -179 130 -198 106 -213 79 -221 49 -225 19 -221 -12 -212 -42 -198 -68 -183 -86 -178 \
    -90 -171 -89
    """,
    "42 200 35 193 37 183 100 121 107 122 113 127 141 215 139 225 131 229",
    "-172 183 -170 193 -177 200 -270 228 -276 223 -277 216 -249 128 -243 122 -234 122",
    "-119 225 -119 215 -109 209 -22 210 -16 216 -17 224 -58 305 -67 311 -76 308",
  ]
}
