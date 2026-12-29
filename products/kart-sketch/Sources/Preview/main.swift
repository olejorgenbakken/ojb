import Driving
import Foundation
import Shapes
import Sky
import World

// Draws the world without a graphics card, to look at it on any machine. Close to what the app shows,
// but the app decides.
//
//   swift run -c release Preview out.png [z=200] [seed=3] [altitude=20] [azimuth=150] [width=430]
//     [height=900] [left=1] [changes=feather,noSki] [steer=1] [orbit=x,y,z] [ahead=0] [jump=1]
//
// `z` is how far down the track. `steer` holds the sled over for the last half second, and `jump`
// starts a jump there. `orbit` puts the camera at a place from the sled, looking at it.

let options = Dictionary(
  CommandLine.arguments.dropFirst(2).compactMap { argument -> (String, String)? in
    let parts = argument.split(separator: "=", maxSplits: 1).map(String.init)
    return parts.count == 2 ? (parts[0], parts[1]) : nil
  }, uniquingKeysWith: { $1 })
@MainActor func number(_ name: String, _ fallback: Double) -> Double { options[name].flatMap(Double.init) ?? fallback }

let width = Int(number("width", 430))
let height = Int(number("height", 900))
let shape = Float(width) / Float(height)
let named: [String: Change] = [
  "feather": .feather, "sail": .sail, "noSki": .noSki, "noBallast": .noBallast,
]
let changes = Set((options["changes"] ?? "").split(separator: ",").compactMap { named[String($0)] })
let track = Track(seed: UInt64(number("seed", 3)), without: changes)
var sun = Sun(at: .now, from: Place(latitude: 60, longitude: 10))
sun.altitude = number("altitude", 20)
sun.azimuth = number("azimuth", 150)

var game = Game(track: track, changes: changes)
var pilot = Pilot(track, takingLeft: number("left", 1) == 1)
var world = World(track: track)
let step = 1.0 / 60
let goal = number("z", 200)
var frame = world.frame(game, step: 0, sun: sun, shape: shape)
while game.sled.z < goal, game.status == .driving {
  game.advance(by: step, input: pilot.input(for: game))
  frame = world.frame(game, step: step, sun: sun, shape: shape)
}
if options["steer"] != nil || options["jump"] != nil {
  for _ in 0..<Int(number("frames", 24)) {
    game.advance(by: step, input: Input(steer: number("steer", 0), jump: options["jump"] != nil))
    frame = world.frame(game, step: step, sun: sun, shape: shape)
  }
}
let began = Date.now
var painter = Painter(width: width, height: height, frame: frame, meshes: world.meshes)
if let orbit = options["orbit"]?.split(separator: ",").compactMap({ Float($0) }), orbit.count == 3 {
  let path = Path(track)
  painter.look(
    from: path.place(game.sled) + SIMD3(orbit[0], orbit[1], orbit[2]),
    at: path.place(game.sled + [0, 0.8, 0]))
}
painter.paint()
try painter.png().write(to: URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? "out.png"))
let instances = frame.batches.reduce(0) { $0 + $1.instances.count }
let triangles = frame.batches.reduce(0) { $0 + $1.instances.count * world.meshes[$1.mesh].triangles }
print(
  "z \(Int(game.sled.z)), parts \(game.parts), batches \(frame.batches.count), instances \(instances),",
  "triangles \(triangles), painted in \(Date.now.timeIntervalSince(began)) s")
