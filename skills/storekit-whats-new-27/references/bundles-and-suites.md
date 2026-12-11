# Bundles and Suites

**SDK Version:** `Product.ProductType.subscriptionBundle`, `.subscriptionSuite`, `Product.SubscriptionInfo.BundledSubscription`, `bundledSubscriptions`: iOS 27 (all platforms). `AppStoreMerchandisingKind.subscriptionBundle(_:)` and `AppStore.presentMerchandising(_:from:)`: iOS 26, macOS 26.2, tvOS 26.

A **subscription Bundle** gives access to several subscriptions with one purchase, within one app, across a developer's apps, or across developers. A **Suite** is a related product type for multiple subscriptions. Apple announced them for "later this year" with the 27 releases: check the App Store Connect status before shipping a dependency on them, and prototype in Xcode 27.

## What the app sees

- `product.type` can be `.subscriptionBundle` or `.subscriptionSuite`. **Code that switches over product types must handle unknown values** (`ProductType` is a struct with static values, so add a default).
- `product.subscription?.bundledSubscriptions` lists the subscriptions in a bundle, each a `BundledSubscription` with `id`, `displayName`, `description`, `displayPrice`, `price`, `subscriptionGroupID`, `subscriptionGroupDisplayName`, `subscriptionGroupLevel` and `isFamilyShareable`.
- Transactions created by a bundle purchase or renewal carry `bundleProductID`, `bundleSubscriptionGroupID`, `bundleTransactionID` and `bundleOriginalTransactionID`. `previousOriginalTransactionID` links a subscription that a customer switched between standalone and bundle (in either direction).

## Entitlements

Each subscription included in a bundle reaches the app as its own transaction for that subscription's product: grant access from `Transaction.currentEntitlements` as usual. Use the bundle fields for analytics or UI ("included in your bundle"), not as an extra access check.

Don't hard-code bundle composition: read it from `bundledSubscriptions`.
