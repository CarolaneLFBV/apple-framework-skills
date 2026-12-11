# Authorization

**SDK Version:** `requestAuthorization(options:)`: iOS 10 (the async form needs Swift concurrency, iOS 13+). `.provisional`, `.criticalAlert`, `.providesAppNotificationSettings`: iOS 12. `.timeSensitive` option: deprecated (iOS 15 only); time-sensitive delivery uses an entitlement and `interruptionLevel`.

## When to ask

- **In context**, after the person does something that benefits from notifications (sets a reminder, follows an order), with a sentence explaining what they'll receive. Asking at first launch gets denials that are hard to reverse: the system prompt appears **only once**.
- **Provisional authorization** (`.provisional`) needs no prompt: notifications go quietly to Notification Center with buttons to keep or turn them off. Good for apps whose value people discover over time. Ask for full authorization later.

```swift
func requestNotifications() async -> Bool {
    let center = UNUserNotificationCenter.current()
    let settings = await center.notificationSettings()
    switch settings.authorizationStatus {
    case .notDetermined:
        return (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    case .authorized, .provisional:
        return true
    case .denied:
        return false            // explain, and offer a button that opens Settings
    default:
        return true      // .ephemeral (App Clips; iOS, Mac Catalyst and visionOS only, so not named here)
    }
}
```

## Rules

- **Read `notificationSettings()` each time it matters** (at launch, on returning to the foreground): people change settings at any time. Check `alertSetting`, `soundSetting`, `badgeSetting` and `authorizationStatus`.
- **Denied:** the app can't prompt again. Explain why notifications help and open the app's Settings page (`UIApplication.openNotificationSettingsURLString` on iOS 16+, or `openSettingsURLString`).
- **Remote notifications need authorization to display alerts**, but registering for a device token doesn't (see `remote-notifications.md`).
- **Critical alerts** bypass mute and Focus: include `.criticalAlert` in the `requestAuthorization` options, and hold the `com.apple.developer.usernotifications.critical-alerts` entitlement, granted by Apple on request for health, safety and security uses.
- Locally, critical alerts use `UNNotificationSound.defaultCritical` (or `criticalSoundNamed(_:withAudioVolume:)`).
- **Time-sensitive** notifications (`interruptionLevel = .timeSensitive`) need the Time Sensitive Notifications capability (`com.apple.developer.usernotifications.time-sensitive`); people can still turn them off per app.
- **`.providesAppNotificationSettings`** adds a link in Settings to your in-app notification settings; handle `userNotificationCenter(_:openSettingsFor:)` in the delegate.
- **App Clips** get ephemeral authorization (`.ephemeral`) through their Info.plist key, for a limited time.
