// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "DevVault",
    platforms: [
        .macOS(.v14)
    ],
    targets: [
        .executableTarget(
            name: "DevVault",
            path: "Sources/DevVault",
            resources: [
                .process("../../Resources")
            ]
        )
    ]
)
