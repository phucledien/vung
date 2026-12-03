// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Vung",
    platforms: [.macOS(.v14), .iOS(.v17)],
    products: [
        .library(name: "Vung", targets: ["Vung", "VungCore", "VungLogic", "VungLayout", "VungFlow",
                                         "VungMotion", "VungRuntime", "VungSwiftUI", "VungConcurrency", "VungDesign",
                                         "VungIR", "VungLaws"]),
        .library(name: "VungIR", targets: ["VungIR"]),
        .library(name: "VungLaws", targets: ["VungLaws"]),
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
        .target(name: "Vung", dependencies: ["VungCore", "VungLayout", "VungMotion"], exclude: ["README.md"]),
        .target(name: "VungConcurrency", exclude: ["README.md"]),
        .target(name: "VungDesign", exclude: ["README.md"]),
        .target(name: "VungIR", exclude: ["README.md"]),
        .target(name: "VungLaws", dependencies: ["VungIR"], exclude: ["README.md"]),
        .target(name: "VungWorkbenchExample", dependencies: ["VungCore", "VungLogic", "VungConcurrency", "VungIR", "VungLaws"],
                path: "Examples/Workbench/Model", exclude: ["README.md"]),
        .target(name: "VungCore", exclude: ["README.md"]),
        .target(name: "VungLogic", dependencies: ["VungCore"], exclude: ["README.md"]),
        .target(name: "VungLayout", exclude: ["README.md"]),
        .target(name: "VungFlow", dependencies: ["VungCore"], exclude: ["README.md"]),
        .target(name: "VungMotion", exclude: ["README.md"]),
        .target(name: "VungRuntime", dependencies: ["VungCore", "VungIR"], exclude: ["README.md"]),
        .target(name: "VungModalExample", dependencies: [
            "VungCore", "VungLogic", "VungLayout", "VungFlow", "VungMotion",
        ], path: "Examples/Modal/Model", exclude: ["README.md"]),
        .target(name: "VungSwiftUI", dependencies: ["VungCore", "VungRuntime", "VungDesign"], exclude: ["README.md"]),
        .testTarget(name: "VungTests", dependencies: [
            "VungCore", "VungLogic", "VungLayout", "VungFlow", "VungMotion",
            "Vung", "VungRuntime", "VungModalExample", "VungSwiftUI", "VungConcurrency", "VungDesign", "VungWorkbenchExample",
            "VungIR", "VungLaws",
        ]),
    ]
)
