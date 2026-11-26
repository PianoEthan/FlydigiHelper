// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "FlydigiHelper",
    defaultLocalization: "zh-Hans",
    platforms: [
        .macOS(.v15)
    ],
    products: [
        .library(name: "FlydigiCoolerProtocol", targets: ["FlydigiCoolerProtocol"]),
        .executable(name: "FlydigiHelperApp", targets: ["FlydigiHelperApp"])
    ],
    targets: [
        .target(
            name: "FlydigiCoolerProtocol"
        ),
        .executableTarget(
            name: "FlydigiHelperApp",
            dependencies: ["FlydigiCoolerProtocol"],
            resources: [
                .process("Resources")
            ]
        ),
        .testTarget(
            name: "FlydigiCoolerProtocolTests",
            dependencies: ["FlydigiCoolerProtocol"]
        )
    ]
)
