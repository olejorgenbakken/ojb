// swift-tools-version: 6.2
import PackageDescription

let package = Package(
  name: "Training",
  platforms: [.iOS("27.0"), .macOS("27.0"), .watchOS("27.0")],
  targets: [
    .target(name: "Training"),
    .testTarget(name: "TrainingTests", dependencies: ["Training"]),
  ],
  swiftLanguageModes: [.v6]
)
