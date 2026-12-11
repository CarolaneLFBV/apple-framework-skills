# Offer code redemption

**SDK Version:** iOS 27, iPadOS 27, macOS 27, visionOS 27, Mac Catalyst 27. Not on tvOS or watchOS.

Offer code redemption now behaves like a purchase: the API returns the resulting transaction (or an error) and takes a set of `RedeemOption` values.

| Before (deprecated in 27) | iOS 27+ |
| --- | --- |
| `View.offerCodeRedemption(isPresented:onCompletion:)` (completion receives `Result<Void, Error>`) | `View.offerCodeRedemption(options:isPresented:onCompletion:)` (completion receives `Result<VerificationResult<Transaction>, any Error>`) |
| `AppStore.presentOfferCodeRedeemSheet(in: UIWindowScene)` | `AppStore.presentOfferCodeRedeemSheet(from: UIViewController, options: Set<RedeemOption>) async throws -> VerificationResult<Transaction>` |
| `AppStore.presentOfferCodeRedeemSheet(from: NSViewController)` | `AppStore.presentOfferCodeRedeemSheet(from: NSWindow, options: Set<RedeemOption>) async throws -> VerificationResult<Transaction>` |

`RedeemOption` is `Sendable` and `Hashable`; the 27.2 documentation lists no public options yet. Pass an empty set (`[]`).

The modifiers don't exist on tvOS or watchOS, so in a multiplatform target wrap the whole modifier type **and** its use sites in `#if os(iOS) || os(macOS) || os(visionOS)`. In the UIKit and AppKit methods, `options` defaults to `[]`.

```swift
#if os(iOS) || os(macOS) || os(visionOS)
@State private var isRedeeming = false

Button("Redeem a code") { isRedeeming = true }
    .modifier(RedeemSheet(isPresented: $isRedeeming, store: store))

struct RedeemSheet: ViewModifier {
    @Binding var isPresented: Bool
    let store: Store

    func body(content: Content) -> some View {
        if #available(iOS 27.0, macOS 27.0, visionOS 27.0, *) {
            content.offerCodeRedemption(options: [], isPresented: $isPresented) { result in
                switch result {
                case .success(let verification):
                    // Offer codes exist for every product type, consumables included: use the same
                    // handler as the Transaction.updates listener (storekit-specialist,
                    // transactions-and-entitlements.md). It ignores unverified results, credits
                    // consumables idempotently or refreshes entitlements, then finishes.
                    Task { await store.handle(verification) }
                case .failure(let error):
                    // Cancellation likely arrives here too (StoreKitError.userCancelled): show nothing for it.
                    store.log(error)             // see storekit-specialist errors.md
                }
            }
        } else if #available(iOS 16.0, macOS 15.0, visionOS 1.0, *) {
            content.offerCodeRedemption(isPresented: $isPresented) { _ in
                // Before 27, the transaction arrives only through Transaction.updates.
            }
        } else {
            content                              // iOS 15, macOS 14: no StoreKit 2 sheet (the deprecated
                                                 // SKPaymentQueue.presentCodeRedemptionSheet() exists on iOS 14+)
        }
    }
}
#endif
```

## Rules

- **Keep the `Transaction.updates` listener.** Codes are also redeemed in the App Store app, outside your sheet, and those transactions only arrive through the listener. Make delivery idempotent: the same transaction can come from the completion and from `Transaction.updates`.
- **Handle `.unverified`** like any purchase: no access, no finish.
- **Still use the system sheet only.** Never build a custom code field.
- **Group purchases can't use offer codes** (see `multiseat-subscriptions.md`).
- **Local testing**: Xcode 27 supports local offer code redemption testing in StoreKit configuration files for all applicable product types.
- A release-notes fix in 27 resolved the redemption, refund and manage-subscriptions sheets failing to present in TestFlight: if they fail in TestFlight on 27 betas, test on the release.
