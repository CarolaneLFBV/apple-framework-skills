# Server side

**SDK Version:** all. App Store Server API and App Store Server Notifications V2 are server services.

An app without accounts or server content can rely on on-device StoreKit only. Use a server when content or features live on the server, when access must follow an account across platforms, or for fraud and analytics.

## From the app to the server

- Send `verificationResult.jwsRepresentation` (the signed transaction) to the server after a purchase, and `AppTransaction`'s JWS for the app itself. Don't send your own decoded fields: the server must verify the signature.
- **Verify on the server** with the App Store Server Library (`SignedDataVerifier`, with Apple's root certificates). It also checks the bundle ID and environment.
- Link purchases to accounts with `appAccountToken` (set at purchase time) and/or `appTransactionID` (sent from the app).

## Staying current

- **App Store Server Notifications V2**: configure the production and sandbox URLs in App Store Connect. Notifications cover renewals, failures, grace period, refunds, revocations, offer redemptions, price increases and more. Verify every notification's signature, and make handlers idempotent (notifications can repeat and arrive out of order; use `signedDate`).
- **App Store Server API**: query a customer's transaction history, subscription statuses, and refund history; look up an order ID from a customer's receipt email; send consumption information for refund decisions.
- Notifications can be missed: reconcile with the Server API (for example, Get All Subscription Statuses) rather than trusting notifications alone.

## Rules

- **Never trust the client's word.** The server grants server-side access only from verified JWS.
- **Accept sandbox transactions from production builds.** App Review tests the release build against the sandbox: a server that rejects sandbox JWS fails the review purchase and gets the app rejected. Verify with the verifier for the JWS's `environment` (production, falling back to sandbox), keep sandbox transactions out of revenue and analytics, and reject `.xcode` (locally signed) transactions on the server.
- **Don't use the deprecated `verifyReceipt` endpoint** for new work.
- **Keys:** the In-App Purchase key (for offer signatures and the Server API) stays on the server.
