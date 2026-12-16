// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "FourToggleTemplate",
    platforms: [
        .macOS(.v13),
        .iOS(.v16)
    ],
    products: [
        .executable(
            name: "FourToggleTemplate",
            targets: ["FourToggleTemplate"]
        )
    ],
    targets: [
        .executableTarget(
            name: "FourToggleTemplate",
            path: "Sources"
        )
    ]
)
