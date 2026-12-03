// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "VungReadmeAssets",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(name: "Vung", path: "../.."),
        .package(name: "VungTools", path: "../../Tools"),
    ],
    targets: [.executableTarget(name: "VungReadmeAssets", dependencies: [
        .product(name: "VungCore", package: "Vung"),
        .product(name: "VungIR", package: "Vung"),
        .product(name: "VungLaws", package: "Vung"),
        .product(name: "VungLayout", package: "Vung"),
        .product(name: "VungModalExample", package: "Vung"),
        .product(name: "VungRuntime", package: "Vung"),
        .product(name: "VungExplorer", package: "VungTools"),
    ], exclude: ["README.md"])]
)
