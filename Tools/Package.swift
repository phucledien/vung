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
        .target(name: "VungVerification", exclude: ["README.md"]),
        .target(name: "VungExplorer", dependencies: [
            "VungVerification", .product(name: "VungCore", package: "Vung"),
            .product(name: "VungLogic", package: "Vung"),
            .product(name: "VungIR", package: "Vung"),
            .product(name: "VungLaws", package: "Vung"),
            .product(name: "VungRuntime", package: "Vung"),
        ], exclude: ["README.md"]),
        .target(name: "VungLean", dependencies: ["VungVerification"], exclude: ["README.md"]),
        .target(name: "VungSMT", dependencies: ["VungVerification"], exclude: ["README.md"]),
        .executableTarget(name: "VungCLI", dependencies: [
            "VungExplorer", "VungLean", "VungSMT", "VungVerification",
            .product(name: "VungCore", package: "Vung"),
            .product(name: "VungLogic", package: "Vung"),
            .product(name: "VungIR", package: "Vung"),
            .product(name: "VungLaws", package: "Vung"),
            .product(name: "VungWorkbenchExample", package: "Vung"),
            .product(name: "VungModalExample", package: "Vung"),
        ], exclude: ["README.md"]),
        .testTarget(name: "VungToolsTests", dependencies: [
            "VungExplorer", "VungLean", "VungSMT", "VungVerification",
            .product(name: "VungCore", package: "Vung"),
            .product(name: "VungLogic", package: "Vung"),
            .product(name: "VungIR", package: "Vung"),
            .product(name: "VungLaws", package: "Vung"),
            .product(name: "VungRuntime", package: "Vung"),
            .product(name: "VungModalExample", package: "Vung"),
            .product(name: "VungWorkbenchExample", package: "Vung"),
        ]),
    ]
)
