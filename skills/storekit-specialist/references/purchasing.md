# Purchasing

**SDK Version:** `purchase(options:)`: iOS 15. `PurchaseAction` (`@Environment(\.purchase)`): iOS 17. `purchase(confirmIn:options:)`: iOS 17 for the UIKit scene variant; macOS 15.2 for the AppKit (`NSWindow`) variant. A `UIViewController` variant also exists for UIKit.

## Which API

| App | Use |
| --- | --- |
| SwiftUI (any platform, including multi-scene visionOS), iOS 17+ | `@Environment(\.purchase) private var purchase`, then `try await purchase(product)` |
| SwiftUI targeting iOS 15–16 | `try await product.purchase(options:)` |
| UIKit | `try await product.purchase(confirmIn: scene)` with the view's window scene |
| AppKit | `try await product.purchase(confirmIn: window)` |
| watchOS | `try await product.purchase()` |
| StoreKit views | Nothing: the views run the purchase. Observe results with `onInAppPurchaseCompletion` (see `storekit-views.md`) |

`product.purchase(options:)` without a scene still works on iOS, but the system has to guess where to show the confirmation sheet; in multi-window apps pass the scene.

## Handle every result

```swift
@Environment(\.purchase) private var purchase

func buy(_ product: Product) async {
    do {
        let result = try await purchase(product, options: [.appAccountToken(accountID)])
        switch result {
        case .success(let verification):
            // The same handler as the Transaction.updates listener (transactions-and-entitlements.md):
            // ignores unverified results, credits consumables idempotently or refreshes
            // entitlements, then finishes. Never finish here after only refreshEntitlements():
            // consumables are not in currentEntitlements.
            await store.handle(verification)
        case .pending:
            // Ask to Buy or Strong Customer Authentication: the purchase may complete later.
            // It arrives through Transaction.updates. Don't show an error.
            showPendingMessage()
        case .userCancelled:
            break                                        // no error UI
        @unknown default:
            break
        }
    } catch {
        show(error)                                      // see errors.md
    }
}
```

`accountID` is a `UUID` you associate with the person's account on your server.

## Rules

- **`.pending` is not a failure, and may never resolve.** An Ask to Buy decline produces no transaction: don't keep a spinner waiting.
- **`.pending` follow-up:** The result comes later through `Transaction.updates`, possibly after the app relaunches: the launch-time listener (see `transactions-and-entitlements.md`) handles it.
- **`.userCancelled` shows nothing.**
- **The purchase result and `Transaction.updates` can both deliver the same transaction.** Make delivery idempotent (key it by `transaction.id`), especially for consumables.
- **Disable the buy button during a purchase**, and never run two purchases of the same product concurrently.
- **`appAccountToken` must be a UUID** that you can map back to the account. Use a stable value per account (not a random one per purchase) when the server needs to match transactions to accounts. It is copied to renewals.
- **Consumables:** credit the balance on your server or in durable local storage before `finish()`. Consumables never appear in `currentEntitlements`; after they are finished, they appear in `Transaction.all` only if the `SKIncludeConsumableInAppPurchaseHistory` Info.plist key is set (iOS 18+).
- **`AppStore.canMakePayments`** is `false` when purchases are restricted (Screen Time, MDM). Show the products but explain that purchases are disabled, rather than hiding the store.
- **Purchase options are validated.** An invalid option (bad offer, wrong quantity) makes the purchase throw `Product.PurchaseError` or `StoreKitError`.
