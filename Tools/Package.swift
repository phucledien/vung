// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "VungTools",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "vung", targets: ["VungCLI"]),
        .library(name: "VungExplorer", targets: ["VungExplorer"]),
    ],
    dependencies: [.package(name: "Vung", path: "..")],
    targets: [
        .target(name: "VungVerification"),
        .target(name: "VungExplorer", dependencies: [
            "VungVerification", .product(name: "VungCore", package: "Vung"),
            .product(name: "VungLogic", package: "Vung"),
            .product(name: "VungRuntime", package: "Vung"),
        ]),
        .target(name: "VungLean", dependencies: ["VungVerification"]),
        .target(name: "VungSMT", dependencies: ["VungVerification"]),
        .executableTarget(name: "VungCLI", dependencies: [
            "VungExplorer", "VungLean", "VungSMT", "VungVerification",
            .product(name: "VungCore", package: "Vung"),
            .product(name: "VungLogic", package: "Vung"),
            .product(name: "VungWorkbenchExample", package: "Vung"),
            .product(name: "VungModalExample", package: "Vung"),
        ]),
        .testTarget(name: "VungToolsTests", dependencies: [
            "VungExplorer", "VungLean", "VungSMT", "VungVerification",
            .product(name: "VungCore", package: "Vung"),
            .product(name: "VungLogic", package: "Vung"),
            .product(name: "VungRuntime", package: "Vung"),
            .product(name: "VungModalExample", package: "Vung"),
        ]),
    ]
)
