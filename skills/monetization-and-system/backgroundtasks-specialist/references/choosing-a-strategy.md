# Choosing a strategy

**SDK Version:** BackgroundTasks: iOS 13, Mac Catalyst 13.1, tvOS 13, visionOS 1 (not macOS apps or watchOS). `BGContinuedProcessingTask`: iOS and iPadOS 26.

| Job | Mechanism | Notes |
| --- | --- | --- |
| Refresh content so it's fresh when the app opens (feed, prices) | `BGAppRefreshTask` | Short (about 30 seconds); runs when the system predicts the app will be used |
| Heavy deferrable work (database cleanup, ML training, large sync) | `BGProcessingTask` | Minutes; usually at night while charging; can require power and network |
| A job the person starts and waits for (export, batch processing) that should survive leaving the app | `BGContinuedProcessingTask` (iOS 26) | Starts in the foreground from a user action; progress shown in a system Live Activity; the person can cancel it |
| Finish something in flight when the app goes to the background (save, short upload) | `UIApplication.beginBackgroundTask(withName:expirationHandler:)` | Seconds, not minutes |
| Upload or download files, even if the app is suspended or terminated | Background `URLSession` | The system transfers; the app is relaunched to handle the result |
| React to a server change | Push notification (alert, or a silent `content-available` push) | Silent pushes (`apns-push-type: background`, `apns-priority: 5`) give up to 30 seconds, are throttled (more than about three per hour gets limited) and aren't guaranteed |
| Location-based work | Core Location (significant changes, region monitoring, `CLBackgroundActivitySession`) | Needs location authorization |
| Audio, VoIP, navigation, Bluetooth | The matching Background Mode | Only for the actual feature; App Review checks |
| Health research studies | `BGHealthResearchTask` | For research apps; see Apple's documentation for eligibility |

## Rules

- **Pick the lightest mechanism that fits.** Don't use a processing task for a 2-second refresh, or `beginBackgroundTask` for a 5-minute job.
- **Design for the task never running**: refresh when the app comes to the foreground too, and let pushes or the next launch catch up.
- **watchOS** uses its own refresh APIs (`WKApplication.scheduleBackgroundRefresh` and the SwiftUI `backgroundTask` modifier, including `.processingTask` on watchOS 27); **macOS apps** use `NSBackgroundActivityScheduler`. This skill covers BackgroundTasks.
- **Background Modes you don't need get apps rejected**: declare only what the app uses.
