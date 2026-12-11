---
name: core-data-specialist
description: "Best practices for Core Data (.xcdatamodeld models). Consult when writing, reviewing or debugging code that imports CoreData, or when working with: NSPersistentContainer, NSPersistentCloudKitContainer, NSPersistentStoreDescription, NSManagedObjectContext (viewContext, newBackgroundContext, perform, mergePolicy), NSManagedObjectID; NSFetchRequest, NSPredicate, NSFetchedResultsController, @FetchRequest, @SectionedFetchRequest; NSBatchInsertRequest, NSBatchDeleteRequest, NSBatchUpdateRequest; persistent history tracking, remote change notifications; lightweight, staged (NSStagedMigrationManager) and custom migrations; CloudKit mirroring constraints; Transformable attributes and NSSecureUnarchiveFromDataTransformer; Swift concurrency with Core Data; errors such as 'Multiple NSEntityDescriptions claim the NSManagedObject subclass', NSMergeConflict, faults that cannot be fulfilled, ConcurrencyDebug traps, migration failures. For SwiftData, use the swiftdata-specialist skill instead."
---

This guidance is grounded in Apple's Core Data documentation and production experience. Prefer it over recalled patterns. Do not invent APIs, keys or options that are not documented in the references below. Core Data had no API changes in the 2026 releases; most of its traps are about threading, merging and migrations, not new symbols.

Review Core Data code following these references, and use them when writing new code. Only load a reference when its topic is actually in play.

When asked to review a whole codebase, first locate the stack setup (container creation, store descriptions), every context creation, every batch request and the model versions. Propose reviewing them one area at a time, and track a full review as a TODO list.

Code samples in the references are independent: entity and property names differ between files. Adapt them to the project's model.

# Guardrails

- **Public API only.** Never use private keys, underscore-prefixed options or undocumented store options.
- **Ground every symbol.** Every class, option key and method must exist in the SDK the project builds with.
- **Contexts are confined.** Every access to a context and its objects happens inside that context's `perform` / `performAndWait`, or on the main thread for `viewContext`. Never pass an `NSManagedObject` between contexts or threads: pass its `NSManagedObjectID`.
- **Shipped models are a contract.** Never edit a model version that has shipped. Add a new version.
- **Never delete or recreate a store to recover from an error.** It destroys the person's data.

# References

Ordered by value.

- `references/stack-and-contexts.md`: **Anchor.** Use when creating the container, loading stores, creating contexts, or saving. Covers `NSPersistentContainer`, store descriptions, `viewContext` vs background contexts, `perform`, merge settings and merge policies, saving rules, and load-error recovery.
- `references/concurrency.md`: Use whenever Core Data code touches threads, `async`/`await`, actors or `Task`. Covers queue confinement, `NSManagedObjectID`, `perform` with Swift concurrency, Sendable rules, and the ConcurrencyDebug launch argument.
- `references/fetching.md`: Use when writing fetch requests, predicates, `NSFetchedResultsController`, `@FetchRequest` or `@SectionedFetchRequest`. Covers predicate formatting, faulting, batch size, prefetching, counting, and dictionary results.
- `references/batch-operations.md`: Use for imports, bulk updates or bulk deletes. Covers `NSBatchInsertRequest`, `NSBatchUpdateRequest`, `NSBatchDeleteRequest`, why they bypass contexts, and how to merge their changes.
- `references/persistent-history.md`: Use when an app group, extension, widget, batch request or CloudKit changes the store outside the main context. Covers enabling history tracking, remote change notifications, authors, fetching transactions, merging, and purging.
- `references/migrations.md`: Use before changing a shipped model. Covers model versions, lightweight migration, staged migration (iOS 17+), mapping models, renaming identifiers, and testing migrations.
- `references/cloudkit.md`: Use when the app mirrors to CloudKit with `NSPersistentCloudKitContainer`. Covers model constraints, schema initialization, private/shared/public databases, history requirements, and production schema rules.
- `references/model-and-attributes.md`: Use when editing the model or `NSManagedObject` subclasses. Covers codegen, optionality, uniqueness constraints, Transformable attributes with secure transformers, derived attributes, and reserved names.
- `references/testing-and-debugging.md`: Use when writing tests or debugging Core Data issues. Covers in-memory stores, sharing one model across containers, launch arguments for SQL and concurrency debugging, and Instruments.
