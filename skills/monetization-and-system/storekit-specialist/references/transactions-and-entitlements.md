# Transactions and entitlements

**SDK Version:** iOS 15, macOS 12, tvOS 15, watchOS 8, visionOS 1. `Transaction.currentEntitlements(for:)`: iOS 18.4. `Transaction.unfinished`: iOS 15.

A `Transaction` represents a purchase or a renewal. The App Store signs it (JWS) and StoreKit verifies it on device, returning a `VerificationResult<Transaction>`.

## Listen from launch

Start a task that iterates `Transaction.updates` **as early as possible at launch** and keep it for the app's lifetime. It delivers purchases made on other devices, renewals, Ask to Buy approvals, refunds and revocations, offer code redemptions in the App Store, and purchases that completed while the app was not running. Without it, those purchases are never finished and access is wrong until the next launch.

```swift
import StoreKit

@MainActor
@Observable
final class Store {
    private(set) var purchasedProductIDs: Set<Product.ID> = []
    @ObservationIgnored private var updatesTask: Task<Void, Never>?

    /// Call once, at launch (for example from the App's init or the app delegate).
    func start() {
        guard updatesTask == nil else { return }
        updatesTask = Task { [weak self] in
            for await result in Transaction.updates {
                await self?.handle(result)
            }
        }
        Task { await refreshEntitlements() }
    }

    func handle(_ result: VerificationResult<Transaction>) async {
        guard case .verified(let transaction) = result else {
            return   // Unverified: don't grant access. Don't finish it either.
        }
        if transaction.productType == .consumable {
            // Consumables never appear in currentEntitlements: credit them here,
            // idempotently (keyed by transaction.id) and durably, before finishing.
            guard transaction.revocationDate == nil else {
                // Refunded: this is where to claw back a credited balance (see revocationPercentage).
                await transaction.finish()
                return
            }
            await credit(transaction)        // your code: no-op if transaction.id was already credited
        } else {
            await refreshEntitlements()      // non-consumables and subscriptions
        }
        await transaction.finish()           // only after delivery
    }

    func refreshEntitlements() async {
        var ids: Set<Product.ID> = []
        // currentEntitlements already excludes expired subscriptions and keeps those in
        // billing grace period (whose expirationDate is in the past): don't filter by date.
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result,
                  transaction.revocationDate == nil,
                  !transaction.isUpgraded else { continue }
            if transaction.productType == .nonRenewable {
                // currentEntitlements keeps non-renewing subscriptions forever: apply your own end date.
                guard accessEndDate(for: transaction) > .now else { continue }
            }
            ids.insert(transaction.productID)
        }
        purchasedProductIDs = ids
    }

    private func credit(_ transaction: Transaction) async { /* persist the balance */ }
    private func accessEndDate(for transaction: Transaction) -> Date { /* purchaseDate + your duration */ .distantPast }
}
```

## Rules

- **Verify, then deliver, then finish.** Only `.verified` transactions grant access. Call `finish()` after the content or service is delivered (for consumables: after the balance is credited and persisted). An unfinished transaction is delivered again on every launch through `Transaction.updates` and `Transaction.unfinished`.
- **Process `Transaction.unfinished` at launch** if delivery could have been interrupted (consumables, server-side delivery), in addition to the listener: `Transaction.updates` emits unfinished transactions only once, at launch, so `unfinished` is the retry path.
- **`currentEntitlements` is the source of truth** for non-consumables, active subscriptions and non-renewing subscriptions. It does not include consumables or finished-and-consumed items. Recompute access from it at launch, after every transaction update, and when returning to the foreground; don't keep an independent "purchased" flag that can drift.
- **Check revocation; let `currentEntitlements` handle expiration.** A refunded or revoked transaction has a `revocationDate` (and a `revocationType` from iOS 26.4). `currentEntitlements` already omits refunded and revoked products; `revocationType` and `revocationPercentage` matter for server-side records and for clawing back consumable balances. `currentEntitlements` drops expired auto-renewable subscriptions but keeps those in billing grace period, whose `expirationDate` is already past: **never filter entitlements by `expirationDate` yourself**. For non-renewing subscriptions, the app computes the end of access itself from `purchaseDate`.
- **Consumables are delivered by the listener too.** Ask to Buy approvals, SCA completions and redelivered unfinished consumables arrive through `Transaction.updates`. Credit them there (idempotently, keyed by `transaction.id`) before `finish()`.
- **Upgrades.** When a customer upgrades within a subscription group, the old transaction is marked `isUpgraded == true`: ignore it, the new one grants access.
- **Family Sharing.** Shared purchases arrive with `ownershipType == .familyShared`. Grant access the same way; they can be revoked when the person leaves the family.
- **Persist a cache, not the truth.** It is fine to cache the entitlement set (for example in the app group for widgets) so the UI is correct offline at launch, but always recompute it from StoreKit.
- **Unverified transactions:** don't grant access and don't finish them. Log `VerificationResult.VerificationError` for diagnosis. They are rare (jailbroken devices, tampering, clock problems).
- **Per product:** filter `Transaction.currentEntitlements` by `productID` (all versions), or use `product.currentEntitlements` (an instance property on `Product`, iOS 18.4+, returning a sequence because Advanced Commerce products can have several entitlements). Don't use `Transaction.currentEntitlement(for:)` or `Transaction.currentEntitlements(for:)`: Apple's docs list both as deprecated.
- **Don't call `AppStore.sync()` to check entitlements.** StoreKit keeps transactions up to date by itself; `sync()` is for an explicit Restore Purchases button (see `restoring-and-app-transaction.md`).

## Where entitlement state lives

Keep one store object that owns the listener and publishes the entitlement set (an `@Observable` on the main actor works well). App extensions (widgets, App Intents) can read `Transaction.currentEntitlements` themselves, or a cache the app writes to the shared app group.
