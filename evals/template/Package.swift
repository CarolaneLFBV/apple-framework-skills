// swift-tools-version: 6.0
// Swift 6 language mode, macOS 26 deployment target: macOS 27 APIs must be gated.
import PackageDescription

let package = Package(
    name: "EvalTarget",
    platforms: [.macOS("26.0")],
    targets: [
        .target(name: "EvalTarget")
    ]
)
