// swift-tools-version: 6.4
import PackageDescription

let package = Package(
  name: "OJBTokens",
  // The newest release only. stack.md
  platforms: [.iOS(.v27), .macOS(.v27)],
  products: [.library(name: "OJBTokens", targets: ["OJBTokens"])],
  targets: [
    .target(
      name: "OJBTokens",
      resources: [.process("Colours.xcassets"), .process("InstrumentSans.ttf")]
    ),
    .testTarget(name: "OJBTokensTests", dependencies: ["OJBTokens"]),
  ]
)
