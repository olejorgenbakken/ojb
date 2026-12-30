// swift-tools-version: 6.2
import PackageDescription
let package = Package(name: "Whole", targets: [
  .target(name: "Driving"), .target(name: "Sky"), .target(name: "Shapes"), .target(name: "World", dependencies: ["Driving", "Sky", "Shapes"]),
  .executableTarget(name: "Whole", dependencies: ["Driving", "Sky", "Shapes", "World"]),
])
