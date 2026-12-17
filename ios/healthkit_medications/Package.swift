// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "healthkit_medications",
    platforms: [
        // The plugin links on older systems so apps with a lower deployment
        // target can depend on it. Every medications call is gated behind
        // `#available(iOS 26.0, *)` and reports `unsupportedOsVersion` below it.
        .iOS("15.0")
    ],
    products: [
        .library(name: "healthkit-medications", targets: ["healthkit_medications"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework")
    ],
    targets: [
        .target(
            name: "healthkit_medications",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework")
            ],
            resources: [
                .process("PrivacyInfo.xcprivacy")
            ]
        )
    ]
)
