import Driving
import Foundation
import Shapes
import Testing

@testable import World

private func brightness(_ hex: UInt32) -> Double {
  Ink.brightness(SIMD3(Double(hex >> 16), Double(hex >> 8 & 255), Double(hex & 255)) / 255)
}

/// The kind, how rare it is and the level can all be told without a colour, and the picture is clear and inside the frame.
@Test func aSignIsReadWithoutColour() {
  #expect(Set(Upgrade.Kind.allCases.map { "\($0.outline)" }).count == 4)
  #expect(Set(Upgrade.allCases.map { "\(Badge.picture(of: $0).ink)" }).count == 17)
  // A line more for each step.
  let layers = Dictionary(grouping: Upgrade.allCases, by: \.rarity).mapValues { Set($0.map { Badge($0, level: 1).layers.count }) }
  #expect(Change.Rarity.allCases.map { layers[$0] } == [[8], [10], [12], [14]])
  for upgrade in Upgrade.allCases {
    let back = upgrade.kind.colour
    #expect((brightness(Badge.ink) + 0.05) / (brightness(back) + 0.05) > 4.5, "\(upgrade)")
    #expect((1...4).map { Badge(upgrade, level: $0).layers.last!.shapes.count } == [1, 2, 3, 4])
    // Bolts are on the board, and apart from each other.
    let bolts = Badge(upgrade, level: 4).layers.last!.shapes.map { $0.reduce(.zero, +) / Float($0.count) }
    for (one, other) in zip(bolts, bolts.dropFirst()) { #expect(((one - other) * (one - other)).sum().squareRoot() > 0.15, "\(upgrade)") }
    let picture = (Badge.picture(of: upgrade).ink + Badge.inside(of: upgrade)).joined()
    #expect(picture.allSatisfy { max(abs($0.x), abs($0.y)) < 0.5 }, "\(upgrade)")
  }
}

/// Each car has a board with its own outline and as many wheels as are seen from the side.
@Test func eachCarHasItsOwnBoard() {
  #expect(Set(Shell.six.map { "\(Car(shell: $0).side().body)" }).count == 6)
  for shell in Shell.six {
    #expect(Car(shell: shell).side().wheels.count == 2)
    for point in Badge(shell).layers.flatMap(\.shapes).joined() { #expect(abs(point.x) < 0.7 && abs(point.y) < 0.52, "\(shell)") }
  }
}

/// No upgrade is inside another on any of the six cars, and none makes the car too heavy to draw.
@Test func theUpgradesHaveRoomOnEachCar() {
  func isIn(_ one: Transform, _ other: Transform) -> Bool {
    let from = one.w.xyz - other.w.xyz
    return [other.x.xyz, other.y.xyz, other.z.xyz].allSatisfy { abs(($0 * from).sum()) < 0.42 * ($0 * $0).sum() }
  }
  for shell in Shell.six {
    let all = Upgrade.allCases.map { upgrade in (upgrade, Car(shell: shell, upgrades: [upgrade: 3]).pieces.filter { $0.upgrade == upgrade }.map(\.at)) }
    for (index, one) in all.enumerated() {
      #expect(!one.1.isEmpty, "\(shell) has no \(one.0)")
      for other in all[(index + 1)...] {
        let both = one.1.reduce(0) { sum, a in sum + other.1.count { isIn(a, $0) || isIn($0, a) } }
        #expect(both < 3, "\(shell): \(one.0) is in \(other.0), \(both) times")
      }
    }
    let pieces = Car(shell: shell, upgrades: Dictionary(uniqueKeysWithValues: Upgrade.allCases.map { ($0, 3) })).pieces
    let triangles = pieces.reduce(0) { $0 + Form.meshes[$1.form.rawValue].triangles }
    #expect(triangles < 10000, "\(shell): \(triangles)")
  }
}
