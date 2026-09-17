// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "LRCKit",
    platforms: [.iOS(.v16), .macOS(.v13), .tvOS(.v16), .watchOS(.v9), .visionOS(.v1)],
    products: [
        .library(
            name: "LRCKit",
            targets: ["LRCKit"]
        )
    ],
    dependencies: [
        .package(url: "https://github.com/jpsim/Yams.git", from: "6.2.2")
    ],
    targets: [
        .target(
            name: "LRCKit",
            dependencies: [.product(name: "Yams", package: "Yams")],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
                .defaultIsolation(nil),
                .treatAllWarnings(as: .error),
            ],
        ),
        .testTarget(
            name: "LRCKitTests",
            dependencies: ["LRCKit"],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
                .defaultIsolation(nil),
                .treatAllWarnings(as: .error),
            ],
        ),
    ],
    swiftLanguageModes: [.v6]
)
