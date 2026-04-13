// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "CalendarBar",
    platforms: [
        .macOS(.v13)
    ],
    dependencies: [
        .package(url: "https://github.com/swiftlang/swift-testing.git", from: "0.8.0"),
    ],
    targets: [
        .executableTarget(
            name: "CalendarBar",
            path: "Sources/CalendarBar",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("EventKit"),
                .linkedFramework("SwiftUI"),
            ]
        ),
        .testTarget(
            name: "CalendarBarTests",
            dependencies: [
                "CalendarBar",
                .product(name: "Testing", package: "swift-testing"),
            ],
            path: "Tests/CalendarBarTests"
        ),
    ]
)
