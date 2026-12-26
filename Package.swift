// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "AnoDentaku",
    platforms: [.macOS(.v15)],
    products: [
        .library(name: "CalcCore", targets: ["CalcCore"]),
        .executable(name: "CalcApp", targets: ["CalcApp"]),
    ],
    targets: [
        .target(name: "CalcCore"),
        .executableTarget(name: "CalcApp", dependencies: ["CalcCore"]),
        .testTarget(name: "CalcCoreTests", dependencies: ["CalcCore"]),
        .testTarget(name: "CalcAppTests", dependencies: ["CalcApp"]),
    ]
)
