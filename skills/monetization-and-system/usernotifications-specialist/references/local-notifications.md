# Local notifications

**SDK Version:** iOS 10. `setBadgeCount(_:)`: iOS 16 (replaces `applicationIconBadgeNumber`, deprecated in iOS 17).

```swift
func scheduleReminder(id: String, title: String, at components: DateComponents) async throws {
    let content = UNMutableNotificationContent()
    content.title = title
    content.body = String(localized: "Tap to open your list")
    content.sound = .default
    content.threadIdentifier = "reminders"
    content.userInfo = ["reminderID": id]

    let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
    let request = UNNotificationRequest(identifier: "reminder-\(id)", content: content, trigger: trigger)
    try await UNUserNotificationCenter.current().add(request)
}
```

## Triggers

| Trigger | Use |
| --- | --- |
| `UNTimeIntervalNotificationTrigger(timeInterval:repeats:)` | After a delay. **Repeating requires at least 60 seconds** |
| `UNCalendarNotificationTrigger(dateMatching:repeats:)` | At a date or a repeating time (for example every day at 8:00: only `hour` and `minute` set) |
| `UNLocationNotificationTrigger(region:repeats:)` | iOS and watchOS only. On entering or leaving a `CLCircularRegion`; needs location authorization (When In Use is enough); the system limits how many location triggers it monitors at once |
| `nil` | Deliver now |

## Rules

- **The identifier is the key.** Adding a request with an existing identifier replaces it; use stable identifiers derived from your data so you can update or cancel (`removePendingNotificationRequests(withIdentifiers:)`, `removeDeliveredNotifications(withIdentifiers:)`).
- **At most 64 pending local notifications per app**: the system keeps the soonest. For many events, schedule a rolling window and reschedule when the app runs.
- **Calendar components are in the current time zone**: set `timeZone` on the components when the event is tied to another time zone. Daylight saving changes move "every day at 8:00" correctly only with calendar triggers, not time intervals.
- **Localize at delivery time** with `NSString.localizedUserNotificationString(forKey:arguments:)` if the language may change before delivery; `String(localized:)` resolves at scheduling time.
- **Badges**: set `content.badge` or call `setBadgeCount(_:)`; reset it when the person has seen the content. The app decides the number; the system never decrements it.
- **Keep scheduled notifications in sync with your data**: when an item changes or is deleted, update or remove its requests.
- **Scheduling doesn't require authorization**, but nothing is shown without it.
