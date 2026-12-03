// swift-tools-version: 6.0
import PackageDescription

/// MenuTrekKit: the engine behind MenuTrek. It reads the front app's menus over Accessibility, ranks them against what
/// was typed, and presses the chosen item after checking it is still there. No AppKit windows live here.
/// `menutrek-probe` prints one app's menus as MenuTrek reads them, for checking an app and for issue reports.
let package = Package(
    name: "MenuTrekKit",
    platforms: [.macOS("27.0")],               // macOS 27 is the floor for every Big Shame app
    products: [
        .library(name: "MenuTrekKit", targets: ["MenuTrekKit"]),
        .executable(name: "menutrek-probe", targets: ["menutrek-probe"]),
    ],
    targets: [
        .target(name: "MenuTrekKit"),
        .executableTarget(name: "menutrek-probe", dependencies: ["MenuTrekKit"]),
        .testTarget(name: "MenuTrekKitTests", dependencies: ["MenuTrekKit"]),
    ],
    swiftLanguageModes: [.v5]
)
