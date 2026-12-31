// swift-tools-version:5.7
import PackageDescription

let package = Package(
    name: "GPXClimbs",
    platforms: [.iOS(.v13), .macOS(.v10_15), .watchOS(.v6), .tvOS(.v13)],
    products: [.library(name: "GPXClimbs", targets: ["GPXClimbs"])],
    targets: [
        .target(name: "GPXClimbs"),
        .testTarget(name: "GPXClimbsTests", dependencies: ["GPXClimbs"]),
    ]
)
