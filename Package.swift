// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "CalendarBar",
    platforms: [
        .macOS(.v13)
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
            dependencies: ["CalendarBar"],
            path: "Tests/CalendarBarTests"
        ),
    ]
)
