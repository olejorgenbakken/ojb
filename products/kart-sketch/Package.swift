// swift-tools-version: 6.2
import PackageDescription

var targets: [Target] = [
  .target(name: "Driving"),
  .target(name: "Sky"),
  .target(name: "Shapes"),
  .target(name: "World", dependencies: ["Driving", "Shapes", "Sky"]),
  .executableTarget(name: "Preview", dependencies: ["World"]),
  .testTarget(name: "DrivingTests", dependencies: ["Driving"]),
  .testTarget(name: "SkyTests", dependencies: ["Sky"]),
  .testTarget(name: "WorldTests", dependencies: ["World"]),
]

#if os(macOS)
  targets.append(.executableTarget(name: "Sketch", dependencies: ["World"]))
#endif

let package = Package(
  name: "KartSketch",
  platforms: [.macOS("26.0")],
  targets: targets,
  swiftLanguageModes: [.v6]
)
