# Subscriptions

**SDK Version:** iOS 15. `Product.SubscriptionInfo.status(transactionID:)`: iOS 18.4. Billing plan types and `pricingTerms`: iOS 26.4.

Auto-renewable subscriptions belong to a **subscription group**. A customer has at most one active subscription per group; the group's levels define upgrades (higher rank), downgrades and crossgrades.

## Access vs status

For **access**, use `Transaction.currentEntitlements` (see `transactions-and-entitlements.md`): it contains the latest transaction of each active subscription, including during a billing grace period.

For **status** (to adapt the UI or win back customers), use the subscription status API:

```swift
let statuses = try await Product.SubscriptionInfo.status(for: groupID)
for status in statuses {
    guard case .verified(let renewalInfo) = status.renewalInfo,
          case .verified(let transaction) = status.transaction else { continue }
    switch status.state {
    case .subscribed:       break                    // active
    case .inGracePeriod:    showFixPaymentBanner()   // still has access
    case .inBillingRetryPeriod: showFixPaymentBanner() // access per your policy; App Store is retrying
    case .expired:          showResubscribe(reason: renewalInfo.expirationReason)
    case .revoked:          break                    // refunded or removed
    default:                break
    }
    _ = transaction
}
```

`status(for:)` returns one entry per subscription the customer can access in the group (their own and Family Sharing). Several entries are normal: grant access if any is active.

## Rules

- **Turn on Billing Grace Period** in App Store Connect and keep access during `.inGracePeriod`: the customer has not lost their subscription. During `.inBillingRetryPeriod` the App Store keeps retrying; prompt the person to fix their payment method (`showManageSubscriptions(in:)`).
- **Read `RenewalInfo`** for what happens next: `willAutoRenew`, `autoRenewPreference` (the product they will renew into after a downgrade or crossgrade), `expirationReason`, `gracePeriodExpirationDate`, `priceIncreaseStatus`. Verify it like a transaction.
- **Upgrades take effect immediately** (with a prorated refund); downgrades and crossgrades to a different duration take effect at the next renewal. Purchasing another product in the same group performs the change; don't ask people to cancel first.
- **Offer a way to manage subscriptions** in the app: `.manageSubscriptionsSheet(isPresented:)` in SwiftUI, `AppStore.showManageSubscriptions(in:)` in UIKit (variants with `subscriptionGroupID:` show one group).
- **Show the renewal price and period** on the paywall, from `product.displayPrice` and `subscription.subscriptionPeriod`. App Review checks this.
- **Don't keep access past `expirationDate`, or past `RenewalInfo.gracePeriodExpirationDate` while in grace period.** On device, `currentEntitlements` applies this for you; server-side, use App Store Server Notifications to stay current (see `server-side.md`).
- **`Transaction.updates` delivers each renewal.** Recompute entitlements for each; don't schedule local timers to expire access.

## Billing plans (iOS 26.4+)

A subscription can offer several **pricing terms**, for example a yearly plan billed up front or billed monthly with a 12-month commitment. `product.subscription?.pricingTerms` lists them; each has a `billingPlanType` (`.upFront` or `.monthly`).

- Buy a specific plan with the `.billingPlanType(_:)` purchase option.
- A transaction bought on the monthly plan has `billingPlanType == .monthly` and a `commitmentInfo` describing the commitment; `RenewalInfo` describes the plan after the commitment.
- Show the per-period price and the total commitment price. How pricing terms expose prices changes in the 27.3 SDK: see the storekit-whats-new-27 skill.
- `SubscriptionStoreView` presents the plans itself; choose which one it shows with `preferredSubscriptionPricingTerms(_:)`.
