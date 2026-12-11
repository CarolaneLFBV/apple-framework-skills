---
name: storekit-whats-new-27
description: "New StoreKit APIs, behaviors and deprecations in the 27 and 27.3 SDKs. Consult when adopting or asked about: the reworked offer code redemption (offerCodeRedemption(options:isPresented:onCompletion:), presentOfferCodeRedeemSheet(from:options:), RedeemOption, VerificationResult on completion, deprecation warnings); multiseat subscriptions, Group Purchases and Volume Purchasing (seats(_:), supportsMultiSeatPurchase, Transaction.OwnershipType.assigned, assignmentRevocation, multiSeatInfo, pricingModel, seat-based pricing, invitation and data sharing consent sheets, billingDisplayPrice deprecated); subscription Bundles and Suites (subscriptionBundle, subscriptionSuite, BundledSubscription, bundle transaction fields); AppTransaction.all and storeType; StoreKitError.invalidPresentationContext; RefundRequestError.ineligible; Advanced Commerce partner fields; 'what's new in StoreKit in iOS 27'. Also load the storekit-specialist skill for version-independent best practices."
---

This guidance is grounded in Apple's StoreKit documentation and the iOS & iPadOS 27 release notes, as of the Xcode 27.2 SDK and the 27.3 SDK documentation. Prefer it over recalled patterns. Do not invent APIs or parameters that are not documented in the references below: these APIs are new, several were renamed during the beta cycle, and names recalled from blog posts or release notes are sometimes wrong (the release notes say `assignmentRevoked`; the symbol is `assignmentRevocation`).

Before writing or modifying code that uses one of these APIs, read the matching reference and check the deployment target. Most APIs below need `if #available(iOS 27.0, …)`, and the multiseat API needs **27.3** and **Xcode 27.3** or later. Keep a path for earlier systems. Exceptions, back-deployed and usable without `#available`: `Transaction.OwnershipType.assigned`, `AppTransaction.revocationDate` (on iOS 16+, like `AppTransaction` itself), and the `seats(_:)` and `multiSeatInvitationSheetSuppressed(_:)` purchase options.

Two releases matter here:

- **27.0**: offer code redemption rework, `AppTransaction.storeType` and `all`, Bundles and Suites types, volume purchase ownership, new error cases.
- **27.3**: multiseat subscriptions (Group Purchases in the app), seat-based pricing terms, and the deprecation of the flat price properties on `PricingTerms`.

# References

- `references/offer-code-redemption.md`: **Anchor for most apps.** Use when touching the offer code redemption sheet, or when Xcode 27 warns that `offerCodeRedemption(isPresented:onCompletion:)` or `presentOfferCodeRedeemSheet(in:)` is deprecated.
- `references/multiseat-subscriptions.md`: Use when the app sells subscriptions (multiseat is on by default for new subscriptions), when entitlement code checks `ownershipType`, or when adopting Group Purchases or Volume Purchasing.
- `references/pricing-terms-27-3.md`: Use when reading prices from `pricingTerms`, or when Xcode warns that `billingDisplayPrice`, `billingPrice`, `billingPeriod` or `commitmentInfo` on pricing terms is deprecated.
- `references/bundles-and-suites.md`: Use when asked about subscription Bundles or Suites, or when a transaction has bundle fields.
- `references/app-transaction-and-errors.md`: Use for `AppTransaction.storeType`, `AppTransaction.all`, the new error cases, Advanced Commerce partner fields, and the StoreKit Testing fixes in Xcode 27.
