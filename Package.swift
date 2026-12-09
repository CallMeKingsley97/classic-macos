// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "ClassicMacOS",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(name: "ClassicMacOSCore", targets: ["ClassicMacOSCore"]),
        .executable(name: "ClassicMacOS", targets: ["ClassicMacOS"])
    ],
    targets: [
        .target(
            name: "ClassicMacOSCore",
            path: "Sources/ClassicMacOSCore",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("SwiftUI"),
                .linkedFramework("ApplicationServices"),
                .linkedFramework("Carbon")
            ]
        ),
        .executableTarget(
            name: "ClassicMacOS",
            dependencies: ["ClassicMacOSCore"],
            path: "Sources/ClassicMacOS"
        ),
        .testTarget(
            name: "ClassicMacOSTests",
            dependencies: ["ClassicMacOSCore"],
            path: "Tests/ClassicMacOSTests"
        )
    ]
)
