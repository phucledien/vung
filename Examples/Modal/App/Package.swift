// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "VungModalDemo",
    platforms: [.macOS(.v14)],
    dependencies: [.package(name: "Vung", path: "../../..")],
    targets: [
        .target(name: "VungModalUI", dependencies: [
            .product(name: "VungModalExample", package: "Vung"),
        ], exclude: ["README.md"]),
        .testTarget(name: "VungModalNativeTests", dependencies: [
            "VungModalUI",
            .product(name: "VungModalExample", package: "Vung"),
            .product(name: "VungRuntime", package: "Vung"),
            .product(name: "VungSwiftUI", package: "Vung"),
        ]),
        .executableTarget(name: "VungModalDemo", dependencies: [
            "VungModalUI",
            .product(name: "VungSwiftUI", package: "Vung"),
            .product(name: "VungModalExample", package: "Vung"),
        ], exclude: ["README.md"]),
    ]
)
