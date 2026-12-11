# Errors

**SDK Version:** iOS 15. Some cases are newer: check availability in the SDK (see the storekit-whats-new-27 skill for 27 additions).

## StoreKitError

| Case | Meaning | Show |
| --- | --- | --- |
| `.userCancelled` | The person dismissed a system sheet (sign-in, sync) | Nothing |
| `.networkError(URLError)` | No connection | "Check your connection" with retry |
| `.notAvailableInStorefront` | Not available in this country or region | Explain, hide the option |
| `.notEntitled` | The app lacks an entitlement for the API | A bug: fix the configuration |
| `.unsupported` (iOS 18.4) | The operation doesn't support this product or context | A bug or wrong platform: log it |
| `.systemError(_)`, `.unknown` | Something else | Generic message, retry later |

## Product.PurchaseError

| Case | Meaning |
| --- | --- |
| `.productUnavailable` | The product can't be bought now (removed, not approved, storefront) |
| `.purchaseNotAllowed` | Purchases are restricted for this person (Screen Time, MDM) |
| `.invalidQuantity` | Quantity out of range (consumables, non-renewing subscriptions) |
| `.invalidOfferIdentifier`, `.invalidOfferPrice`, `.invalidOfferSignature`, `.missingOfferParameters` | Promotional offer problems (see `offers.md`) |
| `.ineligibleForOffer` | The person can't get this offer |
| `.paymentMethodBindingConfigurationRequired` (iOS 26.5) | The person must add a payment method first: run the `PaymentMethodBinding` flow (eligible apps with the server entitlement), not a generic error |

A cancelled purchase is **not** an error: it is `PurchaseResult.userCancelled`.

## Refund requests

`transaction.beginRefundRequest(in: scene)` (and `.refundRequestSheet(for:isPresented:onDismiss:)` in SwiftUI) presents the App Store refund sheet. It returns `.success` (request submitted, not approved) or `.userCancelled`, and throws `Transaction.RefundRequestError` (`.duplicateRequest`, `.failed`). The outcome arrives later as a revocation through `Transaction.updates`.

## Rules

- **Switch on known cases with a `default`**: new cases are added in new SDKs.
- **Never show raw error descriptions** as the only message; map them to clear, actionable text.
- **Log the error with the product ID** for diagnosis.
