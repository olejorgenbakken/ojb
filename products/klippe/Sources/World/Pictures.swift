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
  public static func shapes(of road: RoadType) -> [[SIMD2<Float>]] { drawing(of: road).shapes }
  public static func shapes(of weather: Weather, in biome: Biome) -> [[SIMD2<Float>]] { drawing(of: weather, in: biome).shapes }
  public static func shapes(of biome: Biome) -> [[SIMD2<Float>]] { drawing(of: biome).shapes }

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

  private static func drawing(of road: RoadType) -> Pen {
    switch road {
    case .road: centred { $0.trace(Outlines.road) }
    case .easy: centred { $0.trace(Outlines.easy) }
    case .bends: draw { $0.trace(Outlines.bends) }
    case .bumps: draw { $0.trace(Outlines.bumps) }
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
