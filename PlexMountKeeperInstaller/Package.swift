// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PlexMountKeeperInstaller",
    platforms: [
        .macOS(.v12)
    ],
    products: [
        .executable(name: "PlexMountKeeperInstaller", targets: ["PlexMountKeeperInstaller"])
    ],
    targets: [
        .executableTarget(
            name: "PlexMountKeeperInstaller",
            path: "PlexMountKeeperInstaller",
            exclude: ["Info.plist", "PlexMountKeeperInstaller.entitlements"],
            resources: [
                .process("Resources/Assets.xcassets")
            ]
        )
    ]
)
