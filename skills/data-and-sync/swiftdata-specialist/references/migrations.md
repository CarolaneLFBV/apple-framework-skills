# Migrations

**SDK Version:** iOS 17, macOS 14 and later (the example uses `#Unique`, iOS 18)

SwiftData migrates simple changes automatically (adding a property with a default value on its declaration, adding an optional property, adding a model). Adding a **non-optional property without a default** to a shipped model makes the automatic migration fail, and `ModelContainer` throws at launch. Anything that needs a decision (renaming, changing a type, splitting data, adding uniqueness to existing data) needs a versioned schema and a migration plan. A failed migration makes `ModelContainer` throw at launch.

## Rules

- **CloudKit apps: additive changes only.** If the app syncs with CloudKit and its schema is in production, only add new models and optional or defaulted properties. No renames, retypes, removals or uniqueness (see `cloudkit-sync.md`). The rest of this file applies to local stores.
- **Declare V1 before the first change.** Before changing a shipped model for the first time, declare a `VersionedSchema` V1 identical to the shipped models, then V2 with the change.
- **Each version must differ in its models.** Two versions with identical models crash the container at load ("Duplicate version checksums across stages detected"). Never add an empty version.
- **Never edit a shipped version.** Copy the models into a new `VersionedSchema`, change the copy, add a stage.
- **Renames use `originalName`.** `@Attribute(originalName: "title") var name: String` keeps the stored data. Without it, a rename is a delete plus an add: the data is lost.
- **Lightweight when no code is needed, custom otherwise.** Custom stages get `willMigrate` (runs with the old schema) and `didMigrate` (runs with the new schema), each receiving a `ModelContext`.
- **Deduplicate before adding uniqueness.** Adding `.unique` or `#Unique` to data that has duplicates fails the migration. Resolve duplicates in `willMigrate`, and merge their relationships into the survivor before deleting: deleting a duplicate silently drops (or cascades to) its related data.
- **Test every path.** Install the previous App Store build, create data, update to the new build. Simulator tests on a fresh install do not exercise migration.

```swift
enum NotesSchemaV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)
    static var models: [any PersistentModel.Type] { [Note.self] }

    @Model final class Note {
        var title: String
        init(title: String) { self.title = title }
    }
}

enum NotesSchemaV2: VersionedSchema {
    static let versionIdentifier = Schema.Version(2, 0, 0)
    static var models: [any PersistentModel.Type] { [Note.self] }

    @Model final class Note {
        #Unique<Note>([\.name])
        @Attribute(originalName: "title") var name: String
        init(name: String) { self.name = name }
    }
}

enum NotesMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [NotesSchemaV1.self, NotesSchemaV2.self] }
    static var stages: [MigrationStage] { [v1ToV2] }

    // Computed, so Swift 6 does not require MigrationStage to be Sendable
    static var v1ToV2: MigrationStage { .custom(
        fromVersion: NotesSchemaV1.self,
        toVersion: NotesSchemaV2.self,
        willMigrate: { context in
            // Remove duplicates before the unique constraint applies.
            // A Note has no relationships here; merge them first if your model has some.
            let notes = try context.fetch(FetchDescriptor<NotesSchemaV1.Note>())
            var seen = Set<String>()
            for note in notes where !seen.insert(note.title).inserted {
                context.delete(note)
            }
            try context.save()
        },
        didMigrate: nil
    ) }
}

typealias Note = NotesSchemaV2.Note

let container = try ModelContainer(
    for: Note.self,
    migrationPlan: NotesMigrationPlan.self
)
```

## Trap: models outside the versioned schemas

Keep the current model as a typealias to the latest version (`typealias Note = NotesSchemaV2.Note`). A second, unversioned `Note` declared elsewhere gives two different types with the same entity name.
