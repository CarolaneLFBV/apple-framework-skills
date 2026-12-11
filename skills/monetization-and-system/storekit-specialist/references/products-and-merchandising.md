# Products and merchandising

**SDK Version:** iOS 15. `groupDisplayName`: iOS 16.4 (back-deployed). `winBackOffers`: iOS 18.

## Fetching products

```swift
let products = try await Product.products(for: ["com.example.pro.monthly", "com.example.pro.yearly"])
```

- **Product IDs come from your configuration**, not from the App Store: `products(for:)` returns only the IDs it recognizes. Missing IDs are silently dropped; a returned array shorter than requested usually means the product is not "Ready to Submit" / approved, the agreements are not signed, or the ID is misspelled. Log it.
- **Fetch once and keep the result** in the store object; refetch when the storefront changes (`Storefront.updates`). Don't fetch on every view appearance.
- **Handle the empty and error cases** in the paywall UI (offline, App Store unavailable) with a retry, instead of an empty screen.
- Sort products yourself (for example by price or by your own order): the order of the result is not guaranteed.

## Prices

- Display `product.displayPrice`. For computed prices (per month of a yearly plan), compute from `product.price` (a `Decimal`) and format with `product.priceFormatStyle`. Never format with the device locale's currency: the storefront's currency can differ.
- For subscriptions, show the period from `product.subscription?.subscriptionPeriod` next to the price.
- Prices and availability depend on the **storefront** (`Storefront.current`), not the device region.

## Subscription details

`product.subscription` (`Product.SubscriptionInfo`) gives:

- `subscriptionGroupID`, `groupLevel`, `groupDisplayName` (iOS 16.4);
- `subscriptionPeriod`;
- `introductoryOffer`, `promotionalOffers`, `winBackOffers` (iOS 18; not filtered by eligibility, see `offers.md`);
- `isEligibleForIntroOffer` (per product) and the static `Product.SubscriptionInfo.isEligibleForIntroOffer(for: groupID)`.

**Check intro offer eligibility before showing "free trial"** text: eligibility is per subscription group and ends after the customer used an intro offer in that group. Advertising a trial the customer can't get is misleading pricing (App Review Guideline 3.1.2).

## Paywall rules

- Show the price, the billing period, what is included, and (for trials) what happens when the trial ends.
- Provide **Restore Purchases** (see `restoring-and-app-transaction.md`) and links to the terms of use and privacy policy.
- Prefer StoreKit views (`SubscriptionStoreView`, `StoreView`) unless the design truly needs a custom paywall: they handle prices, eligibility, localization and accessibility.
