// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "RiemannZetaApp",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "RiemannZetaCore",
            targets: ["RiemannZetaCore"]
        ),
        .executable(
            name: "RiemannZetaApp",
            targets: ["RiemannZetaApp"]
        )
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-numerics", from: "1.0.2")
    ],
    targets: [
        .target(
            name: "RiemannZetaCore",
            dependencies: [
                .product(name: "ComplexModule", package: "swift-numerics"),
                .product(name: "RealModule", package: "swift-numerics")
            ]
        ),
        .executableTarget(
            name: "RiemannZetaApp",
            dependencies: [
                "RiemannZetaCore",
                .product(name: "ComplexModule", package: "swift-numerics"),
                .product(name: "RealModule", package: "swift-numerics")
            ]
        ),
        .testTarget(
            name: "RiemannZetaCoreTests",
            dependencies: [
                "RiemannZetaCore",
                .product(name: "ComplexModule", package: "swift-numerics"),
                .product(name: "RealModule", package: "swift-numerics")
            ]
        )
    ]
)
