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
  public static func shapes(of item: Item) -> [[SIMD2<Float>]] { drawing(of: item).shapes }
  public static func shapes(of road: RoadType) -> [[SIMD2<Float>]] { drawing(of: road).shapes }
  public static func shapes(of weather: Weather, in biome: Biome) -> [[SIMD2<Float>]] { drawing(of: weather, in: biome).shapes }
  public static func shapes(of daytime: Daytime) -> [[SIMD2<Float>]] { drawing(of: daytime).shapes }
  public static func shapes(of biome: Biome) -> [[SIMD2<Float>]] { drawing(of: biome).shapes }
  public static func shapes(of burden: Burden) -> [[SIMD2<Float>]] { drawing(of: burden).shapes }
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
      // A cloud, a lantern, a house with many floors, and the moon.
      case .sky:
        pen.fill(Self.round([-0.2, -0.04], 0.2) )
        pen.fill(Self.round([0.04, 0.08], 0.26))
        pen.fill(Self.round([0.26, -0.06], 0.18))
        pen.fill([[-0.2, -0.24], [0.26, -0.24], [0.26, 0], [-0.2, 0]])
      case .mine:
        pen.ring([0, 0.3], 0.1, width: 0.06)
        pen.fill([[-0.22, 0.12], [-0.12, 0.22], [0.12, 0.22], [0.22, 0.12]])
        for side in [Float(-0.19), 0.19] { pen.line([[side, 0.12], [side, -0.26]], width: 0.05) }
        pen.fill([[0, 0.06], [-0.09, -0.12], [0, -0.22], [0.09, -0.12]])
        pen.fill([[-0.26, -0.26], [0.26, -0.26], [0.26, -0.38], [-0.26, -0.38]])
      case .nightCity:
        for (x, up) in [(Float(-0.27), Float(0.06)), (0, 0.4), (0.27, 0.2)] {
          for side in [Float(-0.09), 0.09] { pen.line([[x + side, -0.4], [x + side, up]], width: 0.05) }
          for row in 0..<5 where -0.3 + Float(row) * 0.16 < up { pen.line([[x - 0.09, -0.3 + Float(row) * 0.16], [x + 0.09, -0.3 + Float(row) * 0.16]], width: 0.06) }
        }
      case .moon:
        pen.ring([0, 0], 0.34, width: 0.07)
        for (at, radius) in [(SIMD2<Float>(-0.1, 0.1), Float(0.1)), ([0.13, -0.03], 0.07), ([-0.06, -0.16], 0.05)] { pen.fill(Self.round(at, radius)) }
      // A crane, a parasol, a mountain over water, a tree with roots, and a temple.
      case .harbour:
        pen.line([[-0.14, -0.4], [-0.14, 0.34]], width: 0.07)
        pen.line([[0.12, -0.4], [0.12, 0.16]], width: 0.07)
        pen.line([[-0.36, 0.16], [0.42, 0.16]], width: 0.07)
        pen.line([[-0.14, 0.34], [0.38, 0.16]], width: 0.05)
        pen.line([[0.34, 0.16], [0.34, -0.06]], width: 0.04)
        pen.fill([[0.22, -0.06], [0.46, -0.06], [0.46, -0.22], [0.22, -0.22]])
      case .beach:
        pen.fill((0...12).map { Float($0) / 12 * .pi }.map { [cos($0) * 0.4, 0.04 + sin($0) * 0.34] })
        pen.line([[0, 0.04], [0, -0.38]], width: 0.06)
        pen.line([[-0.36, -0.38], [0.36, -0.38]], width: 0.07)
      case .fjord:
        pen.fill([[-0.44, -0.12], [-0.44, 0.38], [-0.24, 0.26], [-0.06, -0.12]])
        pen.fill([[0.44, -0.12], [0.44, 0.3], [0.3, 0.36], [0.08, -0.12]])
        for up in [Float(-0.24), -0.38] { pen.line([[-0.4, up], [0.4, up]], width: 0.06) }
      case .swamp:
        pen.fill(Self.round([0, 0.2], 0.24))
        pen.line([[0, 0.1], [0, -0.26]], width: 0.1)
        for side in [Float(-0.24), 0.24] { pen.line([[0, -0.08], [side * 0.7, -0.16], [side, -0.3]], width: 0.06) }
        pen.line([[-0.42, -0.36], [0.42, -0.36]], width: 0.06)
      case .ruins:
        for (index, wide) in [Float(0.44), 0.33, 0.22].enumerated() {
          let low = -0.38 + Float(index) * 0.2
          pen.fill([[-wide, low], [wide, low], [wide, low + 0.15], [-wide, low + 0.15]])
        }
        pen.fill([[-0.1, 0.22], [0.1, 0.22], [0.1, 0.38], [-0.1, 0.38]])
      }
    }
  }

  private static func round(_ middle: SIMD2<Float>, _ radius: Float) -> [SIMD2<Float>] {
    (0..<20).map { Float($0) / 20 * 2 * .pi }.map { middle + SIMD2(cos($0), sin($0)) * radius }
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
    // A road in under an arch.
    case .tunnel:
      centred { pen in
        pen.trace([
          """
          -210 -300 -210 60 -203 108 -182 152 -148 191 -105 220 -54 239 0 245 54 239 105 220 148 191 182 152 203 108 210 60 \
          210 -300 330 -300 330 60 319 138 286 210 233 272 165 320 85 350 0 360 -85 350 -165 320 -233 272 -286 210 -319 138 -330 60 -330 -300
          """,
          "-28 -300 28 -300 22 -180 -22 -180",
          "-19 -120 19 -120 14 -30 -14 -30",
          "-12 20 12 20 9 80 -9 80",
        ])
      }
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
  mutating func ring(_ middle: SIMD2<Float>, _ radius: Float, width: Float = 0.085) {
    let (outer, inner) = (radius + width / 2, radius - width / 2)
    fill(from: Self.arc(middle, [outer, outer], 0, 360), to: Self.arc(middle, [inner, inner], 0, 360))
  }

  /// What is between two outlines with as many corners.
  mutating func fill(from outer: [SIMD2<Float>], to inner: [SIMD2<Float>]) {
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
