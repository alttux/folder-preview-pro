// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "FolderPreview",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "FolderPreview",
            targets: ["FolderPreview"]
        )
    ],
    targets: [
        .executableTarget(
            name: "FolderPreview",
            path: ".",
            exclude: [
                ".github",
                ".gitignore",
                "FolderPreview.app",
                "FolderPreview.xcodeproj",
                "FolderPreviewExtension",
                "FolderPreviewApp/Info.plist",
                "FolderPreviewApp/FolderPreview.entitlements",
                "LICENSE",
                "MECHANICS.md",
                "mechanics.json",
                "README.md",
                "build",
                "shots"
            ],
            sources: [
                "FolderPreviewApp/main.swift",
                "FolderPreviewApp/AppDelegate.swift",
                "FolderPreviewApp/MainWindowView.swift",
                "Shared"
            ],
            resources: [
                .copy("FolderPreviewApp/Resources/AppIcon.icns")
            ],
            swiftSettings: [
                .unsafeFlags([
                    "-plugin-path",
                    "/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/usr/lib/swift/host/plugins"
                ])
            ]
        )
    ]
)
