// swift-tools-version: 6.3
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "jsonfmt",
    platforms: [.macOS(.v15)],
    products: [
        .executable(name: "jsonfmt", targets: ["jsonfmt"]),
        .library(name: "jsonfmtLib", targets: ["jsonfmtLib"])
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser", from: "1.5.0")
    ],
    targets: [
        // The CLI executable entry point
        .executableTarget(
            name: "jsonfmt",
            dependencies: [
                "jsonfmtLib",
                .product(name: "ArgumentParser", package: "swift-argument-parser")
            ]
        ),
        // The library containing all logic (importable by tests)
        .target(
            name: "jsonfmtLib",
            dependencies: [
                .product(name: "ArgumentParser", package: "swift-argument-parser")
            ]
        ),
        // Tests
        .testTarget(
            name: "jsonfmtTests",
            dependencies: ["jsonfmtLib"]
        )
    ],
    swiftLanguageModes: [.v6]
)
