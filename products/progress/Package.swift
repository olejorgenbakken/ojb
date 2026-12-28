// swift-tools-version: 6.2
import PackageDescription

let package = Package(
  name: "WidgetSnapshot",
  platforms: [.macOS("27.0")],
  targets: [
    .target(
      name: "WidgetSnapshot", path: "widget-data",
      exclude: ["StartControl.swift", "WorkoutActivity.swift"]),
    .testTarget(name: "WidgetSnapshotTests", dependencies: ["WidgetSnapshot"], path: "widget-tests"),
  ],
  swiftLanguageModes: [.v6]
)
