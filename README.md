# Apple Framework Skills

Agent Skills for Apple frameworks, written in the same shape as the skills Apple ships with Xcode 27: a short `SKILL.md` that routes the agent, and focused reference files that teach the non-obvious traps.

They work with any agent that supports the [Agent Skills](https://agentskills.io) format: Claude Code, the coding agent in Xcode, Codex, Cursor and others.

> These skills are community-written. They are not made or endorsed by Apple. They are grounded in Apple's public documentation as of December 2026 (Xcode 27.2).

## Skills

| Skill | Covers |
| --- | --- |
| [`foundation-models-specialist`](skills/foundation-models-specialist) | Foundation Models best practices that do not depend on the OS version: availability, sessions and prompts, guided generation, errors, context window, tool calling, streaming, safety, locales, testing and model updates (iOS/macOS/visionOS 26+) |
| [`foundation-models-whats-new-27`](skills/foundation-models-whats-new-27) | What changed in the 2026 releases: new error types, Private Cloud Compute, the `LanguageModel` protocol and capabilities, `ContextOptions` and reasoning, image prompts, dynamic profiles, model and platform changes |
| [`swiftdata-specialist`](skills/swiftdata-specialist) | SwiftData best practices (iOS 17+): models, containers and contexts, queries and predicates, concurrency, migrations, CloudKit sync, persistent history, inheritance, testing and previews |
| [`swiftdata-whats-new-27`](skills/swiftdata-whats-new-27) | SwiftData in the 2026 releases: sectioned queries, `@Attribute(.codable)`, `ResultsObserver`, `HistoryObserver` |
| [`core-data-specialist`](skills/core-data-specialist) | Core Data best practices: stack and contexts, concurrency, fetching, batch operations, persistent history, migrations (including staged migration), CloudKit mirroring, model and attributes, testing and debugging. Core Data had no API changes in the 2026 releases, so it has no whats-new skill. |
| [`cloudkit-specialist`](skills/cloudkit-specialist) | CloudKit best practices: choosing between CKSyncEngine, NSPersistentCloudKitContainer and SwiftData sync, CKSyncEngine, records and zones, change tokens, errors and conflict resolution, subscriptions, sharing (including iOS 26 access requests), accounts and encryption, development vs production environments. CloudKit had no API changes in the 2026 releases, so it has no whats-new skill. |
| [`storekit-specialist`](skills/storekit-specialist) | StoreKit 2 best practices: transactions and entitlements, purchasing, subscriptions and billing plans, products and paywalls, StoreKit views, offers and offer codes, restoring purchases and AppTransaction, server-side verification, testing, errors. |
| [`storekit-whats-new-27`](skills/storekit-whats-new-27) | StoreKit changes in the 27 and 27.3 SDKs: offer code redemption rework, multiseat subscriptions (Group Purchases, Volume Purchasing), pricing models, subscription Bundles and Suites, AppTransaction.storeType, new error cases. |
| [`widgetkit-specialist`](skills/widgetkit-specialist) | WidgetKit best practices: timelines and reload budget, data sharing with the app, static and App Intent configuration, families and layout, tinted and clear rendering modes, interactivity, controls, Smart Stack relevance and push updates, visionOS, testing and debugging. WidgetKit changed little in the 27 SDKs (covered inside the skill), so it has no whats-new skill. |
| [`activitykit-specialist`](skills/activitykit-specialist) | Live Activities best practices: lifecycle and limits, attributes and content (4 KB, push decoding), Dynamic Island, Lock Screen, StandBy, Apple Watch and CarPlay presentations, ActivityKit push notifications (tokens, push-to-start, channels), interactivity and deep links, testing. The 27 changes (reduced-width Dynamic Island, Mac apps on macOS 27.3) are covered inside the skill. |

Each framework has a specialist skill and, when the latest SDK changed it, a whats-new skill. The two point to each other: the specialist handles version-independent questions, the whats-new skill handles the latest SDK's APIs and migrations. Next year, `<framework>-whats-new-28` can be added without touching the specialist.

### Already covered by Apple

Xcode 27 ships official skills for SwiftUI, App Intents, document-based SwiftUI apps, accessibility (VoiceOver, Dynamic Type, contrast), String Catalog translation, Swift Testing migration, `xctrace`, app resizability, Xcode security settings and C bounds safety. This repository does not duplicate them. Export them from Xcode with `xcrun agent skills export --output-dir <folder>`, or as a Claude plugin with `xcrun agent plugin path --plugin-format claude`.

## Install

Copy the skill folders into your agent's skills directory.

**Claude Code, for all projects:**

```sh
git clone https://github.com/CarolaneLFBV/apple-framework-skills.git
cp -R apple-framework-skills/skills/* ~/.claude/skills/
```

**Claude Code, for one project:** copy them into `<project>/.claude/skills/` instead.

**Other agents:** copy the folders wherever your agent discovers skills (for example `~/.agents/skills/`).

## Structure

```
skills/
  <skill-name>/
    SKILL.md          # name, description (the trigger), guardrails, list of references
    references/       # one topic per file, loaded only when the topic is in play
```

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
