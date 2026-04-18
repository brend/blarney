// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Blarney",
    defaultLocalization: "en",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(name: "NESTextCore", targets: ["NESTextCore"]),
        .library(name: "NESTextDefinitions", targets: ["NESTextDefinitions"]),
        .executable(name: "NESTextApp", targets: ["NESTextApp"])
    ],
    targets: [
        .target(
            name: "NESTextCore"
        ),
        .target(
            name: "NESTextDefinitions",
            dependencies: ["NESTextCore"],
            resources: [
                .process("Resources")
            ]
        ),
        .executableTarget(
            name: "NESTextApp",
            dependencies: ["NESTextCore", "NESTextDefinitions"]
        ),
        .testTarget(
            name: "NESTextCoreTests",
            dependencies: ["NESTextCore"],
            resources: [
                .process("Fixtures")
            ]
        ),
        .testTarget(
            name: "NESTextAppTests",
            dependencies: ["NESTextApp", "NESTextCore", "NESTextDefinitions"]
        )
    ]
)
