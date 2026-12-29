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
// `eye=x,y,z` and `at=x,y,z` do it at places on the track, across, up and along, with `zoom=0.58` as half the height of
// the view and `roll=0.1`. `slice=0,3` is the first of three pictures that are one wide view. `shapes=file` adds what is
// not in the game, such as words: a triangle on each line, three places on the track and a colour that is not sRGB.
// `fine=1` is quicker, with rough edges.

let scenario = Scenario(CommandLine.arguments.dropFirst(2))
let began = Date.now
var (frame, meshes) = (scenario.frame, scenario.world.meshes)
let path = Path(scenario.track)
func numbers(_ name: String) -> [Double]? { scenario.options[name]?.split(separator: ",").compactMap { Double($0) } }
if let file = scenario.options["shapes"] {
  var added: [SIMD3<Float>: Mesh] = [:]
  for line in try String(contentsOfFile: file, encoding: .utf8).split(separator: "\n") {
    let n = line.split(separator: " ").compactMap { Double($0) }
    let corners = [0, 3, 6].map { path.place([n[$0], n[$0 + 1], n[$0 + 2]]) }
    let normal = (corners[1] - corners[0]).cross(corners[2] - corners[0]).normalized
    added[SIMD3(Float(n[9]), Float(n[10]), Float(n[11])), default: Mesh()]
      .add(triangle: corners[0], corners[1], corners[2], normal: normal)
  }
  for (colour, mesh) in added {
    frame.batches.append(Batch(mesh: meshes.count, instances: [Instance(Transform(), grey: 1, colour: colour)]))
    meshes.append(mesh)
  }
}
var painter = Painter(
  width: scenario.width, height: scenario.height, fine: Int(scenario.number("fine", 2)), frame: frame, meshes: meshes)
if let orbit = scenario.options["orbit"]?.split(separator: ",").compactMap({ Float($0) }),
  orbit.count == 3
{
  painter.look(
    from: path.place(scenario.game.car) + SIMD3(orbit[0], orbit[1], orbit[2]),
    at: path.place(scenario.game.car + [0, 0.8, 0]))
}
if let eye = numbers("eye"), let at = numbers("at"), eye.count == 3, at.count == 3 {
  painter.look(
    from: path.place([eye[0], eye[1], eye[2]]), at: path.place([at[0], at[1], at[2]]),
    zoom: Float(scenario.number("zoom", 0.577)), roll: Float(scenario.number("roll", 0)))
}
if let slice = numbers("slice"), slice.count == 2 { painter.slice(Int(slice[0]), of: Int(slice[1])) }
painter.paint()
try painter.png(isUnderWords: scenario.options["preview"] != nil).write(to: URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? "out.png"))
print(scenario.summary + ", painted in \(Date.now.timeIntervalSince(began)) s")
if scenario.options["list"] != nil {
  print("car", scenario.game.car)
  for one in scenario.track.platforms.prefix(40) { print(one.start, one.end, one.centre.x, one.size.x, one.top) }
}
