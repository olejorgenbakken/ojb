// swift-tools-version: 6.2
import PackageDescription

let package = Package(
  name: "Media",
  platforms: [.iOS("27.0"), .macOS("27.0")],
  products: [.library(name: "Media", targets: ["Media"])],
  targets: [
    .target(name: "Media"),
    .testTarget(name: "MediaTests", dependencies: ["Media"]),
  ],
  swiftLanguageModes: [.v6]
)
