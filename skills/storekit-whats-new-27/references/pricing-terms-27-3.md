# Pricing terms in 27.3

**SDK Version:** `Product.SubscriptionInfo.PricingTerms`, `BillingPlanType`, `pricingTerms`: iOS 26.4. `PricingTerms.pricingModel`, `PricingModel`, `SinglePrice`, `SeatBasedPricing`: iOS 27.3. Deprecated in 27.3: `PricingTerms.billingPrice`, `billingDisplayPrice`, `billingPeriod`, `commitmentInfo`.

From 26.4, a subscription can have several pricing terms (for example a yearly plan billed up front or monthly with a 12-month commitment). In 27.3, the price details move under `pricingModel`, so a pricing term can describe either a single price or seat-based pricing.

```swift
@available(iOS 26.4, macOS 26.4, tvOS 26.4, watchOS 26.4, visionOS 26.4, *)
func priceLabel(for terms: Product.SubscriptionInfo.PricingTerms) -> String {
    if #available(iOS 27.3, macOS 27.3, tvOS 27.3, watchOS 27.3, visionOS 27.3, *) {
        switch terms.pricingModel {
        case .singlePrice(let single):
            return single.billingInfo.displayPrice
        case .seatBased(let seats):
            guard let first = seats.priceTiers.first else { return "" }
            return "\(first.billingInfo.displayPrice) per seat"
        @unknown default:
            return ""
        }
    } else {
        return terms.billingDisplayPrice           // 26.4 – 27.2
    }
}
```

## Rules

- **Include `@unknown default`** when switching over `pricingModel`: Apple says more models may come.
- **Single price**: `SinglePrice.billingInfo` (price per billing event and period) and `SinglePrice.commitmentInfo` (commitment, including the total price).
- **Seat-based**: `SeatBasedPricing.priceTiers`; each tier has `minimumSeats`, an optional `maximumSeats` (the last tier has none) and a `billingInfo` with the **per-seat** price.
- A subscription that allows multiseat purchases has separate terms for individual and group purchases. Pick by `pricingModel`, not by position in the array.
- In `SubscriptionStoreView`, use `SubscriptionPricingModelGroupSet` to show individual and group plans in separate groups, and `preferredSubscriptionPricingTerms(_:)` to choose the terms a store shows.
- Purchase a specific billing plan with `.billingPlanType(_:)`. The iOS 27 release notes (StoreKit) fixed a bug where this option wasn't respected for subscription purchases made with `SKTestSession.buyProduct()`.
