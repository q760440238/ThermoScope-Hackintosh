// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "ThermoScope",
    defaultLocalization: "en",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "ThermoScope", targets: ["ThermoScope"])
    ],
    targets: [
        .executableTarget(
            name: "ThermoScope",
            path: "Sources/ThermoScope",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("IOKit")
            ]
        )
    ],
    swiftLanguageModes: [.v5]
)
