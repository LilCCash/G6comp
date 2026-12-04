// swift-tools-version:6.0
import PackageDescription

// ViceCityKit: logica Foundation-only (modelli, parsing, normalizzazione, ricerca,
// coordinate, gestione fonti). Testabile su Linux e macOS. L'interfaccia SwiftUI
// vive in App/ (progetto generato da project.yml con XcodeGen).
let package = Package(
    name: "ViceCityKit",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "ViceCityKit", targets: ["ViceCityKit"])
    ],
    targets: [
        .target(name: "ViceCityKit"),
        .testTarget(
            name: "ViceCityKitTests",
            dependencies: ["ViceCityKit"],
            resources: [.copy("Fixtures")]
        )
    ]
)
