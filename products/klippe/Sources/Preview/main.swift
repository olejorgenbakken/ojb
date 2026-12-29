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
// `Scenario` says what most of them do. `orbit` puts the camera at a place from the car, looking at it or at `aim=0,0.8,0`
// from it, with `zoom=0.58` as half the height of the view and `roll=0.1`. `loose=x,y,z,turn,pitch,roll;...` adds a block
// from the roof at each place from the car, as when one is lost. `landing=0` leaves out what shows where the car will land.
// `fine=1` is quicker, with rough edges.

let scenario = Scenario(CommandLine.arguments.dropFirst(2))
let began = Date.now
var frame = scenario.frame
let path = Path(scenario.track)
let car = scenario.game.car
func numbers(_ text: some StringProtocol) -> [Double] { text.split(separator: ",").compactMap { Double($0) } }
func place(_ name: String) -> SIMD3<Double>? {
  scenario.options[name].map { numbers($0) }.flatMap { $0.count == 3 ? [$0[0], $0[1], $0[2]] : nil }
}

let block = SIMD3<Float>(0.24, 0.24, 0.9)
func isLuggage(_ one: Instance) -> Bool { (one.transform.size - block).length < 0.001 }
if let loose = scenario.options["loose"],
  let luggage = frame.batches.firstIndex(where: { $0.instances.contains(where: isLuggage) }),
  let one = frame.batches[luggage].instances.first(where: isLuggage)
{
  for n in loose.split(separator: ";").map({ numbers($0) }) where n.count == 6 {
    var lost = one
    lost.transform = path.transform(
      at: car + [n[0], n[1], n[2]], turn: Float(n[3]), pitch: Float(n[4]), roll: Float(n[5]), scale: block)
    frame.batches[luggage].instances.append(lost)
  }
}
if scenario.number("landing", 1) == 0 {
  for index in frame.batches.indices {
    frame.batches[index].instances.removeAll { $0.look.w == 0 && abs($0.transform.size.y - 0.04) < 0.001 }
  }
}

var painter = Painter(
  width: scenario.width, height: scenario.height, fine: Int(scenario.number("fine", 2)), frame: frame,
  meshes: scenario.world.meshes)
if let orbit = place("orbit") {
  painter.look(
    from: path.place(car) + SIMD3<Float>(orbit), at: path.place(car + (place("aim") ?? [0, 0.8, 0])),
    zoom: scenario.options["zoom"].flatMap(Float.init), roll: Float(scenario.number("roll", 0)))
}
painter.paint()
try painter.png(isUnderWords: scenario.options["preview"] != nil).write(to: URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? "out.png"))
print(scenario.summary + ", painted in \(Date.now.timeIntervalSince(began)) s")
if scenario.options["list"] != nil {
  print("car", car)
  for one in scenario.track.platforms.prefix(40) { print(one.start, one.end, one.centre.x, one.size.x, one.top) }
}

extension Transform {
  /// How large a box is.
  fileprivate var size: SIMD3<Float> { [x.xyz.length, y.xyz.length, z.xyz.length] }
}
