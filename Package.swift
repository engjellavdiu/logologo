// swift-tools-version:5.10
import PackageDescription

let package = Package(
    name: "Logologo",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "LogologoCore", path: "Sources/LogologoCore"),
        .executableTarget(
            name: "Logologo",
            dependencies: ["LogologoCore"],
            path: "Sources/Logologo"
        ),
        // Plain executable instead of a test target: the Command Line Tools ship
        // neither XCTest nor a usable swift-testing. Run with `swift run LogologoSelfTest`.
        .executableTarget(
            name: "LogologoSelfTest",
            dependencies: ["LogologoCore"],
            path: "Sources/LogologoSelfTest"
        ),
    ]
)
