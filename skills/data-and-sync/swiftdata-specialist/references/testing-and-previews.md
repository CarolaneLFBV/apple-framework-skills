# Testing and previews

**SDK Version:** iOS 17, macOS 14 and later

## Rules

- **In-memory container per test.** `ModelConfiguration(isStoredInMemoryOnly: true)` gives each test a fresh store. Never share a container between tests: order-dependent failures follow.
- **Use the main context or a `@ModelActor` explicitly.** Tests that touch `mainContext` must run on the main actor (`@MainActor` on the test or suite).
- **Save before asserting on fetches from another context.**
- **Previews get their own in-memory container with sample data**, never the app's real store.
- **Keep the `ModelContainer` alive** as long as its models are used. Holding only `mainContext` (or a model) while the container is released crashes.
- **No sync in tests.** In apps with the iCloud entitlement, pass `cloudKitDatabase: .none` to test and preview configurations, so CloudKit mirroring is never set up.

```swift
import Testing
import SwiftData

@MainActor
struct NoteTests {
    let container: ModelContainer
    var context: ModelContext { container.mainContext }

    init() throws {
        container = try ModelContainer(
            for: Note.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        )
    }

    @Test func `Archiving removes a note from the inbox`() throws {
        let note = Note(title: "Draft")
        context.insert(note)
        note.isArchived = true
        try context.save()

        let inbox = try context.fetch(FetchDescriptor<Note>(predicate: #Predicate { !$0.isArchived }))
        #expect(inbox.isEmpty)
    }
}
```

```swift
@MainActor
let previewContainer: ModelContainer = {
    let container = try! ModelContainer(
        for: Note.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    )
    for title in ["Groceries", "Ideas", "Travel"] {
        container.mainContext.insert(Note(title: title))
    }
    return container
}()

#Preview {
    NoteList(searchText: "")
        .modelContainer(previewContainer)
}
```

## Testing migrations

In-memory stores start empty, so they never exercise a migration. Test migrations with an on-disk store in a temporary directory: create it with the old schema, close it, then open it with the new schema and migration plan.
