// swift-tools-version: 5.9
import Foundation
import PackageDescription

// Flutter >= 3.44 generates a sibling FlutterFramework package; older versions do not.
// Probe the SDK template because SwiftPM evaluates `../FlutterFramework` from the symlinked plugin path.
let hasFlutterFramework: Bool = {
    guard let flutterRoot = ProcessInfo.processInfo.environment["FLUTTER_ROOT"] else { return false }
    let template =
        "\(flutterRoot)/packages/flutter_tools/templates/plugin_swift_package_manager/ios.tmpl/projectName.tmpl/Package.swift.tmpl"
    guard let contents = try? String(contentsOfFile: template, encoding: .utf8) else { return false }
    return contents.contains("FlutterFramework")
}()

let package = Package(
    name: "tencent_chat_uikit",
    defaultLocalization: "en",
    platforms: [
        .iOS("14.0")
    ],
    products: [
        .library(name: "tencent-chat-uikit", targets: ["tencent_chat_uikit"])
    ],
    dependencies: hasFlutterFramework ? [.package(name: "FlutterFramework", path: "../FlutterFramework")] : [],
    targets: [
        // Objective-C and Swift cannot share one SwiftPM target. Headers are
        // included with quotes from this flat directory, so no extra search path is required.
        .target(
            name: "tencent_chat_uikit_objc",
            dependencies: [
                "AlbumPicker",
                "AlbumPickerCore",
            ],
            path: "Sources/tencent_chat_uikit_objc",
            exclude: ["Vendor/Masonry/LICENSE"],
            publicHeadersPath: ".",
            linkerSettings: [
                .linkedFramework("Photos"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("AudioToolbox"),
                .linkedFramework("UIKit"),
            ]
        ),
        .target(
            name: "tencent_chat_uikit",
            dependencies: ["tencent_chat_uikit_objc", "AlbumPicker", "AlbumPickerCore"]
                + (hasFlutterFramework ? [.product(name: "FlutterFramework", package: "FlutterFramework")] : []),
            path: "Sources/tencent_chat_uikit",
            resources: [
                .process("Assets"),
            ],
            linkerSettings: [
                .linkedFramework("SwiftUI"),
            ]
        ),
        // Same 1.0.8 binaries as the CocoaPods AlbumPicker / AlbumPickerCore pods.
        .binaryTarget(
            name: "AlbumPicker",
            url: "https://sdk-im-1252463788.cos.ap-hongkong.myqcloud.com/album-picker/1.0.8/AlbumPicker_1.0.8.zip",
            checksum: "826c89c2329dd2ec886ee7a8614a1b8099ea834117a973531b4fdfb7aeab54de"
        ),
        .binaryTarget(
            name: "AlbumPickerCore",
            url: "https://sdk-im-1252463788.cos.ap-hongkong.myqcloud.com/album-picker/1.0.8/AlbumPickerCore_1.0.8.zip",
            checksum: "efc6df223819804e128d7bb3483e9e7560331ab9fddbe7e7307776af780b9c96"
        ),
    ]
)
