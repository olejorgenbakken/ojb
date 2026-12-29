// swift-tools-version: 6.2
import PackageDescription

let package = Package(
  name: "Training",
  platforms: [.iOS("27.0"), .macOS("27.0"), .watchOS("27.0")],
  targets: [
    .target(
      name: "Training",
      // What only the owner's own build has is tested too, and `OTHERS=1` is what everyone else gets.
      swiftSettings: Context.environment["OTHERS"] == nil ? [.define("OWN")] : []),
    .testTarget(
      name: "TrainingTests", dependencies: ["Training"],
      swiftSettings: Context.environment["OTHERS"] == nil ? [.define("OWN")] : []),
  ],
  swiftLanguageModes: [.v6]
)
