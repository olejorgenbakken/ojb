import Foundation
import Shapes
import World

// Draws the world without a graphics card, to look at it on any machine. The light, the shadows and the
// paintings are the same as in the app, line by line, but the app decides. `shots.sh` draws a fixed set.
//
//   swift run -c release Preview out.png [z=200] [seed=3] [altitude=20] [azimuth=150] [width=430]
//     [height=900] [left=1] [changes=feather,noSki] [steer=1] [jump=1] [frames=24] [gap=8] [fine=2]
//     [orbit=x,y,z] [only=Contraption] [close=Nature.hut] [black=1]
//
// `Scenario` says what most of them do. `fine=1` is quicker, with rough edges.
//
// - `orbit` puts the camera at a place from the sled, to its right, up and ahead, looking at it.
// - `only` leaves out all but one part of the world.
// - `close` shows the nearest of one thing and what sits on it, alone. Its name is the part of the world and
//   the name of the mesh. A wrong name gives a list of the right ones.
// - `black` draws the outlines: all that is not ground or sky is black.

let scenario = Scenario(CommandLine.arguments.dropFirst(2))
let meshes = scenario.world.meshes
let began = Date.now
let path = Path(scenario.track)
let sled = path.place(scenario.game.sled)
var frame = scenario.frame
var eye: SIMD3<Float>?
var target = sled + [0, 0.8, 0]
var reach: Float?
let ground = [
  "Terrain.track", "Terrain.polished", "Terrain.rock", "Terrain.snow", "Terrain.ground", "Spray.shadow",
  "Spray.strip",
]

if let only = scenario.options["only"] {
  frame.batches.removeAll { !meshes[$0.mesh].name.hasPrefix(only) }
  frame.lamps = []
}
if let orbit = scenario.options["orbit"]?.split(separator: ",").compactMap({ Float($0) }), orbit.count == 3 {
  let turned = Transform(turn: path.heading(at: scenario.game.sled.z)) * [orbit[0], orbit[1], orbit[2], 0]
  eye = sled + turned.xyz
}
if let close = scenario.options["close"] {
  func ball(_ mesh: Int, _ instance: Instance) -> (middle: SIMD3<Float>, radius: Float) {
    let (bounds, place) = (meshes[mesh].bounds, instance.transform)
    let scale = max(place.x.xyz.length, place.y.xyz.length, place.z.xyz.length)
    return ((place * SIMD4(bounds.middle, 1)).xyz, bounds.radius * scale)
  }
  let part = close.prefix { $0 != "." }
  let all = frame.batches.filter { meshes[$0.mesh].name == close }
    .flatMap { batch in batch.instances.map { ball(batch.mesh, $0) } }
    .sorted { ($0.middle - sled).length < ($1.middle - sled).length }
  guard let (middle, radius) = all.first else {
    let names = Set(frame.batches.map { meshes[$0.mesh].name }).sorted().joined(separator: " ")
    print("No \(close) at z \(Int(scenario.game.sled.z)). There is: \(names)")
    exit(1)
  }
  for index in frame.batches.indices {
    let mesh = frame.batches[index].mesh
    guard meshes[mesh].name.hasPrefix(part), !ground.contains(meshes[mesh].name) else {
      frame.batches[index].instances = []
      continue
    }
    frame.batches[index].instances.removeAll {
      let other = ball(mesh, $0)
      let away = (other.middle - middle).length
      // What is closer to another one of the same kind belongs to that.
      let isOthers = all.dropFirst().contains { ($0.middle - other.middle).length < away }
      return isOthers || away > radius || !(0.1..<1.6).contains(other.radius / radius)
    }
  }
  frame.batches.removeAll { $0.instances.isEmpty }
  // From the side of the camera of the game, a little above and to the right.
  let back = (frame.camera.eye - middle) * [1, 0, 1]
  let side = SIMD3(0, 1, 0).cross(back.normalized)
  target = middle
  eye = target + (back.normalized + side * 0.6 + [0, 0.35, 0]) * radius * 4
  reach = 0.27
}

var painter = Painter(
  width: scenario.width, height: scenario.height, fine: Int(scenario.number("fine", 2)), frame: frame,
  meshes: meshes)
painter.hasHaze = scenario.options["close"] == nil
if let eye { painter.look(from: eye, at: target, reach: reach) }
if scenario.options["black"] != nil {
  painter.isBlack = { mesh in
    let name = meshes[mesh].name
    return !(name.hasPrefix("Weather") || name.hasPrefix("Terrain.peak") || ground.contains(name))
  }
}
painter.paint()
try painter.png().write(to: URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? "out.png"))
print(scenario.summary + ", painted in \(Date.now.timeIntervalSince(began)) s")
