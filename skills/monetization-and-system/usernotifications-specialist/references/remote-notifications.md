# Remote notifications

**SDK Version:** all. `apns-push-type` header: required for watchOS 6 and later; recommended for macOS, iOS, tvOS and iPadOS.

## Registration

- Add the **Push Notifications** capability (the `aps-environment` entitlement).
- Call `UIApplication.shared.registerForRemoteNotifications()` (or `NSApplication.shared.registerForRemoteNotifications()`) **at every launch**; it doesn't prompt the person. The token arrives in `application(_:didRegisterForRemoteNotificationsWithDeviceToken:)`, failures in `application(_:didFailToRegisterForRemoteNotificationsWithError:)`.
- **Send the token as hex** to your server, every time: tokens change (restore, reinstall, OS update).

```swift
func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
    let token = deviceToken.map { String(format: "%02x", $0) }.joined()
    Task { try? await API.registerPushToken(token) }      // your server call
}
```

## Sending (server)

`POST /3/device/<token>` over HTTP/2 to `api.sandbox.push.apple.com` (development builds) or `api.push.apple.com` (TestFlight and App Store). Prefer **token-based authentication** (a `.p8` key, `authorization: bearer <JWT>`, refreshed at most every 20 minutes and at least every hour). The JWT header is `{"alg": "ES256", "kid": "<10-character Key ID>"}` and the claims `{"iss": "<Team ID>", "iat": <now, Unix seconds>}`, signed with the `.p8` key.

| Header | Use |
| --- | --- |
| `apns-push-type` | `alert` for visible notifications, `background` for silent ones (others: `voip`, `complication`, `fileprovider`, `mdm`, `location`, `liveactivity`, `pushtotalk`, `widgets`, `controls`, `accessory`) |
| `apns-topic` | the app's bundle ID (with a suffix for some push types) |
| `apns-priority` | `10` immediate (the default when omitted), `5` power-friendly, `1` prioritize power and don't wake the device. Use `10` for alerts only when they need immediate action. **Background pushes must send `5`** (`10` is an error) |
| `apns-expiration` | when APNs stops trying (`0`: deliver once or drop) |
| `apns-collapse-id` | newer notifications with the same ID replace older ones (up to 64 bytes) |
| `apns-id` | optional UUID to trace the request |

```json
{
  "aps": {
    "alert": { "title": "Order shipped", "body": "Arrives tomorrow" },
    "sound": "default",
    "badge": 3,
    "thread-id": "order-42",
    "category": "ORDER",
    "mutable-content": 1,
    "relevance-score": 0.8
  },
  "orderID": "42"
}
```

- `"interruption-level"` (`passive`, `active`, `time-sensitive`, `critical`) is optional; `time-sensitive` needs the Time Sensitive capability. A **critical** push also needs the entitlement and a `sound` dictionary: `{"critical": 1, "name": "default", "volume": 1.0}` (a plain string `sound` is for regular pushes).
- Custom keys go **outside** `aps`. The payload limit is **4 KB** (5 KB for VoIP).
- Localize with `title-loc-key` / `loc-key` and `loc-args`, resolved on device from the app's strings.

## Background (silent) pushes

- Payload `{"aps": {"content-available": 1}}` with no alert, sound or badge; `apns-push-type: background`, `apns-priority: 5`.
- Enable **Background Modes › Remote notifications**. The app gets about 30 seconds in `application(_:didReceiveRemoteNotification:fetchCompletionHandler:)` (or the async variant).
- **Throttled and not guaranteed**: a few per hour at most; not delivered if the person force-quit the app; coalesced. Never use them for anything time-critical.

## Rules

- **Match the host to the environment**: a development token sent to production (or the reverse) fails with `BadDeviceToken`; a key restricted to one environment used against the other host returns `403 BadEnvironmentKeyIdInToken`.
- **Handle APNs responses**:
  - `410 Unregistered` or `ExpiredToken`: stop using the token, if your server didn't update it after the response's `timestamp`.
  - Don't retry `BadDeviceToken`, `DeviceTokenNotForTopic`, `Forbidden`, `PayloadTooLarge`, `InvalidProviderToken` (check `kid`, `iss` and the key).
  - `5xx`: retry later with backoff.
- **Don't assume a device token length** on the server.
- **While a device is offline, APNs keeps only one pending notification per app**: bursts lose older notifications.
  - `429 TooManyRequests`: back off.
- **Cache one JWT per key** and reuse it on every connection: regenerating it more than once every 20 minutes returns `429 TooManyProviderTokenUpdates`, and an `iat` older than one hour returns `403 ExpiredProviderToken`.
- **Don't send sensitive content in clear text** when it matters: encrypt it and decrypt in a service extension (see `service-extension.md`).
- **Live Activities and widgets** use their own push types and tokens (see the activitykit-specialist and widgetkit-specialist skills).
