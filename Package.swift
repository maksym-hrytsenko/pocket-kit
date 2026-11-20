// swift-tools-version:6.0
import PackageDescription

// PocketKit is the only thing a Pocket module may depend on from the hub:
// the module contract (HubModule, ModuleManifest, ModuleSetting) and the
// services the hub hands to each module (ModuleContext, ModuleNotifier).
let package = Package(
    name: "pocket-kit",
    defaultLocalization: "uk",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "PocketKit", targets: ["PocketKit"]),
    ],
    targets: [
        .target(name: "PocketKit"),
        .testTarget(name: "PocketKitTests", dependencies: ["PocketKit"]),
    ]
)
