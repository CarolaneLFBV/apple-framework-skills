# Restoring purchases and AppTransaction

**SDK Version:** `AppStore.sync()`: iOS 15. `AppTransaction`: iOS 16, macOS 13. `appTransactionID`, `originalPlatform`: iOS 18.4, back-deployed to iOS 16. `AppTransaction.refresh()`: iOS 16.

## Restore purchases

StoreKit 2 keeps transactions in sync automatically: on a new device, `Transaction.currentEntitlements` already contains past purchases. A **Restore Purchases** button is still required by App Review for apps with non-consumables or subscriptions.

```swift
Button("Restore Purchases") {
    Task {
        do {
            try await AppStore.sync()
            await store.refreshEntitlements()
        } catch {
            // StoreKitError.userCancelled when the person dismisses the sign-in prompt.
        }
    }
}
```

- **Call `AppStore.sync()` only from an explicit user action.** It can prompt for the Apple Account password. Never call it at launch or on a timer.
- `SubscriptionStoreView` has a built-in restore button (`.storeButton(.visible, for: .restorePurchases)`).

## AppTransaction

`AppTransaction.shared` returns the signed record of the app's own purchase (download):

- `originalAppVersion` / `originalPurchaseDate`: when the customer first got the app.
- `appTransactionID` (iOS 18.4, back-deployed to iOS 16): unique per Apple Account (per family member with Family Sharing); a stable identifier to send to your server.
- `environment`: `.production`, `.sandbox` or `.xcode`.

Verify it like a transaction (`.verified` / `.unverified`). `AppTransaction.refresh()` fetches a new one from the server and may prompt for authentication: call it only from a user action when `shared` fails.

## Paid app to free with in-app purchases

Grant existing customers what they paid for, using `originalAppVersion`:

```swift
/// CFBundleVersion (build number, on iOS) of the first free release.
let firstFreeBuild = "<build number of the first free version>"

if case .verified(let appTransaction) = try await AppTransaction.shared,
   appTransaction.originalAppVersion.compare(firstFreeBuild, options: .numeric) == .orderedAscending {
    // Acquired before the app became free: grant the legacy entitlement.
}
```

- **On iOS, `originalAppVersion` is the build number** (`CFBundleVersion`), not the marketing version. Compare against the build number of the first free version. On macOS it is `CFBundleShortVersionString`.
- In the sandbox, `originalAppVersion` is always `"1.0"`: unit-test the comparison logic with injected values rather than relying on sandbox data.
