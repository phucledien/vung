// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "QuickStart",
    platforms: [.macOS(.v14)],
    dependencies: [.package(name: "Vung", path: "../..")],
    targets: [.executableTarget(name: "QuickStart", dependencies: [
        .product(name: "VungIR", package: "Vung"),
        .product(name: "VungLaws", package: "Vung"),
        .product(name: "VungRuntime", package: "Vung"),
    ], exclude: ["README.md"])]
)
