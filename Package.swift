// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "swift-appkit-ui",
    defaultLocalization: "en",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "AppKitViews", targets: ["AppKitViews"]),
        .library(name: "ThemedControls", targets: ["ThemedControls"]),
        .library(name: "PaneLayout", targets: ["PaneLayout"]),
    ],
    dependencies: [
        .package(path: "../swift-foundation-extensions"),
        // TextOps: the CSS colour model `ColorPickerView` reads and writes (parse, format, HSV).
        .package(path: "../swift-text-ops"),
    ],
    targets: [
        .target(
            name: "AppKitViews", dependencies: [.product(name: "FoundationExtensions", package: "swift-foundation-extensions")],
            swiftSettings: [.swiftLanguageMode(.v6)]),
        .target(
            name: "ThemedControls", dependencies: ["AppKitViews", .product(name: "TextOps", package: "swift-text-ops")],
            resources: [.process("Localizable.xcstrings")],
            swiftSettings: [.swiftLanguageMode(.v6), .defaultIsolation(MainActor.self)]),
        .target(name: "PaneLayout", dependencies: ["ThemedControls"], swiftSettings: [.swiftLanguageMode(.v6)]),
        .testTarget(name: "AppKitViewsTests", dependencies: ["AppKitViews"], swiftSettings: [.swiftLanguageMode(.v6)]),
        .testTarget(name: "ThemedControlsTests", dependencies: ["ThemedControls"], swiftSettings: [.swiftLanguageMode(.v6)]),
        .testTarget(name: "PaneLayoutTests", dependencies: ["PaneLayout"], swiftSettings: [.swiftLanguageMode(.v6)]),
    ]
)
