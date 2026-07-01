// swift-tools-version: 6.3

import PackageDescription

let package = Package(
    name: "sfsymbols-mcp",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "sfsymbols-mcp", targets: ["sfsymbols-mcp"])
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser.git", from: "1.2.0"),
        .package(url: "https://github.com/modelcontextprotocol/swift-sdk.git", from: "0.12.1")
    ],
    targets: [
        .executableTarget(
            name: "sfsymbols-mcp",
            dependencies: [
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
                .product(name: "MCP", package: "swift-sdk")
            ]
        ),
        .testTarget(
            name: "sfsymbols-mcpTests",
            dependencies: ["sfsymbols-mcp"]
        ),
    ],
    swiftLanguageModes: [.v6]
)
