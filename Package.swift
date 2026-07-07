// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "xliff-editor",
    platforms: [
        .macOS(.v14)
    ],
    targets: [
        .executableTarget(
            name: "xliff-editor",
            path: "Sources/xliff-editor"
        ),
    ]
)
