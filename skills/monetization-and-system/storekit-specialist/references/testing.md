# Testing

**SDK Version:** StoreKit Testing in Xcode: Xcode 12+. `SKTestSession` (StoreKitTest): iOS 14. `SKTestSession.buyProduct(identifier:options:)`, used below: iOS 17, macOS 14.

| Environment | When | Notes |
| --- | --- | --- |
| Xcode, StoreKit configuration file | Daily development, UI, edge cases | No App Store Connect setup needed; `environment == .xcode` |
| Unit tests with `SKTestSession` | Automated tests of purchase logic | Same configuration file |
| Sandbox | Before release, real App Store Connect products | Sandbox Apple Account (Settings › Developer › Sandbox Account on device) |
| TestFlight | Beta testers | Uses sandbox; subscriptions renew on an accelerated schedule |

## StoreKit configuration file

- Create it with File › New › File from Template › StoreKit Configuration File, optionally synced with App Store Connect.
- Select it in the scheme (Run › Options › StoreKit Configuration). Without it, the app talks to the sandbox.
- Use **Debug › StoreKit › Manage Transactions** (Transaction Manager) to approve Ask to Buy, refund, expire subscriptions, and trigger billing issues.
- Set renewal speed, failures (`Enable Interrupted Purchases`, errors per API), and storefront in the file's editor.

## Unit tests

```swift
import StoreKitTest
import Testing

@Test func purchaseUnlocksPro() async throws {
    let session = try SKTestSession(configurationFileNamed: "Products")
    session.resetToDefaultState()
    session.clearTransactions()
    session.disableDialogs = true

    let transaction = try await session.buyProduct(identifier: "com.example.pro")
    // Assert your store recomputes entitlements from the transaction.
    _ = transaction
}
```

- Use `session.expireSubscription(productIdentifier:)`, `refundTransaction(identifier:)`, `askToBuyEnabled`, and failure settings to cover edge cases.
- Xcode 27 fixes several StoreKit Testing bugs and adds local testing for offer codes, Bundles and Suites, and volume purchases: see the storekit-whats-new-27 skill.
- Test the paths that matter: pending, cancelled, refunded, expired, upgraded, grace period, unverified.

## Rules

- **Test the launch-time listener**: buy in the Transaction Manager while the app is running and while it is closed.
- **Test on a device against the sandbox before release**: products must be approved or "Ready to Submit", and the Paid Apps agreement signed, or `products(for:)` returns nothing.
- **Don't ship a configuration file selected in the release scheme** (it has no effect in App Store builds, but keep schemes clean).
