# StoreKit views

**SDK Version:** `StoreView`, `ProductView`, `SubscriptionStoreView` and the StoreKit view modifiers: iOS 17, macOS 14, tvOS 17, watchOS 10, visionOS 1. `SubscriptionOfferView`: iOS 26, iPadOS 26, visionOS 26.

StoreKit views load products, show localized prices and offers, check eligibility, run the purchase and present system confirmation. Use them unless the design needs a fully custom paywall.

| View | Use |
| --- | --- |
| `ProductView(id:)` | One product, with icon, name, description and buy button |
| `StoreView(ids:)` | A list of products (consumables, non-consumables) |
| `SubscriptionStoreView(groupID:)` | A paywall for one subscription group, with plans, offers, restore and policies |
| `SubscriptionOfferView` (iOS 26) | A compact card that promotes one subscription plan, for example an upgrade |

## Useful modifiers

- `.onInAppPurchaseCompletion { product, result in … }`: **replaces** the default delivery. Without it (or with `nil`), successful view purchases are emitted on `Transaction.updates`; once you add it, the result goes to your action instead, and only one action runs per purchase. So inside it, pass a successful verification result to the same handler as your listener (deliver, then `finish()`), and handle `.failure` (show an error: the default alert no longer appears) and `.success(.pending)`. Never use it only to dismiss the paywall.
- `.onInAppPurchaseStart { product in … }`: react before a purchase (analytics, disable UI).
- `.subscriptionStatusTask(for: groupID) { taskState in … }`: load and observe subscription status for a group.
- `.currentEntitlementTask(for: productID) { taskState in … }`: observe one non-consumable's entitlement.
- `.storeButton(.visible, for: .restorePurchases)`, `.subscriptionStorePolicyDestination(url:for:)`: restore button and policy links on `SubscriptionStoreView`.
- `.subscriptionStoreControlStyle(_:)`, `.productViewStyle(_:)`: layout styles.
- `.preferredSubscriptionPricingTerms(_:)` (iOS 26.4): choose which billing plan a store displays.

## Rules

- **Pick one delivery path for view purchases.** Simplest: don't add `onInAppPurchaseCompletion`, and let the launch-time listener (see `transactions-and-entitlements.md`) deliver and finish. If you add it, it must deliver and finish. Keep the listener either way, for purchases from other devices, renewals and refunds.
- **Gate the paywall on status, not on the view.** Use `subscriptionStatusTask` or your store object to decide whether to show the paywall at all.
- **Don't wrap a view's buy button in your own purchase call.** The view already runs the purchase.
- **Check availability** before using `SubscriptionOfferView` (iOS 26, not macOS) and modifiers added after iOS 17.
