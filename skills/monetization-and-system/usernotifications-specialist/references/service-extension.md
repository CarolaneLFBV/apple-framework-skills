# Notification service extension

**SDK Version:** `UNNotificationServiceExtension`: iOS 10, macOS 10.14, watchOS 6. The sample uses `OSAllocatedUnfairLock` (iOS 16, macOS 13, watchOS 9); with older deployment targets use `NSLock` (or `Mutex` from Synchronization on iOS 18+). Communication notifications (`updating(from:)` with an `INSendMessageIntent`): iOS 15.

A service extension modifies a remote notification before it's shown: download an attachment, decrypt the content, fetch extra text, or turn it into a communication notification.

- Runs only for pushes with `"mutable-content": 1` **and** an alert (title, subtitle or body).
- Has about **30 seconds**; then `serviceExtensionTimeWillExpire()` is called and you must deliver the best content you have.

```swift
import UserNotifications
import UniformTypeIdentifiers
import os

// didReceive, the download callback and serviceExtensionTimeWillExpire run on different threads.
// `nonisolated` keeps the class off the main actor in targets with main-actor-by-default.
nonisolated final class NotificationService: UNNotificationServiceExtension, @unchecked Sendable {
    private let state = OSAllocatedUnfairLock<(handler: ((UNNotificationContent) -> Void)?, best: UNNotificationContent?)>(
        uncheckedState: (nil, nil))

    override func didReceive(_ request: UNNotificationRequest,
                             withContentHandler contentHandler: @escaping (UNNotificationContent) -> Void) {
        state.withLockUnchecked { $0 = (contentHandler, request.content) }
        guard let string = request.content.userInfo["image"] as? String, let url = URL(string: string) else {
            return finish(adding: nil)
        }
        var urlRequest = URLRequest(url: url)
        urlRequest.timeoutInterval = 20                       // stay under the ~30 s budget
        URLSession.shared.downloadTask(with: urlRequest) { [self] location, response, _ in
            var attachment: UNNotificationAttachment?
            if let location, (response as? HTTPURLResponse)?.statusCode == 200 {
                // CDN URLs often have no extension: fall back to the MIME type.
                let ext = url.pathExtension.isEmpty
                    ? (response?.mimeType.flatMap { UTType(mimeType: $0)?.preferredFilenameExtension } ?? "jpg")
                    : url.pathExtension
                attachment = Self.attachment(from: location, ext: ext)
            }
            finish(adding: attachment)
        }.resume()
    }

    override func serviceExtensionTimeWillExpire() {
        finish(adding: nil)                                   // deliver what we have
    }

    /// Calls the content handler at most once, whichever path gets here first.
    private func finish(adding attachment: UNNotificationAttachment?) {
        let (handler, best) = state.withLockUnchecked { s in
            defer { s.handler = nil }
            return (s.handler, s.best)
        }
        guard let handler, let best,
              let content = best.mutableCopy() as? UNMutableNotificationContent else { return }
        if let attachment { content.attachments = [attachment] }
        handler(content)
    }

    private static func attachment(from location: URL, ext: String) -> UNNotificationAttachment? {
        // Move the file to a path with the right extension: the type is inferred from it.
        let target = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString).appendingPathExtension(ext)
        guard (try? FileManager.default.moveItem(at: location, to: target)) != nil else { return nil }
        return try? UNNotificationAttachment(identifier: "image", url: target, options: nil)
    }
}
```

## Rules

- **Always call the content handler exactly once**, on every path, or the original content is shown after the timeout. The download and the time limit can race: guard the handler as above.
- **Match the deployment target**: a new extension target defaults to the latest OS. If it's higher than the device's, the extension never runs and pushes show unmodified.
- **Attachments** must be local files with a recognized extension and within size limits (images ~10 MB, audio ~5 MB, video ~50 MB); the system moves them into its own storage.
- **Decryption**: send encrypted fields in the payload and decrypt with a key from a shared keychain access group. On failure, show a generic text rather than ciphertext.
- **Communication notifications** (messages, calls), with the Communication Notifications capability:
  1. Build an `INSendMessageIntent` with the sender's `INPerson` (with an image).
  2. Donate it: `INInteraction(intent:response:)` with `direction = .incoming`, then `donate`.
  3. Call `try content.updating(from: intent)`: it **throws** and **returns a new** `UNNotificationContent`, which is what you pass to the content handler. On failure, deliver the original content.
  4. List `INSendMessageIntent` in `NSUserActivityTypes` in the Info.plist (the app's, and in practice the extension's too), or no avatar appears.
- **Memory is limited** (much less than an app): no large image processing.
- **The extension is a separate target**: share code and keychain items through frameworks and access groups.
- **Filtering** a notification out entirely requires the `com.apple.developer.usernotifications.filtering` entitlement, granted by Apple; with it, pass an empty `UNNotificationContent()` to the handler.
