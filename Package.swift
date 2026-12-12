// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Sillon",
    platforms: [.macOS(.v14)],
    targets: [.executableTarget(name: "Sillon", path: "Sources/Sillon")]
)
