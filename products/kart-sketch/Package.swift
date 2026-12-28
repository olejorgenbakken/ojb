// swift-tools-version: 6.2
import PackageDescription

var targets: [Target] = [
  .target(name: "Driving"),
  .testTarget(name: "DrivingTests", dependencies: ["Driving"]),
]

#if os(macOS)
  targets.append(.executableTarget(name: "Sketch", dependencies: ["Driving"]))
#endif

let package = Package(
  name: "KartSketch",
  platforms: [.macOS("26.0")],
  targets: targets,
  swiftLanguageModes: [.v6]
)
