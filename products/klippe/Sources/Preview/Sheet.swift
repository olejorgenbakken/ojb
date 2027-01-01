import Driving
import Foundation
import World

/// All the signs or cars as they are drawn in the menus, each as a file: `Preview folder sheet=1`.
enum Sheet {
  static func write(to folder: URL) throws {
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    func save(_ badge: Badge, _ name: String, _ size: SIMD2<Float> = [1.2, 1.2]) throws {
      try Data(svg(badge, size).utf8).write(to: folder.appending(path: "\(name).svg"))
    }
    for upgrade in Upgrade.allCases { for level in 1...upgrade.highestLevel { try save(Badge(upgrade, level: level), "\(upgrade.rawValue)-\(level)") } }
    for model in Model.allCases { try save(Badge(model), "car-\(model.rawValue)", Badge.ofCar + 0.08) }
  }

  private static func svg(_ badge: Badge, _ size: SIMD2<Float>) -> String {
    func hex(_ colour: UInt32) -> String { "#" + String(format: "%06X", colour) }
    func number(_ value: Float) -> String { String(format: "%.1f", value * 100) }
    var metals: [String] = []
    let paths = badge.layers.filter { !$0.shapes.isEmpty }.map { layer -> String in
      let line = layer.shapes.map { "M" + $0.map { "\(number($0.x)) \(number(-$0.y))" }.joined(separator: "L") + "Z" }.joined()
      var fill = hex(layer.colour)
      if let end = layer.end {
        let name = "m\(layer.colour)"
        if metals.isEmpty {
          metals.append(
            "<linearGradient id=\"\(name)\" gradientUnits=\"userSpaceOnUse\" x1=\"-50\" y1=\"-50\" x2=\"50\" y2=\"50\"><stop offset=\".35\" stop-color=\"\(fill)\"/><stop offset=\"1\" stop-color=\"\(hex(end))\"/></linearGradient>")
        }
        fill = "url(#\(name))"
      }
      return "<path fill=\"\(fill)\" d=\"\(line)\"/>"
    }
    let box = "\(number(-size.x / 2)) \(number(-size.y / 2)) \(number(size.x)) \(number(size.y))"
    return "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"\(box)\"><defs>\(metals.joined())</defs>\(paths.joined())</svg>"
  }
}
