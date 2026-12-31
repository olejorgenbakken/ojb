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
  .testTarget(name: "DrivingTests", dependencies: ["Driving"], exclude: ["Saved"]),
  .testTarget(name: "SkyTests", dependencies: ["Sky"]),
  .testTarget(name: "TonesTests", dependencies: ["Tones"]),
  .testTarget(name: "WorldTests", dependencies: ["World"]),
]

#if os(macOS)
  // Not only Klippe, which is what Xcode calls the app for iPhone.
  targets.append(
    .executableTarget(
      name: "KlippeMac", dependencies: ["Tones", "World"], path: "Sources/Klippe",
      resources: [.process("Fonts"), .process("plates.json")]))
#endif

let package = Package(
  name: "Klippe",
  platforms: [.macOS("26.0"), .iOS("26.0")],
  // What the app for iPhone is built from, together with the files in `Sources/Klippe`.
  products: [.library(name: "KlippeCore", targets: ["Driving", "Sky", "Shapes", "Tones", "World"])],
  targets: targets,
  swiftLanguageModes: [.v6]
)
