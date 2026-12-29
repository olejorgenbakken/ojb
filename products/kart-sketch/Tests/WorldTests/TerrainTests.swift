import Driving
import Shapes
import Sky
import Testing

@testable import World

/// The highest snow or rock at each place, seen from above.
private func heights(of meshes: [Mesh], at places: [SIMD2<Float>]) -> [Float] {
  let cell: Float = 4
  func cellOf(_ place: SIMD2<Float>) -> SIMD2<Int32> {
    SIMD2<Int32>((place / cell).rounded(.down))
  }
  let cells = Dictionary(grouping: places.indices) { cellOf(places[$0]) }
  var highest = Array(repeating: -Float.infinity, count: places.count)
  for mesh in meshes {
    for index in stride(from: 0, to: mesh.indices.count, by: 3) {
      let corners = (0..<3).map { mesh.vertices[Int(mesh.indices[index + $0])].position }
      let flat = corners.map { SIMD2($0.x, $0.z) }
      let low = cellOf(pointwiseMin(pointwiseMin(flat[0], flat[1]), flat[2]))
      let high = cellOf(pointwiseMax(pointwiseMax(flat[0], flat[1]), flat[2]))
      let (one, two) = (flat[1] - flat[0], flat[2] - flat[0])
      let area = one.x * two.y - two.x * one.y
      guard abs(area) > 1e-6 else { continue }
      for x in low.x...high.x {
        for y in low.y...high.y {
          for place in cells[SIMD2(x, y)] ?? [] {
            let from = places[place] - flat[0]
            let b = (from.x * two.y - two.x * from.y) / area
            let c = (one.x * from.y - from.x * one.y) / area
            guard b >= 0, c >= 0, b + c <= 1 else { continue }
            let height =
              corners[0].y + (corners[1].y - corners[0].y) * b + (corners[2].y - corners[0].y) * c
            highest[place] = max(highest[place], height)
          }
        }
      }
    }
  }
  return highest
}

private func flat(_ place: SIMD3<Float>) -> SIMD2<Float> { [place.x, place.z] }

/// The last meshes are the mountains far away, which are not in their place yet.
private func near(_ terrain: Terrain) -> [Mesh] { terrain.meshes.dropLast(Peaks().meshes.count) }

@Test(arguments: 1...3 as ClosedRange<UInt64>)
func floorsAreFlatWhereTheRulesSaySo(seed: UInt64) {
  let track = Track(seed: seed)
  let path = Path(track)
  var places: [SIMD2<Float>] = []
  var tops: [Float] = []
  for floor in track.floors {
    for across in stride(from: -0.49, through: 0.49, by: 0.14) {
      for along in stride(from: 0.1, to: floor.size.z, by: 1.3) {
        let x = floor.centre.x + floor.size.x * across
        places.append(flat(path.place([x, 0, floor.start + along])))
        tops.append(Float(floor.top))
      }
    }
  }
  let found = heights(of: near(Terrain(track: track, path: path)), at: places)
  #expect(zip(found, tops).allSatisfy { abs($0 - $1) < 0.001 })
}

@Test(arguments: 1...3 as ClosedRange<UInt64>)
func gapsAreDeep(seed: UInt64) {
  let track = Track(seed: seed)
  let path = Path(track)
  var places: [SIMD2<Float>] = []
  var tops: [Float] = []
  for (index, floor) in track.floors.enumerated().dropFirst() {
    let end = track.floors[..<index].map(\.end).filter { $0 <= floor.start }.max() ?? floor.start
    for across in [-0.5, 0, 0.5] {
      for share in [0.35, 0.5, 0.65] {
        let z = end + (floor.start - end) * share
        places.append(flat(path.place([floor.centre.x + floor.size.x * across, 0, z])))
        tops.append(Float(floor.top))
      }
    }
  }
  let found = heights(of: near(Terrain(track: track, path: path)), at: places)
  #expect(zip(found, tops).allSatisfy { $0 < $1 - 10 })
}

/// From where the sled jumps, nothing hides where the next two floors begin. It looks as high up as the
/// poles there, since a floor that is higher can hide the first snow on the one behind it.
@Test(arguments: 1...3 as ClosedRange<UInt64>)
func theWayAheadIsClear(seed: UInt64) {
  let track = Track(seed: seed)
  let path = Path(track)
  var places: [SIMD2<Float>] = []
  var lines: [Float] = []
  for (index, floor) in track.floors.enumerated() {
    let eye = path.place([floor.centre.x * 0.7, floor.top + 5, floor.end - 7])
    for next in track.floors.dropFirst(index + 1).prefix(2) where next.start > floor.end {
      let target = path.place([next.centre.x, next.top + 1.2, next.start])
      for share in stride(from: Float(0.02), to: 1, by: 0.02) {
        let place = eye + (target - eye) * share
        places.append(flat(place))
        lines.append(place.y)
      }
    }
  }
  let found = heights(of: near(Terrain(track: track, path: path)), at: places)
  #expect(zip(found, lines).allSatisfy { $0 < $1 })
}

@Test(arguments: 1...3 as ClosedRange<UInt64>)
func terrainKeepsToItsTriangles(seed: UInt64) {
  let track = Track(seed: seed)
  let path = Path(track)
  var terrain = Terrain(track: track, path: path)
  var game = Game(track: track)
  var pilot = Pilot(track, takingLeft: true)
  while game.status == .driving {
    for _ in 0..<30 { game.advance(by: 1.0 / 60, input: pilot.input(for: game)) }
    let moment = Moment(game: game, path: path, clock: 0, step: 0.5, camera: Camera(), dark: 0)
    let batches = terrain.batches(at: moment)
    let triangles = batches.reduce(0) { $0 + $1.instances.count * terrain.meshes[$1.mesh].triangles }
    #expect(triangles <= 160_000)
  }
}
