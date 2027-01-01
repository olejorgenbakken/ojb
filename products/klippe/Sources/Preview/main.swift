import Driving
import Foundation
import Shapes
import World

// Draws the world without a graphics card, to look at it on any machine. The light, the shadows and the
// snow are the same as in the app, line by line, but the app decides.
//
//   swift run -c release Preview out.png [z=200] [seed=3] [altitude=20] [azimuth=150] [width=430]
//     [height=900] [left=1] [changes=airjump,tripod] [steer=1] [orbit=x,y,z] [jump=1]
//     [frames=24] [fine=2]
//
// `Scenario` says what most of them do. `orbit` puts the camera at a place from the car, looking at it.
// `sheet=1` writes the signs of the upgrades and the boards of the cars to a folder instead. `car=cart` and `upgrades=turbo:2,wings`
// show one of the six cars, which the rules do not know yet.
// `fine=1` is quicker, with rough edges. `whole=1` leaves nothing out, and must give the same picture.

if CommandLine.arguments.contains("sheet=1") {
  try Sheet.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
  exit(0)
}
// SKETCH: `nature=1` asks for a kind of nature in its place.
Nature.asked = CommandLine.arguments.compactMap { $0.hasPrefix("nature=") ? Int($0.dropFirst(7)) : nil }.last
Paving.isAsked = CommandLine.arguments.contains("paved=1")
let scenario = Scenario(CommandLine.arguments.dropFirst(2))
let began = Date.now
var frame = scenario.frame
if let shell = scenario.options["car"].flatMap(Shell.init) {
  let upgrades = (scenario.options["upgrades"] ?? "").split(separator: ",").compactMap { one -> (Upgrade, Int)? in
    let parts = one.split(separator: ":")
    return Upgrade(rawValue: String(parts[0])).map { ($0, parts.count > 1 ? Int(parts[1]) ?? 1 : 1) }
  }
  frame.show(shell, upgrades: Dictionary(uniqueKeysWithValues: upgrades))
}
var painter = Painter(
  width: scenario.width, height: scenario.height, fine: Int(scenario.number("fine", 2)),
  frame: frame, meshes: World.meshes)
if let orbit = scenario.options["orbit"]?.split(separator: ",").compactMap({ Float($0) }),
  orbit.count == 3
{
  let path = Path(scenario.track)
  painter.look(
    from: path.place(scenario.game.car) + SIMD3(orbit[0], orbit[1], orbit[2]),
    at: path.place(scenario.game.car + [0, 0.8, 0]))
}
if scenario.options["whole"] != nil { painter.isWhole = true }
painter.paint()
try painter.png().write(to: URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? "out.png"))
print(scenario.summary + ", painted in \(Date.now.timeIntervalSince(began)) s")
