// swift-tools-version: 6.2
// Like a new Xcode 26/27 app target: default MainActor isolation and approachable concurrency.
import PackageDescription

let package = Package(
    name: "EvalTarget",
    platforms: [.macOS("26.0")],
    targets: [
        .target(
            name: "EvalTarget",
            swiftSettings: [
                .defaultIsolation(MainActor.self),
                .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            ])
    ]
)
