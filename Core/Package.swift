// swift-tools-version:5.9
// ManaMon 3: Aotearoa core: creatures, types, battles, world, story, life sim, save data and screen logic.
// Pure Swift + Foundation (no Apple-only frameworks) so it can be unit tested anywhere.
// GPL-2.0-or-later.
import PackageDescription

let package = Package(
    name: "ManaCore",
    platforms: [.iOS(.v17), .macOS(.v13)],
    products: [.library(name: "ManaCore", targets: ["ManaCore"])],
    targets: [
        .target(name: "ManaCore", resources: [.copy("InteriorFiles"), .copy("GameData")]),
        .testTarget(name: "ManaCoreTests", dependencies: ["ManaCore"]),
    ]
)
