// swift-tools-version:6.0
import PackageDescription

// VulykKit is the only thing a Vulyk module may depend on from the hub:
// the module contract (HubModule, ModuleManifest, ModuleSetting) and the
// services the hub hands to each module (ModuleContext, ModuleNotifier).
let package = Package(
    name: "vulyk-kit",
    defaultLocalization: "uk",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "VulykKit", targets: ["VulykKit"]),
    ],
    targets: [
        .target(name: "VulykKit"),
        .testTarget(name: "VulykKitTests", dependencies: ["VulykKit"]),
    ]
)
