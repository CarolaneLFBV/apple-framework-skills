# Delegate and actions

**SDK Version:** `UNUserNotificationCenterDelegate`: iOS 10. Async delegate methods: iOS 15. `UNNotificationPresentationOptions.banner` and `.list`: iOS 14 (`.alert` is deprecated).

## Set the delegate early

Assign `UNUserNotificationCenter.current().delegate` **before the app finishes launching** (in `application(_:didFinishLaunchingWithOptions:)`, or in the `App` initializer through an app delegate adaptor). A tap on a notification that launched the app is delivered to the delegate right after launch: set it later and the tap is lost.

```swift
import SwiftUI
import UserNotifications

/// A separate, nonisolated delegate: the protocol isn't main-actor isolated, and
/// UNNotification and UNNotificationResponse aren't Sendable. Extract plain values, then hop.
nonisolated final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate, Sendable {
    // The app is in the foreground: decide whether to show the notification.
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }

    // The person tapped the notification or chose an action.
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse) async {
        let action = response.actionIdentifier
        let itemID = response.notification.request.content.userInfo["itemID"] as? String
        let replyText = (response as? UNTextInputNotificationResponse)?.userText

        switch action {
        case UNNotificationDefaultActionIdentifier:
            if let itemID { await Router.shared.open(itemID: itemID) }        // tapped the notification
        case "MARK_DONE":
            if let itemID { await TaskStore.shared.markDone(itemID) }
        case "REPLY":
            if let itemID, let replyText { await Messages.shared.reply(replyText, to: itemID) }
        default:
            break      // UNNotificationDismissActionIdentifier arrives only with .customDismissAction
        }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate {
    let notificationDelegate = NotificationDelegate()   // the center's delegate is weak: keep it alive

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = notificationDelegate
        registerCategories()
        return true
    }

    private func registerCategories() {
        let done = UNNotificationAction(identifier: "MARK_DONE", title: "Done", options: [])
        let reply = UNTextInputNotificationAction(identifier: "REPLY", title: "Reply",
                                                  options: [], textInputButtonTitle: "Send",
                                                  textInputPlaceholder: "Message")
        let category = UNNotificationCategory(identifier: "TASK", actions: [done, reply],
                                              intentIdentifiers: [], options: [])
        UNUserNotificationCenter.current().setNotificationCategories([category])
    }
}

@main
struct MyApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    var body: some Scene { WindowGroup { ContentView() } }
}
```

`Router`, `TaskStore` and `Messages` stand for your code (main-actor types or actors; `await` hops to them).

## Rules

- **`willPresent` controls foreground display.** Without a delegate that implements it, or returning `[]`, notifications don't show while the app is in the foreground.
- **The center's `delegate` is weak.** Keep the delegate object alive (here, as a property of the app delegate), or taps are silently lost.
- **Complete quickly.** In `didReceive`, the app may have been launched in the background for an action without `.foreground`: do the work, persist it, and return. Don't present UI unless the action has `.foreground`.
- **Action options**: `.foreground` opens the app, `.destructive` styles the button, `.authenticationRequired` requires unlocking. Actions without `.foreground` run in the background with limited time.
- **Register categories at every launch** with `setNotificationCategories(_:)`; it replaces the whole set. The `categoryIdentifier` in local content or the `category` key in the push must match.
- **Route taps** with data from `userInfo` (an ID, never a full object). Validate it: the data may be stale or refer to deleted content.
- **Don't navigate directly from the delegate on a cold launch.** `didReceive` can run before the scene and navigation state exist. Store the pending destination (for example in an `@Observable` router) and consume it once the UI is ready.
- **Swift 6 concurrency**: don't assume the main thread. Keep the delegate `nonisolated` (as above), pass only Sendable values (strings, IDs) to main-actor code, and hop with `await`. Conforming `UIApplicationDelegate` (main actor) to `UNUserNotificationCenterDelegate` directly makes non-Sendable parameters cross actors and can fail to compile in Swift 6 mode.
- **macOS**: use `NSApplicationDelegate` and the same `UNUserNotificationCenterDelegate` methods; set the delegate in `applicationWillFinishLaunching(_:)` (or at the latest in `applicationDidFinishLaunching(_:)`).
