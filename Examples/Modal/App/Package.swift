// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "VungModalDemo",
    platforms: [.macOS(.v14)],
    dependencies: [.package(name: "Vung", path: "../../..")],
    targets: [
        .executableTarget(name: "VungModalDemo", dependencies: [
            .product(name: "VungSwiftUI", package: "Vung"),
            .product(name: "VungModalExample", package: "Vung"),
        ]),
    ]
)
