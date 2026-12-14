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
    name: "tencent_live_uikit", platforms: [.iOS("12.0")],
    products: [.library(name: "tencent-live-uikit", targets: ["tencent_live_uikit"])],
    dependencies: hasFlutterFramework ? [.package(name: "FlutterFramework", path: "../FlutterFramework")] : [],
    targets: [
        .target(
            name: "tencent_live_uikit",
            dependencies: hasFlutterFramework ? [.product(name: "FlutterFramework", package: "FlutterFramework")] : [])
    ])
