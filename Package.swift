// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Vung",
    platforms: [.macOS(.v14), .iOS(.v17)],
    products: [
        .library(name: "Vung", targets: ["Vung", "VungCore", "VungLogic", "VungLayout", "VungFlow",
                                         "VungMotion", "VungRuntime", "VungSwiftUI", "VungConcurrency", "VungDesign"]),
        .library(name: "VungConcurrency", targets: ["VungConcurrency"]),
        .library(name: "VungDesign", targets: ["VungDesign"]),
        .library(name: "VungWorkbenchExample", targets: ["VungWorkbenchExample"]),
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
        .target(name: "Vung", dependencies: ["VungCore", "VungLayout", "VungMotion"]),
        .target(name: "VungConcurrency"),
        .target(name: "VungDesign"),
        .target(name: "VungWorkbenchExample", dependencies: ["VungCore", "VungLogic", "VungConcurrency"],
                path: "Examples/Workbench/Model"),
        .target(name: "VungCore"),
        .target(name: "VungLogic", dependencies: ["VungCore"]),
        .target(name: "VungLayout"),
        .target(name: "VungFlow", dependencies: ["VungCore"]),
        .target(name: "VungMotion"),
        .target(name: "VungRuntime", dependencies: ["VungCore"]),
        .target(name: "VungModalExample", dependencies: [
            "VungCore", "VungLogic", "VungLayout", "VungFlow", "VungMotion",
        ], path: "Examples/Modal/Model"),
        .target(name: "VungSwiftUI", dependencies: ["VungCore", "VungRuntime", "VungDesign"]),
        .testTarget(name: "VungTests", dependencies: [
            "VungCore", "VungLogic", "VungLayout", "VungFlow", "VungMotion",
            "Vung", "VungRuntime", "VungModalExample", "VungSwiftUI", "VungConcurrency", "VungDesign", "VungWorkbenchExample",
        ]),
    ]
)
