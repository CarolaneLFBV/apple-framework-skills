# Private Cloud Compute

**SDK Version:** iOS, iPadOS, macOS, visionOS, watchOS 27.0 and later

If the deployment target is below 27, gate every use with `if #available(iOS 27.0, macOS 27.0, watchOS 27.0, visionOS 27.0, *)` and keep the on-device model as the path for older systems.

`PrivateCloudComputeLanguageModel` runs Apple's server model on Private Cloud Compute (PCC). It conforms to `LanguageModel`, so a session switches to it by changing one argument: `LanguageModelSession(model: PrivateCloudComputeLanguageModel(), instructions: …)`. Instructions, tools, `respond` and `streamResponse` work the same.

| | `SystemLanguageModel` (on-device) | `PrivateCloudComputeLanguageModel` |
| --- | --- | --- |
| Works offline | Yes | No |
| Usage limit | None | Daily quota per person |
| Reasoning | Not supported | `light`, `moderate`, `deep` (see `context-options-and-reasoning.md`) |
| Context size | 4K tokens | 32K tokens |
| Guardrails | Configurable (`Guardrails`) | Apple policy, not configurable |
| Device requirement | Apple Intelligence device | Apple Intelligence device |

## Rules

- **The entitlement is mandatory, and its absence is not visible in `availability`.** Request the managed entitlement `com.apple.developer.private-cloud-compute` from Apple. Without it, `availability` can still report `.available`, and the app crashes with a fatal error on the first prompt. Add the entitlement before writing any PCC code path, and test that path on device.
- **Create one instance and share it.** Use a single `PrivateCloudComputeLanguageModel` across the app so the availability and quota reads happen in one place.
- **Check, in this order: OS, availability, quota.** Quota is the last availability check.
- **Always keep an on-device path.** Network failure, quota exhaustion and service outages are normal states. Retry on the on-device model, with a prompt sized for the 4K window (the 32K prompt will not fit).
- **Cancellation never falls back.** A request cancelled by the person must not start an on-device generation.
- **Show quota state in the UI, not in an alert.** A label or badge near the feature ("Nearing your daily limit") stays visible; an alert is dismissed and forgotten.

## Availability

```swift
let pcc = PrivateCloudComputeLanguageModel()

switch pcc.availability {
case .available:
    break                                   // Still check the quota
case .unavailable(.deviceNotEligible):
    useOnDeviceOnly()                       // Not an Apple Intelligence device
case .unavailable(.systemNotReady):
    useOnDeviceOnly()                       // Shortly after an OS update; resolves on its own
@unknown default:
    useOnDeviceOnly()
}
```

## Quota

`quotaUsage` describes the person's daily allowance:

- `isLimitReached`: `true` once the allowance is used up.
- `status`: `.belowLimit(let info)` with `info.isApproachingLimit`, or `.limitReached`.
- `resetDate`: `Date?`, `nil` when the reset date is unknown or the person is well below the limit.
- `limitIncreaseSuggestion`: when present, `show()` presents the system's options to raise the limit (an iCloud+ upgrade).

```swift
struct PCCQuotaBadge: View {
    let pcc: PrivateCloudComputeLanguageModel

    var body: some View {
        let usage = pcc.quotaUsage
        if usage.isLimitReached {
            Label("Daily limit reached", systemImage: "exclamationmark.circle")
        } else if case .belowLimit(let info) = usage.status, info.isApproachingLimit {
            Label("Nearing your daily limit", systemImage: "gauge.with.dots.needle.67percent")
        }
        if let suggestion = usage.limitIncreaseSuggestion {
            Button("Increase limit") { suggestion.show() }
        }
    }
}
```

## Errors

`PrivateCloudComputeLanguageModel.Error`:

| Case | Meaning | What to do |
| --- | --- | --- |
| `quotaLimitReached` | Daily allowance used up. The payload carries `resetDate` and possibly a `limitIncreaseSuggestion`. | Retry on device; update the quota UI; offer the suggestion |
| `networkFailure` | Network present but PCC unreachable | Retry on device |
| `serviceUnavailable` | Service down | Retry on device |

With no network at all, the failure may also surface as a `URLError`. Fall back on device for it too, except `URLError.cancelled`.

Generic model errors (`LanguageModelError.rateLimited`, `.timeout`, `.contextSizeExceeded`, …) and `LanguageModelSession.Error` can also come from a PCC session (see `error-types.md`). Treat `rateLimited` and `timeout` from PCC as "busy, retry on device". Errors about the content itself (`guardrailViolation`, `refusal`) would fail on device too: do not fall back for those.

```swift
func recap(facts: [String]) async throws -> Recap {
    do {
        let session = LanguageModelSession(model: sharedPCC, instructions: recapInstructions)
        return try await session.respond(to: fullPrompt(facts), generating: Recap.self).content
    } catch let error as PrivateCloudComputeLanguageModel.Error {
        quotaModel.refresh(after: error)
        return try await onDeviceRecap(facts: compactFacts(facts))
    } catch LanguageModelError.rateLimited, LanguageModelError.timeout {
        return try await onDeviceRecap(facts: compactFacts(facts))
    }
    // Any other error, CancellationError included, propagates unchanged.
}
```

After a `quotaLimitReached` error, keep the "limit reached" state in your own model until `resetDate` (or the next day when it is `nil`), rather than relying only on a fresh `quotaUsage` read, so the app does not send PCC requests it already knows will fail.

## Testing

Product › Scheme › Edit Scheme › Run › Options › **Simulated Apple Foundation Models Availability** offers "Approaching Quota Usage Limit" and "Quota Usage Limit Reached". Run the feature in both, and once with no network.
