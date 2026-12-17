// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "ShaderWallpaper",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "ShaderWallpaper",
            resources: [.copy("Shaders")]
        )
    ]
)
