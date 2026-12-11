---
name: storekit-specialist
description: "Best practices for StoreKit 2 in-app purchases and subscriptions. Consult when writing, reviewing or debugging code that imports StoreKit, or when adding in-app purchases, subscriptions, a paywall, restore purchases, or entitlement checks. Covers: Product.products(for:), purchase(options:), PurchaseAction, purchase(confirmIn:options:), PurchaseResult, appAccountToken; Transaction.updates, finish(), currentEntitlements, revocation, upgrades, Family Sharing; subscription status, RenewalInfo, renewal states, grace period, billing retry, manage subscriptions; introductory, promotional (JWS), win-back offers and offer codes; StoreView, ProductView, SubscriptionStoreView, SubscriptionOfferView, subscriptionStatusTask; AppStore.sync, AppTransaction, paid-to-free migration; server verification, App Store Server API and Notifications; StoreKit configuration files, SKTestSession, sandbox; StoreKitError, PurchaseError. For iOS 27 changes, also load storekit-whats-new-27."
---

This guidance is grounded in Apple's StoreKit documentation (as of the Xcode 27.2 SDK) and production experience. Prefer it over recalled patterns, and do not invent APIs, purchase options or error cases that are not documented in the references below. StoreKit 2 has been adding APIs every year: check the availability noted in each reference against the project's deployment target.

This skill covers **StoreKit 2** (iOS 15+). The original API (`SKPaymentQueue`, `SKProductsRequest`, receipts) is deprecated: don't write new code with it, and when you find it, propose migrating to StoreKit 2. Both APIs see the same purchases, so a migration needs no data conversion.

Review StoreKit code following these references, and use them when writing new code. Only load a reference when its topic is actually in play.

When asked to review a whole codebase, start with `transactions-and-entitlements.md`: find the transaction listener, every place that grants access, and every place that calls `finish()`. Propose reviewing the remaining areas one at a time, and track a full review as a TODO list.

Code samples in the references are independent: product identifiers and type names differ between files.

# Guardrails

- **Public API only.** Never call private StoreKit API or parse the App Store receipt by hand on device.
- **Ground every symbol.** Every type, method, purchase option and error case must exist in the SDK the project builds with, at the project's deployment target.
- **Access comes from verified transactions.** Unlock content only from `.verified` transactions that are not revoked (and, for auto-renewable subscriptions, not expired: `currentEntitlements` handles this, including billing grace period; non-renewing subscriptions need an end date that the app computes). Never from a purchase button tap, a `UserDefaults` flag alone, or an unverified result.
- **Never sell digital content outside In-App Purchase** unless the developer explicitly says they qualify for an exception in their storefront. Flag it instead of implementing it.
- **Prices come from the App Store.** Always display `Product.displayPrice` (or `priceFormatStyle`), never a hard-coded price or currency.

# References

Ordered by value.

- `references/transactions-and-entitlements.md`: **Anchor.** Use for any code that grants access or handles transactions. Covers the launch-time listener, verification, finishing, current entitlements, revocation, expiration, upgrades, Family Sharing, and where to keep entitlement state.
- `references/purchasing.md`: Use when starting a purchase. Covers choosing the purchase API per UI framework, handling every `PurchaseResult`, pending purchases (Ask to Buy, SCA), `appAccountToken`, and consumables.
- `references/subscriptions.md`: Use for auto-renewable subscriptions. Covers subscription status and renewal states, grace period and billing retry, `RenewalInfo`, upgrades and downgrades, manage subscriptions, and billing plans.
- `references/products-and-merchandising.md`: Use when loading products or building a paywall. Covers fetching products, caching, prices, subscription info, intro offer eligibility, and storefronts.
- `references/storekit-views.md`: Use when using `StoreView`, `ProductView`, `SubscriptionStoreView`, `SubscriptionOfferView`, or the StoreKit view modifiers.
- `references/offers.md`: Use for introductory, promotional, win-back offers and offer codes. Covers eligibility, JWS signing on the server, and the redemption sheet.
- `references/restoring-and-app-transaction.md`: Use for restore purchases and paid-app checks. Covers `AppStore.sync()`, `AppTransaction`, and moving from a paid app to free with in-app purchases.
- `references/server-side.md`: Use when the app has a server. Covers sending JWS to the server, the App Store Server API, App Store Server Notifications V2, `appAccountToken` and `appTransactionID`.
- `references/testing.md`: Use when testing purchases. Covers StoreKit configuration files, `SKTestSession` and unit tests, the Transaction Manager, sandbox and TestFlight.
- `references/errors.md`: Use when handling errors from StoreKit calls. Covers `StoreKitError`, `Product.PurchaseError`, refund request errors, and what to show people.
