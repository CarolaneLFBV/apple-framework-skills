# Testing and debugging

**SDK Version:** `xcrun simctl push` and drag-and-drop `.apns` files: Xcode 11.4. Simulator remote push registration with real APNs: Xcode 14 on Apple silicon or T2 Macs running macOS 13 or later.

## Simulator

- Send a payload to a booted simulator: `xcrun simctl push booted com.example.app payload.apns`, or drag an `.apns` file onto the simulator. The `.apns` file is the JSON payload plus a top-level `"Simulator Target Bundle"` key when you don't pass the bundle ID.
- Simulators on Apple silicon or T2 Macs can also receive real pushes from the sandbox APNs with their own device token.

## Device

- **Push Notifications Console** (icloud.developer.apple.com/dashboard): send test pushes with a device token and choose headers. Look up delivery logs (development environment only, kept up to 7 days) with the `apns-unique-id` header returned in the APNs response.
- Command line: `curl` over HTTP/2 to `api.sandbox.push.apple.com` with a JWT (see Apple's "Sending push notifications using command-line tools").
- Device logs in Console: filter on `apsd` (delivery), `SpringBoard` and your extension's process.

## Common failures

| Symptom | Likely cause |
| --- | --- |
| No token | Push Notifications capability missing, no network, simulator without APNs support |
| `BadDeviceToken` | Token from the other environment (development vs production), or token sent as base64 or `description` |
| Delivered but not shown in the foreground | No `willPresent` delegate, or it returned `[]` |
| Tap on a notification does nothing at launch | Delegate set too late (after launch finishes) |
| Service extension not running | Missing `mutable-content: 1`, no alert in the payload, extension deployment target higher than the device's OS, extension crash or memory limit |
| Silent push not received | App force-quit, priority `10` (APNs returns an error: check the response), missing background mode, throttling |
| Local notification never fires | More than 64 pending, repeating interval under 60 s, wrong calendar components or time zone |

## Rules

- **Test with the app in the foreground, background and terminated**, for each notification type.
- **Test permission states**: not determined, provisional, denied, and turned off later in Settings.
