// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SmartIBANInput",
    platforms: [.macOS(.v14), .iOS(.v16)],
    products: [
        .library(name: "SmartIBANInput", targets: ["SmartIBANInput"]),
        .library(name: "SmartIBANUIKit", targets: ["SmartIBANUIKit"]),
        .library(name: "SmartIBANSwiftUI", targets: ["SmartIBANSwiftUI"])
    ],
    targets: [
        .target(name: "SmartIBANSwiftUI", dependencies: ["SmartIBANInput", "SmartIBANUIKit"], path: "SwiftUI"),
        .target(name: "SmartIBANUIKit", dependencies: ["SmartIBANInput"], path: "UIKit"),
        .executableTarget(name: "SmartIBANDemo", dependencies: ["SmartIBANInput"], path: "macOS"),
        .target(name: "SmartIBANInput", path: "swift", resources: [.copy("iban-registry.json")]),
        .testTarget(name: "DemoColorTests", dependencies: ["SmartIBANDemo", "SmartIBANInput"], path: "macOSTests"),
        .testTarget(name: "GuidanceTests", dependencies: ["SmartIBANInput"], path: "swiftTests")
    ]
)
