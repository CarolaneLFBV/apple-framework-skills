# Offers

**SDK Version:** introductory and promotional offers: iOS 15. Win-back offers: iOS 18. `promotionalOffer(_:compactJWS:)`: back-deployed to iOS 15 when building with SDK 26 or later. `introductoryOfferEligibility(compactJWS:)`: back-deployed to iOS 15 when building with SDK 18.4 or later.

| Offer | Who gets it | How |
| --- | --- | --- |
| Introductory | New subscribers in the group | Applied automatically when eligible |
| Promotional | Anyone you choose (existing or lapsed subscribers) | Purchase option with a signature from your server |
| Win-back | Lapsed subscribers that the App Store selects | Shown by the App Store, or applied with `.winBackOffer(_:)` |
| Offer codes | People who have a code | Redeemed in the App Store, or in the app with the system sheet |

## Introductory offers

- Eligibility is per subscription group: check `isEligibleForIntroOffer` before advertising one.
- To make a customer ineligible (or eligible) for a specific purchase, sign the eligibility on your server and pass `.introductoryOfferEligibility(compactJWS:)`.

## Promotional offers

- **The signature is created on your server** with your In-App Purchase key; never ship the private key in the app.
- Use the compact JWS option when building with SDK 26+: `.promotionalOffer(offerID, compactJWS: jws)` (it returns an array of options; add them to the set). The older `promotionalOffer(offerID:keyID:nonce:signature:timestamp:)` uses the legacy signature format.
- The App Store Server Library (Swift, Java, Python, Node) generates both signatures.
- Errors: `Product.PurchaseError.invalidOfferIdentifier`, `.invalidOfferSignature`, `.invalidOfferPrice`, `.missingOfferParameters`, `.ineligibleForOffer`.

## Win-back offers

- Configure them in App Store Connect; the App Store decides eligibility and can show them on the product page or in Settings.
- In the app, `product.subscription?.winBackOffers` lists every configured win-back offer **regardless of eligibility**. Filter it with `RenewalInfo.eligibleWinBackOfferIDs` (from the group's subscription status) before showing or buying, then purchase with `.winBackOffer(offer)`. Buying an ineligible offer throws `.ineligibleForOffer`. `SubscriptionStoreView` handles eligibility itself.

## Offer codes

- **Redeem only through the system sheet**; never build a custom code field.
  - iOS, macOS, visionOS 27+: `.offerCodeRedemption(options:isPresented:onCompletion:)` in SwiftUI, `AppStore.presentOfferCodeRedeemSheet(from:options:)` in UIKit and AppKit (see the storekit-whats-new-27 skill).
  - Earlier systems (deprecated in 27): `.offerCodeRedemption(isPresented:onCompletion:)` (iOS 16, macOS 15), `AppStore.presentOfferCodeRedeemSheet(in:)` (UIKit), `AppStore.presentOfferCodeRedeemSheet(from: NSViewController)` (macOS 15).
- Before iOS 27, the redeemed transaction arrives only through `Transaction.updates`: grant access there, not in the completion handler.
- Offer codes also exist for non-subscription In-App Purchases (see the storekit-whats-new-27 skill for local testing in Xcode 27).
- These APIs were reworked in iOS 27 (they now return the transaction and take options): see the storekit-whats-new-27 skill.
