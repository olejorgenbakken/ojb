// swift-tools-version: 6.2
import PackageDescription

var targets: [Target] = [
  .target(name: "Driving"),
  .target(name: "Sky"),
  .target(name: "Shapes"),
  .target(name: "Tones", dependencies: ["Driving"]),
  .target(name: "World", dependencies: ["Driving", "Shapes", "Sky"]),
  .executableTarget(name: "Preview", dependencies: ["World"]),
  .executableTarget(name: "Listen", dependencies: ["Tones"]),
  .testTarget(name: "DrivingTests", dependencies: ["Driving"]),
  .testTarget(name: "SkyTests", dependencies: ["Sky"]),
  .testTarget(name: "TonesTests", dependencies: ["Tones"]),
  .testTarget(name: "WorldTests", dependencies: ["World"]),
]

#if os(macOS)
  targets.append(.executableTarget(name: "Sketch", dependencies: ["Tones", "World"]))
#endif

let package = Package(
  name: "KartSketch",
  platforms: [.macOS("26.0"), .iOS("26.0")],
  // What the app for iPhone is built from, together with the files in `Sources/Sketch`.
  products: [.library(name: "KartCore", targets: ["Driving", "Sky", "Shapes", "Tones", "World"])],
  targets: targets,
  swiftLanguageModes: [.v6]
)
