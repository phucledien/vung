// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "VungReadmeAssets",
    platforms: [.macOS(.v14)],
    dependencies: [.package(name: "Vung", path: "../..")],
    targets: [.executableTarget(name: "VungReadmeAssets", dependencies: [
        .product(name: "VungModalExample", package: "Vung"),
        .product(name: "VungRuntime", package: "Vung"),
    ])]
)
