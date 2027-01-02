import Shapes
import Testing

@testable import Driving
@testable import World

private func sock(_ wind: Double, _ clock: Double = 0) -> Batch {
  Sock.hung(from: .zero, ahead: [wind < 0 ? -1 : 1, 0, 0], radius: 0.2, long: 1, wind: wind, clock: clock, dark: 0)
}

/// Pale and dark by turns, so that it is seen without colours.
@Test func theSockHasFourBands() {
  let cloth = sock(4).instances.map(\.colour.xyz).filter { $0 == Palette.rock || $0 == Palette.stone }
  #expect(cloth.reduce(into: [SIMD3<Float>]()) { if $0.last != $1 { $0.append($1) } }.count == 4)
  func light(_ colour: SIMD3<Float>) -> Float { colour.dot([0.2126, 0.7152, 0.0722]) }
  #expect((light(Palette.stone) + 0.05) / (light(Palette.rock) + 0.05) >= 3)
}

/// Without wind it hangs still, however long it is looked at. In wind it moves, and is lifted higher the stronger it is.
@Test func theSockIsStillInDeadCalm() {
  func seen(_ wind: Double, _ clock: Double) -> [Transform] { sock(wind, clock).instances.map(\.transform) }
  #expect(seen(0, 0) == seen(0, 7.3) && seen(5, 0) != seen(5, 7.3))
  func low(_ wind: Double) -> Float { sock(wind).instances.map(\.transform.w.y).min()! }
  #expect(low(0) < low(3) && low(3) < low(7))
}

/// Some of the jumps in a wind that is felt have one, on every kind of track, and the others have none. It stands on the road where the car
/// jumps from, and hangs out from it. The same one is there however often it is asked for, also when more of the track is known.
@Test func socksStandWhereTheWindIsFelt() {
  var (standing, windy) = (0, 0)
  for seed in 1...80 as ClosedRange<UInt64> {
    var track = Track(seed: seed, biome: Biome.allCases[Int(seed) % 6])
    var before: [Int] = []
    while true {
      let game = Game(track: track)
      let all = Sock.platforms(of: game)
      // Where a way leads out of the wind, there is none behind the car any more either.
      #expect(all.starts(with: before.filter { abs(game.wind(from: $0)) >= 1.5 }) && all.allSatisfy { abs(game.wind(from: $0)) >= 1.5 })
      for index in all {
        let (here, wind) = (track.platforms[index], game.wind(from: index))
        let one = Sock.standing(on: here, wind: wind, path: Path(track), clock: 0, dark: 0)
        let middle = Path(track).place([here.centre.x, here.top, here.end - 5])
        let away = one.cloth.instances.map { (($0.transform.w.xyz - middle) * [1, 0, 1]).length }
        #expect(away.min()! > Float(here.size.x) / 2 - 1 && away.last! > away[0], "seed \(seed): \(away)")
      }
      before = all
      guard track.nextChoice != nil else {
        standing += all.count
        windy += track.platforms.indices.count { abs(game.wind(from: $0)) >= 1.5 }
        break
      }
      track = track.taking(.left)
    }
  }
  let share = Double(standing) / Double(windy)
  #expect(share > 0.1 && share < 0.35, "\(share)")
  // None in dead calm, and none when the weather is not windy.
  var calm = Track(seed: 3, weather: .windy)
  calm.winds = calm.winds.map { _ in 0 }
  #expect(Sock.platforms(of: Game(track: calm)).isEmpty)
  #expect(Sock.platforms(of: Game(track: Track(seed: 3, weather: .clear))).isEmpty)
}
