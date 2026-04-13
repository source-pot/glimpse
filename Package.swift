// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Glimpse",
    platforms: [
        .macOS(.v13)
    ],
    dependencies: [
        .package(url: "https://github.com/swiftlang/swift-testing.git", from: "0.8.0"),
    ],
    targets: [
        .executableTarget(
            name: "Glimpse",
            path: "Sources/Glimpse",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("EventKit"),
                .linkedFramework("SwiftUI"),
            ]
        ),
        .testTarget(
            name: "GlimpseTests",
            dependencies: [
                "Glimpse",
                .product(name: "Testing", package: "swift-testing"),
            ],
            path: "Tests/GlimpseTests"
        ),
    ]
)
