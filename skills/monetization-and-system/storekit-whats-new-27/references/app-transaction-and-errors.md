# AppTransaction, errors and other changes

**SDK Version:** iOS 27, iPadOS 27, macOS 27, tvOS 27, watchOS 27, visionOS 27 unless noted.

## AppTransaction

- `AppTransaction.storeType` (`AppTransaction.StoreType`: `.consumer`, `.education`, `.enterprise`): the store where the app was originally acquired (the App Store, Apple School Manager, Apple Business). It describes the app, **not** a subscription: never use it to decide access. `storeTypeStringRepresentation` is deprecated in favor of `storeType`, but remains what you read before iOS 27.
- `AppTransaction.all` (`AppTransaction.AppTransactions`): all the app transactions for this version of the app. `AppTransaction.shared` remains the one to read for the current app purchase.
- `AppTransaction.revocationDate`: the app purchase was revoked. Back-deployed to iOS 16 (no `#available` needed).

## New error cases

| Case | When |
| --- | --- |
| `StoreKitError.invalidPresentationContext` | StoreKit UI can't be presented from the current context (illustration: a view controller that isn't in a window). Fix the presentation, don't retry blindly |
| `Transaction.RefundRequestError.ineligible` | Undocumented beyond its name; presumably the transaction can't be refunded through the refund request sheet (for example group subscriptions) |
| `Product.PurchaseError.multiSeatPurchaseDisabled`, `.seatReductionNotAllowed` (27.3) | Multiseat purchases (see `multiseat-subscriptions.md`) |

**Use `@unknown default` in switches over these enums**: they are non-frozen and gain cases with new SDKs.

## Advanced Commerce

`Transaction.AdvancedCommerceInfo` and `RenewalInfo.AdvancedCommerceInfo` gain `partnerName` and `partnerId`. Only relevant to apps that use the Advanced Commerce API.

## StoreKit Testing in Xcode 27

Fixes worth knowing when tests behaved oddly on Xcode 26:

- Upgrades made in the Transaction Manager are now reported in `Transaction.updates`.
- `purchaseDate(_:renewalBehavior:)` renewal preference is respected.
- Re-purchasing a refunded non-consumable no longer fails as already owned.
- `SKTestSession.clearTransactions()` resets intro offer eligibility immediately.
- `disableDialogs` is respected for all system dialogs.

Known issues (iOS 27 release notes): changing the storefront or locale with `SKTestSession` doesn't propagate through `Storefront.updates`; failed purchases may show error dialogs even with dialogs disabled.
