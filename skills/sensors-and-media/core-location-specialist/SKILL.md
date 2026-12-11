---
name: core-location-specialist
description: "Best practices for Core Location on iOS, iPadOS, watchOS, macOS, visionOS and tvOS. Consult when writing, reviewing or debugging code that imports CoreLocation, or when an app shows the user's position, tracks a route or workout, sends location-based reminders, geofences, ranges beacons, or loses location in the background. Covers: When In Use vs Always, usage descriptions, precise vs approximate accuracy and temporary full accuracy, CLServiceSession and implicit sessions (iOS 18), CLLocationUpdate.liveUpdates and its configurations and diagnostics, one-shot location, CLBackgroundActivitySession, the Location updates background mode, resuming after relaunch, CLMonitor conditions and events, significant changes and visits, battery, geocoding moving to MapKit (CLGeocoder deprecated in 26, CLPlacemark in 27), Swift 6 concurrency with CLLocationManager, testing; 27: maritime configuration, headingBody."
---

This guidance is grounded in Apple's Core Location documentation (as of the Xcode 27.2 SDK) and production experience. Prefer it over recalled patterns, and do not invent APIs that are not documented in the references below. Check the availability noted in each reference against the deployment target.

Review Core Location code following these references, and use them when writing new code. Only load a reference when its topic is actually in play.

When asked to review a whole codebase, start with `authorization.md`, then whichever of live updates, background or monitoring the app uses. Track a full review as a TODO list.

Code samples in the references are independent: type and variable names differ between files.

# Guardrails

- **Public API only.**
- **Ask for the least**: `LocationButton` (CoreLocationUI; iOS, Mac Catalyst, watchOS) for one-time access (a single confirmation on first use), When In Use before Always, approximate when the feature allows, background updates only when the feature needs them in real time.
- **Prefer the Swift concurrency APIs** (`CLLocationUpdate.liveUpdates`, `CLMonitor`, `CLBackgroundActivitySession` on iOS 17; `CLServiceSession` and diagnostics on iOS 18) for continuous tracking and monitoring; use `CLLocationManager` and its delegate for older targets and the APIs that have no async equivalent (heading, visits, significant changes, beacon ranging, `requestLocation()`).
- **Coarse or one-shot needs** (weather, city-level, "near me"): `liveUpdates` has no accuracy or distance control, so use `CLLocationManager` with `desiredAccuracy = kCLLocationAccuracyKilometer` (or `kCLLocationAccuracyReduced`) and `requestLocation()`.
- **Stop what you start**: every update loop, session and monitor has an owner and an end.
- **Location is personal data**: say why in the usage strings, don't send it to third parties without consent, and declare it in the privacy manifest and App Store privacy details.
- For maps, annotations and geocoding UI, use MapKit (see the mapkit-specialist skill when available).

# References

Ordered by value.

- `references/authorization.md`: **Anchor.** Use for any location feature. Covers usage descriptions, When In Use and Always, accuracy, temporary full accuracy, `CLServiceSession` and implicit sessions, diagnostics, and handling denial.
- `references/live-updates.md`: Use to get the user's position. Covers `liveUpdates` and its configurations, stationary and diagnostic flags, one-shot location, filtering, and stopping.
- `references/background.md`: Use when updates must continue in the background or after relaunch. Covers the background mode, `CLBackgroundActivitySession`, Always, relaunch, significant changes and visits.
- `references/monitoring.md`: Use for geofences and beacons. Covers `CLMonitor`, conditions, events and states, limits, and relaunch.
- `references/location-manager.md`: Use for `CLLocationManager` code (pre-iOS 17 targets, heading, visits, ranging). Covers Swift 6 isolation of the manager and delegate, accuracy settings, and geocoding moving to MapKit.
- `references/changes-in-27.md`: Use for 27 SDK projects. Covers `.maritime`, `headingBody` and `CLBodyIdentifiable`, and the `headingOrientation` and `CLPlacemark` deprecations.
- `references/testing-and-debugging.md`: Use when updates don't arrive. Covers simulated locations, GPX files, diagnostics, and common failures.
