---
name: swiftdata-specialist
description: "Best practices for SwiftData (iOS 17+, macOS 14+). Consult when writing, reviewing or debugging code that imports SwiftData, or when working with: @Model, @Attribute, @Relationship (deleteRule, inverse), @Transient, #Unique, #Index; ModelContainer, ModelConfiguration (groupContainer, cloudKitDatabase), ModelContext, autosave; @Query, FetchDescriptor, #Predicate; @ModelActor, PersistentIdentifier, default MainActor isolation; VersionedSchema, SchemaMigrationPlan, MigrationStage; CloudKit sync constraints; fetchHistory, HistoryDescriptor; model inheritance (iOS 26); in-memory containers for previews and tests; crashes such as 'Class property within Persisted Struct/Enum is not supported' or 'backing data could no longer be found', and data that disappears after adding an App Group. For iOS 27 APIs (@Query sectionBy, SectionedResults, @Attribute(.codable), ResultsObserver, HistoryObserver), also load the swiftdata-whats-new-27 skill."
---

This guidance is grounded in Apple's SwiftData documentation and production experience. Prefer it over recalled patterns, and do not invent APIs, macro parameters or options that are not documented in the references below: SwiftData gained features every year since iOS 17, so check the deployment target before using any API.

Review SwiftData code following these references, and use them when writing new code. Only load a reference when its topic is actually in play: these files teach the non-obvious traps, not how the framework works in general.

Code samples in the references are independent: the same model name (`Note`, `Trip`) has different properties from one file to another. Adapt them to the project's models.

When asked to review a whole codebase, first list the `@Model` types, the places that create containers and contexts, and every `@Query` / `fetch`. Propose reviewing them one area at a time, and track a full review as a TODO list.

# Guardrails

- **Public API only.** Never emit non-public or underscore-prefixed symbols, except the `_<name>` backing storage that the `@Query` macro generates for a property (assigning it in `init`, reading `.sections` on iOS 27).
- **Ground every symbol.** Every macro argument, option and initializer must exist in the SDK the project builds with.
- **Availability.** `#Unique`, `#Index` and history APIs need iOS 18; model inheritance needs iOS 26; the APIs in the whats-new skill need iOS 27. Gate them, or raise the deployment target.
- **Shipped schemas are a contract.** Renaming, removing or retyping a stored property of a shipped model is a migration. Flag it, never do it silently.
- **Models are not `Sendable`.** Never pass a model instance across actors; pass its `persistentModelID`.
- **Never delete or recreate a store to recover from an error.** It destroys the person's data.
- **CloudKit changes the rules.** If the app syncs, `cloudkit-sync.md` overrides model and migration advice.

# References

Ordered by value.

- `references/models.md`: **Anchor.** Use when declaring or changing `@Model` types. Covers supported property types, `@Attribute` options, `@Transient`, relationships, delete rules and inverses, `#Unique` and `#Index`.
- `references/container-and-context.md`: Use when creating containers or contexts, adding an App Group or extension, or when data is not saved, not visible, or disappeared. Covers container placement, error recovery, `ModelConfiguration`, autosave, explicit saves, and the App Group store relocation trap.
- `references/queries.md`: Use when writing `@Query`, `FetchDescriptor` or `#Predicate`. Covers dynamic queries, predicate limits, fetch limits and prefetching, and counting.
- `references/concurrency.md`: Use when SwiftData code runs off the main actor or crosses actors, or on isolation errors with `@Model` types. Covers `@ModelActor`, `PersistentIdentifier`, temporary identifiers, default MainActor isolation, and returning results.
- `references/migrations.md`: Use before changing a shipped model. Covers `VersionedSchema`, `SchemaMigrationPlan`, lightweight vs custom stages, and `originalName`.
- `references/cloudkit-sync.md`: Use when the app syncs with iCloud or ships the iCloud capability. Covers capabilities, schema constraints, schema initialization, choosing or disabling the container, and promotion to production.
- `references/history.md`: Use when processing changes made by extensions, widgets, other processes or sync. Covers `fetchHistory`, tokens, authors, and deleting history.
- `references/inheritance.md`: Use when a model hierarchy is considered (iOS 26+). Covers when inheritance fits, class-based predicates, and alternatives.
- `references/testing-and-previews.md`: Use when writing tests or SwiftUI previews that touch SwiftData. Covers in-memory containers, sample data, and isolation between tests.
