import Driving

/// The approved pictures of the number plates and the six places behind them, from `plates.json`: flat shapes on a plate of 200 by 100, y down,
/// with 16 more on all sides. One line there is one picture.
public struct PlateArt: Decodable, Sendable {
  public struct Shape: Decodable, Sendable {
    let d: String
    let clip: String?
    /// `#RRGGBB`, or the number of one of the tones of the place, or `d` for what is deepest there.
    let fill: String?
    let line: String?
    public let width: Double?
    public let dash: [Double]?
    public let opacity: Double?

    public var path: [Step] { Step.all(in: d) }
    /// Only what is inside this is seen. A hole in it is a hole.
    public var opening: [Step]? { clip.map(Step.all) }
  }

  public enum Step: Equatable, Sendable {
    case move(SIMD2<Double>), line(SIMD2<Double>)
    case bend(SIMD2<Double>, to: SIMD2<Double>)
    case curve(SIMD2<Double>, SIMD2<Double>, to: SIMD2<Double>)
    case close

    /// Written as in SVG, with only `M`, `L`, `Q`, `C` and `Z`, and never relative.
    static func all(in text: String) -> [Step] {
      var (steps, letter, start) = ([Step](), Character("Z"), text.startIndex)
      func add(_ end: String.Index) {
        let numbers = text[start..<end].split(separator: " ").compactMap { Double($0) }
        let places = stride(from: 0, to: numbers.count - 1, by: 2).map { SIMD2(numbers[$0], numbers[$0 + 1]) }
        switch (letter, places.count) {
        case ("M", 1): steps.append(.move(places[0]))
        case ("L", 1): steps.append(.line(places[0]))
        case ("Q", 2): steps.append(.bend(places[0], to: places[1]))
        case ("C", 3): steps.append(.curve(places[0], places[1], to: places[2]))
        default: break
        }
      }
      for index in text.indices where text[index].isLetter {
        add(index)
        (letter, start) = (text[index], text.index(after: index))
        if letter == "Z" { steps.append(.close) }
      }
      add(text.endIndex)
      return steps
    }
  }

  struct Picture: Decodable, Sendable {
    let sun: [Double]?
    let sky: [String]?
    /// Nothing of the place is behind it.
    let isBare: Bool?
    /// The road it stands on, in place of the ground.
    let road: [Shape]?
    let back: [Shape]?
    let hero: [Shape]
  }

  struct Land: Decodable, Sendable {
    let tones: [String]
    let sky: [String]
    let far, mid, front: [Shape]
  }

  let lands: [String: Land]
  let pictures: [String: Picture]

  /// What one plate is drawn from, from the furthest away.
  public struct Layers: Sendable {
    public let far, mid, front, hero: [Shape]
    /// The front is a road over the deep, and not the ground of the place.
    public let isRoad: Bool
    /// Where the light in the sky comes from.
    public let sun: SIMD2<Double>
    /// At the top, and at the edge of the land. Only a common one shows it.
    public let sky: [UInt32]
    public let deep: UInt32
    let tones: [String]

    public func fill(_ shape: Shape) -> UInt32? { shape.fill.map(colour) }
    public func line(_ shape: Shape) -> UInt32? { shape.line.map(colour) }
    private func colour(_ text: String) -> UInt32 { PlateArt.colour(text == "d" ? tones[3] : Int(text).map { tones[$0] } ?? text) }
  }

  /// In the place where it was found, or on a plain road when that is not known.
  public func layers(of achievement: Achievement, in place: Biome?) -> Layers {
    let isTurned = achievement == .elsewhere && place == .peaks
    let picture = pictures[isTurned ? "elsewhereInPeaks" : achievement.rawValue]!
    let land = lands[place?.rawValue ?? "road"]!
    let isBare = picture.isBare == true
    return Layers(
      far: isBare ? [] : land.far, mid: (isBare ? [] : land.mid) + (picture.back ?? []), front: picture.road ?? land.front, hero: picture.hero,
      isRoad: picture.road != nil || place == nil, sun: picture.sun.map { SIMD2($0[0], $0[1]) } ?? SIMD2(100, 40),
      sky: ((place == nil ? nil : picture.sky) ?? land.sky).map(Self.colour), deep: Self.colour(land.tones[3]), tones: land.tones)
  }

  /// Only the place, for the sticker on the back.
  public func layers(of place: Biome) -> Layers {
    let land = lands[place.rawValue]!
    return Layers(
      far: land.far, mid: land.mid, front: land.front, hero: [], isRoad: false, sun: .zero, sky: land.sky.map(Self.colour),
      deep: Self.colour(land.tones[3]), tones: land.tones)
  }

  private static func colour(_ text: String) -> UInt32 { UInt32(text.dropFirst(), radix: 16) ?? 0 }
}
