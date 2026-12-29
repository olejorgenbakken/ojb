// swift-tools-version: 6.2
import PackageDescription

let package = Package(
  name: "WidgetSnapshot",
  platforms: [.macOS("27.0")],
  targets: [
    .target(
      name: "WidgetSnapshot", path: "widget-data",
      exclude: ["StartControl.swift"]),
    .testTarget(name: "WidgetSnapshotTests", dependencies: ["WidgetSnapshot"], path: "widget-tests"),
    .testTarget(
      name: "HealthTests", path: ".",
      exclude: [
        "Stabel.xcodeproj", "README.md", "body", "brand", "library", "moves", "phone",
        "watch", "web", "widget-data", "widget-tests", "widgets", "widgets-place", "store",
        "fits.sh", "release.sh", "run.sh", "reps", "stills", "core/Tests", "core/Package.swift",
        "shared/Body.swift", "shared/Clothes.swift", "shared/Finish.swift", "shared/Icons.swift",
        "shared/Kitchen.swift",
        "shared/Kits.swift", "shared/Library.swift", "shared/Look.swift", "shared/Machine.swift",
        "shared/MachineMoves.swift", "shared/Moves.swift", "shared/PainWords.swift", "shared/Pair.swift",
        "shared/Patterns.swift", "shared/PatternsCardio.swift", "shared/PatternsCore.swift",
        "shared/PatternsFree.swift", "shared/PatternsGym.swift", "shared/PatternsIdle.swift",
        "shared/PatternsJump.swift", "shared/PatternsLoosen.swift", "shared/PatternsLower.swift",
        "shared/PatternsMore.swift", "shared/PatternsPower.swift", "shared/PatternsStraps.swift",
        "shared/PatternsStretch.swift", "shared/PatternsUpper.swift", "shared/PrivacyInfo.xcprivacy",
        "shared/Shown.swift", "shared/Snore.swift", "shared/Space.swift", "shared/Stage.swift",
        "shared/Store.swift", "shared/Theatre.swift",
      ],
      sources: ["core/Sources/Training", "shared/Health.swift", "health-tests"],
      swiftSettings: [.defaultIsolation(MainActor.self)]),
  ],
  swiftLanguageModes: [.v6]
)

#if os(Linux)
  package.targets.removeAll { $0.name == "HealthTests" }
#endif
