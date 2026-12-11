# Life cycle and scenes

**SDK Version:** Scenes (`UIWindowScene`, `UISceneDelegate`): iOS 13. **Required** for apps built with the 27 SDK (iOS, iPadOS, Mac Catalyst, tvOS, visionOS 27): without them the app fails to launch.

## Setup

Declare scenes in Info.plist (`UIApplicationSceneManifest` with a `UIWindowSceneSessionRoleApplication` configuration naming `UISceneDelegateClassName`, and `UISceneStoryboardFile` if a storyboard provides the root), or return a `UISceneConfiguration` from `application(_:configurationForConnecting:options:)`.

```swift
final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession,
               options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = RootViewController()
        window.makeKeyAndVisible()
        self.window = window

        // Handle what launched this scene: URLs, user activities, shortcut items.
        if let url = connectionOptions.urlContexts.first?.url { open(url) }
    }

    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        if let url = URLContexts.first?.url { open(url) }
    }

    private func open(_ url: URL) { /* route */ }
}
```

## What goes where

| Responsibility | Where |
| --- | --- |
| One-time process setup (logging, services, notification and background task registration) | App delegate `didFinishLaunching` |
| Window, root view controller | `scene(_:willConnectTo:options:)` |
| Became active, resigned, entered background, will enter foreground | Scene delegate (`sceneDidBecomeActive` etc.); the app delegate's equivalents are **not called** once scenes are adopted |
| App-wide foreground state across scenes | `UIApplication` notifications (`willEnterForegroundNotification`) |
| Open URL, universal links, Handoff | `scene(_:openURLContexts:)`, `scene(_:continue:)`, plus `connectionOptions` at launch |
| Home Screen quick actions | `windowScene(_:performActionFor:completionHandler:)`, plus `connectionOptions.shortcutItem` |
| Supported orientations per scene | `UIWindowSceneDelegate.supportedInterfaceOrientations(for:)` (27); the app delegate's `application(_:supportedInterfaceOrientationsFor:)` is deprecated in 27 |
| State restoration | `stateRestorationActivity(for:)` and `scene(_:restoreInteractionStateWith:)` |

## Rules

- Handle launch inputs in `willConnectTo` **and** in the corresponding delegate methods: a cold launch delivers them only in `connectionOptions`.
- Don't keep a global "current window" or use `UIApplication.shared.windows` / `keyWindow`; get the window from the view (`view.window`) or its scene.
- Multiple windows are optional (`UIApplicationSupportsMultipleScenes`); enabling them means state per scene, not a singleton "current document".
- Save per-scene state when the scene enters the background; the system can disconnect scenes to reclaim memory.
