# Required changes

**SDK Version:** iOS, iPadOS, Mac Catalyst, tvOS, visionOS 27 SDK.

## Scene-based life cycle (launch failure)

Apps built with the 27 SDK must adopt scenes or **they fail to launch** (iOS 18.4 logged a warning, iOS 26 a stronger one).

You need to migrate if Info.plist has no `UIApplicationSceneManifest` configuration **and** the app delegate doesn't implement `application(_:configurationForConnecting:options:)`.

1. Add `UIApplicationSceneManifest` with a `UIWindowSceneSessionRoleApplication` configuration (`UISceneConfigurationName`, `UISceneDelegateClassName` = `$(PRODUCT_MODULE_NAME).SceneDelegate`, and `UISceneStoryboardFile` if the root comes from a storyboard). Set `UIApplicationSupportsMultipleScenes` to `false` unless you support several windows.
2. Create the window in `scene(_:willConnectTo:options:)` when the root is built in code.
3. Move `applicationDidBecomeActive`, `applicationWillResignActive`, `applicationDidEnterBackground`, `applicationWillEnterForeground` to the scene delegate equivalents: **the app delegate versions stop being called**. For app-wide state across scenes, observe `UIApplication` notifications.
4. Move `application(_:supportedInterfaceOrientationsFor:)` (deprecated in 27) to `UIWindowSceneDelegate.supportedInterfaceOrientations(for:)` (27; keep the app-delegate version for earlier OS versions).
5. Move URL opening, user activities, quick actions and state restoration to the scene delegate, and handle them from `connectionOptions` on cold launch.
6. Test in Full Screen, Windowed Apps and Stage Manager on iPad.

SwiftUI apps using the `App` protocol already use scenes. CarPlay scenes use `CPTemplateApplicationScene`.

## Launch screen (App Store rejection)

iOS and iPadOS apps built with the 27 SDK must include a launch screen: Info.plist needs one of `UILaunchStoryboardName`, `UILaunchStoryboards`, `UILaunchScreen` or `UILaunchScreens`. Apps without one are rejected once the App Store accepts 27 SDK builds. An empty `UILaunchScreen` dictionary is enough for a plain background.

## Liquid Glass compatibility mode removed

`UIDesignRequiresCompatibility` is ignored when building with the 27 SDKs: apps that relied on it now get the new design. Remove the key and adopt the design (see uikit-specialist).

## `canOpenURL(_:)` deprecated

Don't check before opening: call `open(_:options:completionHandler:)` and handle `false`. Apps linked on 27 may declare at most 25 `LSApplicationQueriesSchemes` entries; `open` doesn't need them. Prefer universal links over custom URL schemes, which removes the need to check at all.

## External display scenes (iOS and iPadOS)

`windowExternalDisplayNonInteractive` scenes are no longer offered automatically. To show content on an external display, register a scene accessory from the view controller whose content it supplements:

```swift
final class PlayerViewController: UIViewController {
    // Below a 27 deployment target, store AnyObject? and cast with `as? UISceneAccessoryRegistration`.
    #if os(iOS) && !targetEnvironment(macCatalyst)
    private var displayRegistration: UISceneAccessoryRegistration?
    #endif

    override func viewDidLoad() {
        super.viewDidLoad()
        #if os(iOS) && !targetEnvironment(macCatalyst)    // scene accessories are iOS and iPadOS only
        let configuration = UISceneConfiguration()
        configuration.delegateClass = ExternalDisplaySceneDelegate.self
        displayRegistration = registerSceneAccessory(.externalNonInteractive(sceneConfiguration: configuration))
        #endif
    }
}
```

The sample assumes a 27 deployment target; keep the `#if` around the accessory code only, never around the whole view controller.

On a 27 deployment target, remove code that checked the connecting scene's role in `configurationForConnecting`. Below 27, keep it for iOS 26 and earlier (which still connect the scene automatically) and register the accessory only on 27. Control the accessory with `registration.isEnabled`, observe `isAvailable` (tracked in `updateProperties()`), and stop with `unregisterSceneAccessory(_:)`. Only the registration of the topmost, most recently presented view controller is shown.

Without an accessory, the system mirrors the app or shows its windows on the extended display.
