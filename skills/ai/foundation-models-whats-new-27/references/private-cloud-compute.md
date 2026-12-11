# Private Cloud Compute

**SDK Version:** iOS, iPadOS, macOS, visionOS, watchOS 27.0 and later (not tvOS)

If the deployment target is below 27, gate every use with `if #available(iOS 27.0, macOS 27.0, watchOS 27.0, visionOS 27.0, *)` and keep the on-device model as the path for older systems.

`PrivateCloudComputeLanguageModel` runs Apple's server model on Private Cloud Compute (PCC). It conforms to `LanguageModel`, so a session switches to it by changing one argument: `LanguageModelSession(model: PrivateCloudComputeLanguageModel(), instructions: …)`. Instructions, tools, `respond` and `streamResponse` work the same.

| | `SystemLanguageModel` (on-device) | `PrivateCloudComputeLanguageModel` |
| --- | --- | --- |
| Works offline | Yes | No |
| Usage limit | None | Daily quota per person |
| Reasoning | Not supported | `light`, `moderate`, `deep` (see `context-options-and-reasoning.md`) |
| Context size | 4K or 8K tokens (read `contextSize`) | 32K tokens |
| Guardrails | Configurable (`Guardrails`) | Apple policy, not configurable |
| Device requirement | Apple Intelligence device | Apple Intelligence device |

## Rules

- **Check eligibility before designing the feature.** Access to PCC requires enrollment in the App Store Small Business Program, fewer than 2 million first-time downloads, and the managed entitlement assigned to the account ([Apple](https://developer.apple.com/private-cloud-compute/)). Distribution is through the App Store (TestFlight and ad hoc for testing). An app that loses eligibility has to move to another solution within six months: never make PCC the only path for a core feature.
- **The entitlement is mandatory, and its absence is not visible in `availability`.** Request the managed entitlement `com.apple.developer.private-cloud-compute` from Apple. Without it, `availability` can still report `.available`, and the app crashes with a fatal error on the first prompt. Add the entitlement before writing any PCC code path, and test that path on device.
- **Create one instance and share it.** Use a single `PrivateCloudComputeLanguageModel` across the app so the availability and quota reads happen in one place.
- **Check, in this order: OS, availability, quota.** Quota is the last availability check.
- **Always keep a fallback.** Network failure, quota exhaustion and service outages are normal states. On iOS, iPadOS, macOS and visionOS, retry on the on-device model with a prompt sized from `SystemLanguageModel.default.contextSize` (the 32K prompt will not fit), after checking the on-device model's own `availability` (`modelNotReady` makes the fallback fail too). On watchOS there is no on-device model: the fallback is the non-AI path.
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

With no network at all, the failure has been observed to surface as a `URLError` (not documented): keep a default branch that falls back, except for `URLError.cancelled` and `CancellationError`.

`supportsLocale(_:)` on `PrivateCloudComputeLanguageModel` is `async throws`, unlike the synchronous on-device version.

Generic model errors (`LanguageModelError.rateLimited`, `.timeout`, `.contextSizeExceeded`, …) and `LanguageModelSession.Error` can also come from a PCC session (see `error-types.md`). Treat `rateLimited` and `timeout` from PCC as "busy, retry on device". Errors about the content itself (`guardrailViolation`, `refusal`) would fail on device too: do not fall back for those.

```swift
func recap(facts: [String]) async throws -> Recap {
    guard !pccBlocked.isBlocked(now: .now) else { return try await fallbackRecap(facts) }
    do {
        let session = LanguageModelSession(model: sharedPCC, instructions: recapInstructions)
        return try await session.respond(to: fullPrompt(facts), generating: Recap.self).content
    } catch is CancellationError {
        throw CancellationError()                              // never fall back after cancellation
    } catch let error as PrivateCloudComputeLanguageModel.Error {
        if case .quotaLimitReached(let info) = error { pccBlocked.block(until: info.resetDate) }
        return try await fallbackRecap(facts)
    } catch LanguageModelError.rateLimited(let info) {
        pccBlocked.block(until: info.resetDate)
        return try await fallbackRecap(facts)
    } catch LanguageModelError.timeout {
        return try await fallbackRecap(facts)
    } catch let error as URLError where error.code != .cancelled {
        return try await fallbackRecap(facts)                  // observed with no network; undocumented
    }
    // Content errors (guardrailViolation, refusal, …) propagate: they would fail on device too.
}

func fallbackRecap(_ facts: [String]) async throws -> Recap {
    #if !os(watchOS) && !os(tvOS)
    guard SystemLanguageModel.default.isAvailable else { throw RecapError.unavailable }
    return try await onDeviceRecap(facts: compactFacts(facts))  // prompt sized from contextSize
    #else
    throw RecapError.unavailable                               // no on-device model: non-AI path
    #endif
}
```

After a `quotaLimitReached` or `rateLimited` error, keep the blocked state in your own model until its `resetDate` (or the next day when it is `nil`). Developers have reported `quotaUsage` still reading "below limit" while PCC keeps rejecting requests, sometimes for many hours ([forum thread](https://developer.apple.com/forums/thread/843046)): do not trust a fresh `quotaUsage` read over an error you just received.

## Testing

Test PCC on device: it did not work in Simulator in 27.0. The scheme's quota simulation has also been reported to have no effect on macOS. Product › Scheme › Edit Scheme › Run › Options › **Simulated Apple Foundation Models Availability** offers "Approaching Quota Usage Limit" and "Quota Usage Limit Reached". Run the feature in both, and once with no network.
