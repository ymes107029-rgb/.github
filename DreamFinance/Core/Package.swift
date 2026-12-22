// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "DreamFinanceCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "DreamFinanceCore", targets: ["DreamFinanceCore"])],
    targets: [
        .target(name: "DreamFinanceCore"),
        .testTarget(name: "DreamFinanceCoreTests", dependencies: ["DreamFinanceCore"]),
    ]
)
