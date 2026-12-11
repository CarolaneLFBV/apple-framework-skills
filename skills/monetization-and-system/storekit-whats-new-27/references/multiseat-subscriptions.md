# Multiseat subscriptions

**SDK Version:** `Transaction.OwnershipType.assigned` is back-deployed to iOS 15 (no `#available` needed), and assigned transactions reach apps on every platform and OS version, so entitlement code on older systems must accept them. Group Purchases need **Xcode 27.3**; the multiseat API (seat-based pricing terms, `multiSeatInfo`, invitation and data sharing consent sheets) needs **iOS, iPadOS, macOS 27.3**. The purchase options `seats(_:)` and `multiSeatInvitationSheetSuppressed(_:)` are back-deployed to iOS 15 / macOS 12. Suppressing the invitation sheet only takes effect where the app can present it later, on 27.3+; on earlier versions the system still shows it after a group purchase, so send the purchaser to `showManageSubscriptions(in:subscriptionGroupID:)` to invite more people.

A *multiseat subscription* is an ordinary auto-renewable subscription bought with a quantity greater than one; each unit is a *seat*. There is no new product type: the same product ID sells individually and by seat.

- **Group Purchases**: a customer (the *group purchaser*) buys up to 100 seats in your app and invites people. Group purchasing is in the app on iOS, iPadOS and macOS.
- **Volume Purchasing**: an organization buys seats in Apple Business or Apple School Manager and assigns them with device management. No maximum.

**This affects apps that don't plan to sell groups.** Multiseat purchasing is on by default for all auto-renewable subscriptions in App Store Connect, **including existing ones in StoreKit 2 apps without Family Sharing**; only subscriptions created before September 14, 2026 in apps that don't use StoreKit 2 or that have Family Sharing on were opted out. Review each subscription's Purchase Options in App Store Connect, and make sure entitlement code handles assigned transactions.

## Entitlements

Grant access exactly as for any subscription: each verified, unrevoked transaction from `Transaction.currentEntitlements` (which already drops expired subscriptions and keeps those in billing grace period; don't add a date filter). That now includes `ownershipType == .assigned`.

| Person | Transaction |
| --- | --- |
| Group purchaser | `ownershipType == .purchased`, `purchasedQuantity` = number of seats, `multiSeatInfo` (27.3) |
| Invited member, Apple-hosted invitations | Their own transaction, `ownershipType == .assigned`, no `appAccountToken` |
| Person given a seat by an organization | `ownershipType == .assigned` |
| Invited member, developer-hosted invitations | **No transaction**: your server is the source of truth |

- **Decide each person's access from their own transaction**, never the group purchaser's.
- A removed member or reclaimed seat gets `revocationType == .assignmentRevocation` (the release notes call it `assignmentRevoked`; the symbol is `assignmentRevocation`).
- **Code that only accepts `.purchased` and `.familyShared` locks out assigned seats.** Search for switches on `ownershipType`.
- Some App Store Server API endpoints reject assigned transactions (Send Consumption Information, Set App Account Token, Extend a Subscription Renewal Date): check the ownership type first.
- `AppTransaction.storeType` tells you where the app came from; don't use it to decide access.
- **Several transactions per period for the purchaser.** After seat additions the group purchaser has several transactions in the same period: keep them entitled until every one is revoked or expired.
- **A seat refund doesn't revoke the purchaser's transaction**; it is reported in `multiSeatInfo.revokedSeatQuantity`.
- **`transaction.price` is the average price per seat.** Sum the price tiers for what was actually paid.
- **Refund request APIs return an error for group subscriptions.**
- **Ask to Buy on invited members.** If a parent or guardian answers Don't Allow, you must revoke that member's access (with developer-hosted invitations, your server must act on it).
- Invited members don't accrue paid time and aren't eligible for win-back offers. With Apple-hosted invitations, members need an Apple Account in the purchaser's storefront.

See Apple's "Managing the life cycle of multiseat subscriptions" for seat changes, plan changes, cancellations and billing issues.

## Selling seats (27.3)

- `product.supportsMultiSeatPurchase` tells you whether the subscription allows it.
- Seat pricing comes from `pricingTerms` whose `pricingModel` is `.seatBased(_)` (see `pricing-terms-27-3.md`). Seat-based terms always use the `.upFront` billing plan.
- Buy with `.seats(total)`: the **total** number of seats after the purchase, not the number to add. Combine with other options such as `.appAccountToken(_:)`.
- Errors (27.3): `Product.PurchaseError.multiSeatPurchaseDisabled`, `.seatReductionNotAllowed` (only the group purchaser reduces seats, in subscription settings).
- No API computes the group total: sum tier by tier (seats fill the first tier first) and format with `product.priceFormatStyle`.
- Offers: group purchases support intro, promotional and win-back offers, **not offer codes**. Volume purchases support no offers.

## Invitations (Group Purchases)

Chosen per app in App Store Connect; existing groups keep their model, so read `multiSeatInfo.invitationManagement` from the purchaser's transaction.

- **Apple-hosted**: the system shows the invitation sheet after purchase (suppress with `.multiSeatInvitationSheetSuppressed(true)` and present it later with `.multiSeatInvitationSheet(isPresented:subscriptionGroupID:onCompletion:)` in SwiftUI, or `AppStore.presentMultiSeatInvitationSheet(from:originalTransactionID:)` in UIKit and AppKit, 27.3; the symbol takes `originalTransactionID:` even though Apple's articles write `subscriptionGroupID:`, while the SwiftUI modifier does take `subscriptionGroupID:`). In `SubscriptionStoreView`, `.multiSeatInvitationBehavior(_:)` controls the automatic sheet. Members accept on an Apple device and get their own transaction.
- **Developer-hosted**: you run invitations, must keep the App Store's seat records current with the App Store Server API seat endpoints, and must use the Declared Age Range API to keep the service age-appropriate.

## Group visibility

To show who is in a group, call the App Store Server API (Get Customer Groups, Get Group Members) from your server. For Apple-hosted groups, the purchaser must consent through the data sharing consent sheet (27.3): `.multiSeatDataSharingConsentSheet(isPresented:subscriptionGroupID:onCompletion:)` in SwiftUI, `AppStore.presentMultiSeatDataSharingConsentSheet(from:originalTransactionID:)` in UIKit (`UIViewController`) and AppKit (`NSWindow`). Check `Product.SubscriptionInfo.multiSeatDataSharingConsentEligibility(originalTransactionID:)` before every presentation (presenting without a fresh check throws `StoreKitError.unsupported`), and don't ask again after `.ineligible(.alreadyConsented)`. Group membership never determines access.

See Apple's "Supporting multiseat purchases in your app", "Managing the life cycle of multiseat subscriptions" and "Testing multiseat subscriptions".
