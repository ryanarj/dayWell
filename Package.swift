// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "DaywellCore",
    platforms: [
        .iOS(.v18),
        .macOS(.v15),
    ],
    products: [
        .library(
            name: "DaywellCore",
            targets: ["DaywellCore"]
        ),
    ],
    targets: [
        .target(
            name: "DaywellCore",
            swiftSettings: [
                .swiftLanguageMode(.v6),
            ]
        ),
        .testTarget(
            name: "DaywellCoreTests",
            dependencies: ["DaywellCore"],
            swiftSettings: [
                .swiftLanguageMode(.v6),
            ]
        ),
    ]
)
