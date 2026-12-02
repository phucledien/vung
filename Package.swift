// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Vung",
    platforms: [.macOS(.v14), .iOS(.v17)],
    products: [
        .library(name: "VungCore", targets: ["VungCore"]),
        .library(name: "VungLogic", targets: ["VungLogic"]),
        .library(name: "VungLayout", targets: ["VungLayout"]),
        .library(name: "VungFlow", targets: ["VungFlow"]),
        .library(name: "VungMotion", targets: ["VungMotion"]),
        .library(name: "VungRuntime", targets: ["VungRuntime"]),
        .library(name: "VungSwiftUI", targets: ["VungSwiftUI"]),
        .library(name: "VungModalExample", targets: ["VungModalExample"]),
    ],
    targets: [
        .target(name: "VungCore"),
        .target(name: "VungLogic", dependencies: ["VungCore"]),
        .target(name: "VungLayout"),
        .target(name: "VungFlow", dependencies: ["VungCore"]),
        .target(name: "VungMotion"),
        .target(name: "VungRuntime", dependencies: ["VungCore"]),
        .target(name: "VungModalExample", dependencies: [
            "VungCore", "VungLogic", "VungLayout", "VungFlow", "VungMotion",
        ], path: "Examples/Modal/Model"),
        .target(name: "VungSwiftUI", dependencies: ["VungCore", "VungRuntime"]),
        .testTarget(name: "VungTests", dependencies: [
            "VungCore", "VungLogic", "VungLayout", "VungFlow", "VungMotion",
            "VungRuntime", "VungModalExample", "VungSwiftUI",
        ]),
    ]
)
