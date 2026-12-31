import Driving
import Foundation
import Shapes

/// How a car is built, which the rules know nothing about. The six that are to be there, and then those that go when the rules
/// follow: `rally`, `soapbox` and `trike`.
public enum Shell: String, CaseIterable, Sendable {
  case commuter, cart, monster, paper, bus, buggy
  case rally, soapbox, trike

  public static let six: [Shell] = [.commuter, .cart, .monster, .paper, .bus, .buggy]

  init(_ model: Model) { self = Shell(rawValue: model.rawValue)! }

  public var rarity: Change.Rarity {
    switch self {
    case .commuter, .monster, .rally, .soapbox, .trike: .common
    case .bus: .uncommon
    case .cart, .paper: .rare
    case .buggy: .legendary
    }
  }
}

extension Car {
  /// Its outline from the right, with the front to the right: what is painted, what is dark on it, and its wheels.
  func side() -> (body: [[SIMD2<Float>]], dark: [[SIMD2<Float>]], wheels: [(middle: SIMD2<Float>, radius: Float)]) {
    let ofWheels: [Form] = [.tyre, .slick, .hub, .nut]
    var (body, dark) = (Pen(width: 0), Pen(width: 0))
    for piece in pieces where !ofWheels.contains(piece.form) && piece.upgrade == nil {
      let mesh = Form.meshes[piece.form.rawValue]
      let corners = mesh.vertices.map { vertex -> SIMD2<Float> in
        let at = piece.at * SIMD4(vertex.position, 1)
        return [at.z, at.y]
      }
      // What is small would only be crumbs along the edge.
      let size = corners.reduce(corners[0], pointwiseMax) - corners.reduce(corners[0], pointwiseMin)
      guard size.max() > 0.12 else { continue }
      guard piece.colour == Self.glass || piece.colour == Self.mark else {
        // All that is painted is one outline, so nothing is seen where two pieces meet.
        body.fill(Self.hull(corners))
        continue
      }
      // Only what is on the side, so that each window is one.
      for first in stride(from: 0, to: mesh.indices.count, by: 3) {
        let (a, b, c) = (Int(mesh.indices[first]), Int(mesh.indices[first + 1]), Int(mesh.indices[first + 2]))
        let normal = (piece.at * SIMD4(mesh.vertices[a].normal, 0)).xyz.normalized
        if normal.x > 0.7 { dark.fill([corners[a], corners[b], corners[c]]) }
      }
    }
    return (body.shapes, dark.shapes, mounts.wheels.filter { $0.x >= 0 }.map { ([$0.z, $0.size / 2], $0.size / 2) })
  }

  /// The smallest shape that bulges outwards around some points.
  private static func hull(_ points: [SIMD2<Float>]) -> [SIMD2<Float>] {
    let sorted = points.sorted { ($0.x, $0.y) < ($1.x, $1.y) }
    func half(_ points: some Sequence<SIMD2<Float>>) -> [SIMD2<Float>] {
      var line: [SIMD2<Float>] = []
      for point in points {
        while let last = line.last, line.count > 1 {
          let (one, two) = (last - line[line.count - 2], point - last)
          if one.x * two.y - one.y * two.x > 0 { break }
          line.removeLast()
        }
        line.append(point)
      }
      return line.dropLast()
    }
    return half(sorted) + half(sorted.reversed())
  }
}

extension Frame {
  /// With one of the six cars where the car stands, for pictures of them until the rules know them.
  public mutating func show(_ shell: Shell, upgrades: [Upgrade: Int]) {
    let forms = Blocks.ofCar.lowerBound
    // The body of the car that is there tells where the car is.
    guard let tub = batches.first(where: { $0.mesh == forms + Form.rallyTub.rawValue })?.instances.first else { return }
    let (own, at) = (Form.rallyTub.own, tub.transform)
    var place = Transform(at.x / own.size.x, at.y / own.size.y, at.z / own.size.z, at.w)
    place.w = place * SIMD4(-own.at, 1)
    batches.removeAll { Blocks.ofCar.contains($0.mesh) }
    let pieces = Car(shell: shell, upgrades: upgrades).pieces
    for form in Form.allCases {
      let instances = pieces.filter { $0.form == form }.map { piece -> Instance in
        if !piece.hasOwnColour, let upgrade = piece.upgrade, let metal = Alloy(rawValue: upgrade.rarity.rawValue) {
          return Instance(place * piece.at, metal: metal, glow: max(0.12, piece.glow))
        }
        return Instance(place * piece.at, grey: 1, glow: piece.glow, colour: piece.colour)
      }
      if !instances.isEmpty { batches.append(Batch(mesh: forms + form.rawValue, instances: instances, of: .car)) }
    }
  }
}
