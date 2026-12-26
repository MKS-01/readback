// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Readback",
    platforms: [.macOS(.v26)],
    targets: [
        .target(name: "ReadbackKit"),
        .executableTarget(
            name: "Readback",
            dependencies: ["ReadbackKit"],
            swiftSettings: [.defaultIsolation(MainActor.self)]
        ),
        .executableTarget(name: "MakeIcon", dependencies: ["ReadbackKit"]),
        .testTarget(name: "ReadbackKitTests", dependencies: ["ReadbackKit"]),
    ]
)
