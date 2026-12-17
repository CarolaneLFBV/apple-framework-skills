# Apple Framework Skills

Agent Skills for Apple frameworks, written in the same shape as the skills Apple ships with Xcode 27: a short `SKILL.md` that routes the agent, and focused reference files that teach the non-obvious traps.

They work with any agent that supports the [Agent Skills](https://agentskills.io) format: Claude Code, the coding agent in Xcode, Codex, Cursor and others.

> These skills are community-written. They are not made or endorsed by Apple. They are grounded in Apple's public documentation as of December 2026 (Xcode 27.2).

## Skills

### AI

| Skill | Covers |
| --- | --- |
| [`foundation-models-specialist`](skills/ai/foundation-models-specialist) | Foundation Models best practices that do not depend on the OS version: availability, sessions and prompts, guided generation, errors, context window, tool calling, streaming, safety, locales, testing and model updates (iOS/macOS/visionOS 26+) |
| [`foundation-models-whats-new-27`](skills/ai/foundation-models-whats-new-27) | What changed in the 2026 releases: new error types, Private Cloud Compute, the `LanguageModel` protocol and capabilities, `ContextOptions` and reasoning, image prompts, dynamic profiles, model and platform changes |

### Data and sync

| Skill | Covers |
| --- | --- |
| [`swiftdata-specialist`](skills/data-and-sync/swiftdata-specialist) | SwiftData best practices (iOS 17+): models, containers and contexts, queries and predicates, concurrency, migrations, CloudKit sync, persistent history, inheritance, testing and previews |
| [`swiftdata-whats-new-27`](skills/data-and-sync/swiftdata-whats-new-27) | SwiftData in the 2026 releases: sectioned queries, `@Attribute(.codable)`, `ResultsObserver`, `HistoryObserver` |
| [`core-data-specialist`](skills/data-and-sync/core-data-specialist) | Core Data best practices: stack and contexts, concurrency, fetching, batch operations, persistent history, migrations (including staged migration), CloudKit mirroring, model and attributes, testing and debugging. Core Data had no API changes in the 2026 releases, so it has no whats-new skill. |
| [`cloudkit-specialist`](skills/data-and-sync/cloudkit-specialist) | CloudKit best practices: choosing between CKSyncEngine, NSPersistentCloudKitContainer and SwiftData sync, CKSyncEngine, records and zones, change tokens, errors and conflict resolution, subscriptions, sharing (including iOS 26 access requests), accounts and encryption, development vs production environments. CloudKit had no API changes in the 2026 releases, so it has no whats-new skill. |

### Monetization and system

| Skill | Covers |
| --- | --- |
| [`storekit-specialist`](skills/monetization-and-system/storekit-specialist) | StoreKit 2 best practices: transactions and entitlements, purchasing, subscriptions and billing plans, products and paywalls, StoreKit views, offers and offer codes, restoring purchases and AppTransaction, server-side verification, testing, errors. |
| [`storekit-whats-new-27`](skills/monetization-and-system/storekit-whats-new-27) | StoreKit changes in the 27 and 27.3 SDKs: offer code redemption rework, multiseat subscriptions (Group Purchases, Volume Purchasing), pricing models, subscription Bundles and Suites, AppTransaction.storeType, new error cases. |
| [`widgetkit-specialist`](skills/monetization-and-system/widgetkit-specialist) | WidgetKit best practices: timelines and reload budget, data sharing with the app, static and App Intent configuration, families and layout, tinted and clear rendering modes, interactivity, controls, Smart Stack relevance and push updates, visionOS, testing and debugging. WidgetKit changed little in the 27 SDKs (covered inside the skill), so it has no whats-new skill. |
| [`activitykit-specialist`](skills/monetization-and-system/activitykit-specialist) | Live Activities best practices: lifecycle and limits, attributes and content (4 KB, push decoding), Dynamic Island, Lock Screen, StandBy, Apple Watch and CarPlay presentations, ActivityKit push notifications (tokens, push-to-start, channels), interactivity and deep links, testing. The 27 changes (reduced-width Dynamic Island, Mac apps on macOS 27.3) are covered inside the skill. |
| [`usernotifications-specialist`](skills/monetization-and-system/usernotifications-specialist) | Notifications best practices: delegate, taps and actions, authorization (provisional, critical, time-sensitive), remote notifications and APNs provider servers, local notifications and triggers, service extensions (attachments, communication notifications), interruption levels and grouping, testing. The 27 changes (`appEntityIdentifiers`) are covered inside the skill. |
| [`backgroundtasks-specialist`](skills/monetization-and-system/backgroundtasks-specialist) | Background execution best practices: choosing between app refresh, processing, continued processing (iOS 26), background URLSession, silent pushes and `beginBackgroundTask`; registration, isolation and scheduling, expiration and completion, continued processing progress and GPU, testing with the debugger. The 27 changes (`submitTaskRequest` replacing the deprecated `submit`, SwiftUI `processingTask`) are covered inside the skill. |

### Sensors and media

| Skill | Covers |
| --- | --- |
| [`healthkit-specialist`](skills/sensors-and-media/healthkit-specialist) | HealthKit best practices: authorization and read privacy, queries and statistics (no double counting), units, writing with sync identifiers, workouts on Apple Watch and iPhone (iOS 26), observer queries and background delivery, Guest User, testing. |
| [`healthkit-whats-new-27`](skills/sensors-and-media/healthkit-whats-new-27) | HealthKit in the 27 SDKs: limited history authorization (30 days) and `earliestAuthorizedSampleDate(for:)`, the research entitlement, heart rate and cycling power workout zones, menopausal state and bleeding after menopause types. |
| [`core-location-specialist`](skills/sensors-and-media/core-location-specialist) | Core Location best practices: When In Use and Always (iOS 18 service sessions), accuracy and temporary precise location, live updates and diagnostics, background updates and relaunch, `CLMonitor` geofences, `CLLocationManager` in Swift 6, battery, testing. The 27 changes (`.maritime`, `headingBody`, `CLPlacemark` and `headingOrientation` deprecations) are covered inside the skill. |
| [`mapkit-specialist`](skills/sensors-and-media/mapkit-specialist) | MapKit best practices: SwiftUI `Map` (camera, markers, annotations, overlays, selection), `MKMapView` in UIKit and AppKit, search and type-ahead, geocoding with `MKGeocodingRequest` and `MKReverseGeocodingRequest` (26), map item identifiers and place cards, GeoToolbox `PlaceDescriptor`, directions and Look Around, Swift 6 concurrency, rate limits. No MapKit changes were found in the 27 SDKs. |
| [`avfoundation-specialist`](skills/sensors-and-media/avfoundation-specialist) | AVFoundation best practices: camera capture (session isolation, rotation, deferred start, responsive and high-resolution photos, movie recording, frame processing), playback with `AVPlayer` and AVKit, audio sessions and interruptions, async asset loading, export and video composition, Swift 6 isolation. The 27 changes (Pro Video Storage, resumable export, focus tracking, async audio session activation) are covered inside the skill. |
| [`vision-specialist`](skills/sensors-and-media/vision-specialist) | Vision best practices: the Swift API (iOS 18) vs `VN*`, requests and handlers, normalized coordinates and conversion, text, barcodes and documents (26), faces, poses and segmentation, Core ML, live camera frames, tracking and `VideoProcessor`, testing. |
| [`vision-whats-new-27`](skills/sensors-and-media/vision-whats-new-27) | Vision in the 27 SDKs: iterative segmentation from a tap, box or scribble, downloadable models, `OCRTool` and `BarcodeReaderTool` for Foundation Models, watchOS 27, `CVReadOnlyPixelBuffer` masks. |
| [`photokit-specialist`](skills/sensors-and-media/photokit-specialist) | Photos and PhotosUI: picker first, add-only and limited access, fetching and thumbnails, change observation, saving and content editing, ratings and captions (27), background resource upload extensions, Swift 6 isolation. |

### UI

| Skill | Covers |
| --- | --- |
| [`uikit-specialist`](skills/ui/uikit-specialist) | UIKit best practices: scene life cycle, view controllers and containment, collection views with compositional layout and diffable data sources, Auto Layout and traits, Observation (`updateProperties()`), Liquid Glass, SwiftUI interop, Swift 6 isolation, testing. |
| [`uikit-whats-new-27`](skills/ui/uikit-whats-new-27) | UIKit in the 27 SDKs: required scenes and launch screen, Liquid Glass opt-out removed, `canOpenURL` limits, external display scene accessories, orientation per scene, behavior changes, new APIs, iPhone Duo (27.1) arrangements, reserved regions and vertical bars. |
| [`realitykit-specialist`](skills/ui/realitykit-specialist) | RealityKit best practices: `RealityView` and loading, the entity component system, physics, input and anchoring, materials, lighting, animation and audio, per-platform availability, performance and testing. |
| [`realitykit-whats-new-27`](skills/ui/realitykit-whats-new-27) | RealityKit in the 27 SDKs: cloth simulation, navigation meshes and pathfinding, Gaussian splats, level of detail, soft shadows, projective textures, physical space lighting, reverb meshes, thermal adaptation. |
| [`appkit-specialist`](skills/ui/appkit-specialist) | AppKit best practices: app, windows, restoration and documents (Swift 6 isolation of `NSDocument`), menus and the responder chain, tables and collections, layout and Observation, Liquid Glass, SwiftUI interop, sandbox and files, testing. |
| [`appkit-whats-new-27`](skills/ui/appkit-whats-new-27) | AppKit in the macOS 27 SDK: the move to gesture recognizers (TN3212), Sidecar touch and mouse emulation, `NSControl.Events`, `NSRefreshController`, `NSTextSelectionManager`, roles, menu image visibility and other behavior changes. |
| [`swift-charts-specialist`](skills/ui/swift-charts-specialist) | Swift Charts: marks and data, axes, scales and legends, selection and scrolling, vectorized and function plots, 3D charts, accessibility, honest charts, iOS 27 notes (TN3211). |

### Security and identity

| Skill | Covers |
| --- | --- |
| [`authentication-services-specialist`](skills/security-and-identity/authentication-services-specialist) | AuthenticationServices: passkeys (including the account creation API), Sign in with Apple, Password AutoFill, `ASWebAuthenticationSession` OAuth, credential providers, password manager sync (26.2), 27 changes. |
| [`keychain-cryptokit-specialist`](skills/security-and-identity/keychain-cryptokit-specialist) | Keychain Services, CryptoKit and LocalAuthentication: keychain queries and accessibility, macOS data protection keychain, biometric access control, encryption, key agreement, Secure Enclave keys, quantum-secure ML-KEM/ML-DSA/X-Wing (26), one-time ML-KEM keys (27). |

Each framework has a specialist skill and, when the latest SDK changed it, a whats-new skill. The two point to each other: the specialist handles version-independent questions, the whats-new skill handles the latest SDK's APIs and migrations. Next year, `<framework>-whats-new-28` can be added without touching the specialist.

### Already covered by Apple

Xcode 27 ships official skills for SwiftUI, App Intents, document-based SwiftUI apps, accessibility (VoiceOver, Dynamic Type, contrast), String Catalog translation, Swift Testing migration, `xctrace`, app resizability, Xcode security settings and C bounds safety. This repository does not duplicate them. Export them from Xcode with `xcrun agent skills export --output-dir <folder>`, or as a Claude plugin with `xcrun agent plugin path --plugin-format claude`.


## Evals

[`evals/`](evals) checks that a skill changes what an agent writes: the same tasks run with and without the skills, and each result is built with Xcode 27 and checked for known pitfalls. On the AppKit 27 suite, agents passed 24/24 runs with the skills and 9/24 without ([results](evals/appkit-whats-new-27/results-2026-12-16.md)).

## Install

**Xcode 27:** open Settings > Intelligence > Plug-ins, click Add Plug-in, choose Add from URL, and enter `https://github.com/CarolaneLFBV/apple-framework-skills`. The skills reach the agents you run in Xcode (Claude Agent, Codex), not Xcode's built-in chat.

**Claude Code, as a plugin:**

```sh
/plugin install apple-framework-skills --marketplace CarolaneLFBV/apple-framework-skills
```

### Manual install

Skills are grouped by section in this repository (`skills/<section>/<skill>`), but agents expect each skill directly in their skills directory, with no section folder. Copy the skill folders, not the section folders.

**Claude Code, for all projects:**

```sh
git clone https://github.com/CarolaneLFBV/apple-framework-skills.git
mkdir -p ~/.claude/skills
cp -R apple-framework-skills/skills/*/* ~/.claude/skills/
```

**Claude Code, for one project:** copy them into `<project>/.claude/skills/` instead.

**Only one section**, for example data and sync:

```sh
cp -R apple-framework-skills/skills/data-and-sync/* ~/.claude/skills/
```

**Other agents:** copy the skill folders (`skills/*/*`) wherever your agent discovers skills (for example `~/.agents/skills/`).

## Structure

```
skills/
  <section>/          # ai, data-and-sync, monetization-and-system, ...
    <skill-name>/
      SKILL.md        # name, description (the trigger), guardrails, list of references
      references/     # one topic per file, loaded only when the topic is in play
```

Skill names are unique across sections, so the skills can be installed side by side in one folder.

Each reference states the SDK version it applies to and how to gate newer APIs with `#available` when the deployment target is older.

## Contributing

Issues and pull requests are welcome, especially:

- a symbol that does not exist or has the wrong availability (link the Apple documentation page);
- a trap you hit in a real project that the references do not cover;
- a request that should have triggered a skill but did not (paste the request).

Every API in a reference must be documented by Apple. Code samples are illustrative: confirm them against your SDK.

## License

Apache License 2.0. See [LICENSE](LICENSE) and [NOTICE](NOTICE).

Copyright 2026 Carolane Lefebvre. If you redistribute these skills, modified or not, keep the license and the NOTICE file, and mark the files you changed.
