# ResultsObserver and HistoryObserver

**SDK Version:** iOS, iPadOS, macOS, tvOS, visionOS, watchOS 27.0 and later. `withContinuousObservation` (Observation): 27.0 and later.

If the deployment target is below 27, mark the class that owns an observer `@available(iOS 27, macOS 27, *)` and keep an older code path.

Before 27, live results were only built in through `@Query` in SwiftUI views. SDK 27 adds two `Observable` classes usable anywhere: in view models, services, or non-SwiftUI code.

## ResultsObserver

`ResultsObserver<Element, SectionTitle>` keeps fetch results up to date. It reacts to changes made in the same context, in other contexts of the same container, and from other processes or CloudKit sync.

- Unsectioned: `SectionTitle` is `Never`. Sectioned: `SectionTitle` is `String`, with `sectionBy:`.
- Configure with a `FetchDescriptor` (`init(fetchDescriptor:modelContext:)`) or a predicate and sort (`init(filterBy:sortBy:modelContext:)`). Variants take a `modelContainer:` instead of a context. All initializers throw.
- `results` is a `FetchResultsCollection<Element>` (a collection, not an `Array`); `sections` is an optional `SectionedResults<Element, SectionTitle>?`. `element(at:)` and `indexPath(for:)` map to index paths for table and collection views.
- Every initializer takes an `isolation:` parameter (defaulted to the caller's actor): the observer and the models it returns are bound to the actor that created it. Create it on the actor that reads it.

```swift
@available(iOS 27, macOS 27, *)
@Observable @MainActor
final class MapModel {
    @ObservationIgnored private let trips: ResultsObserver<Trip, Never>
    @ObservationIgnored private var token: ObservationTracking.Token?
    private(set) var region: MKCoordinateRegion?

    init(context: ModelContext) throws {
        trips = try ResultsObserver<Trip, Never>(
            filterBy: #Predicate { !$0.isArchived },
            sortBy: [SortDescriptor(\.startDate)],
            modelContext: context
        )
        region = Self.region(fitting: trips.results)          // initial value
        token = withContinuousObservation(options: [.didSet]) { @MainActor [weak self] _ in
            guard let self else { return }
            region = Self.region(fitting: trips.results)      // reading `results` registers the dependency
        }
    }

    private static func region(fitting trips: some Collection<Trip>) -> MKCoordinateRegion? {
        nil  // compute the bounding region of the trips' coordinates
    }
}
```

Mark the owning class `@Observable` when views read its state. Keep the observation token for as long as the observation should last (store it on the object); releasing it ends the observation. The documentation does not say whether the closure also runs once at registration: compute the initial value yourself after creating the observer, and keep the closure's work idempotent so a possible extra run is harmless.

## HistoryObserver

`HistoryObserver` listens for the container's remote-change notifications and increments `eventCounter` when relevant history transactions arrive. It does not deliver the changes: when the counter moves, fetch the new transactions with `fetchHistory` (see the specialist skill, `history.md`).

- `observedModels:` limits it to some model types (empty means any change).
- `authors:` limits it to transactions from given authors. Filter according to the job: your own author to push local edits to a server, other authors to react to external edits. CloudKit imports carry their own author, so `authors: ["app"]` deliberately ignores sync imports: an observer that must react to sync should not filter on your author. Contexts have no author by default: set `context.author` on **every** context that writes (the main context and each `@ModelActor` context), with exactly the same string, or the observer never matches.
- `historyTokens:` is a dictionary of tokens keyed by store (`[String: any HistoryToken]?`), to resume where a previous run stopped. The observer tracks its own position; you still keep your own token for `fetchHistory`.

```swift
@available(iOS 27, macOS 27, *)
@MainActor
final class ServerUploader {
    private let observer: HistoryObserver
    private var token: ObservationTracking.Token?

    init(container: ModelContainer) throws {
        container.mainContext.author = "app"                 // must match exactly; set it on every writing context
        observer = try HistoryObserver(authors: ["app"], modelContainer: container)
        processNewTransactions()                               // drain the backlog at startup
        token = withContinuousObservation(options: [.didSet]) { @MainActor [weak self] _ in
            _ = self?.observer.eventCounter                     // read it to register the dependency
            self?.processNewTransactions()
        }
    }

    // Idempotent: works from the stored token, so running it twice is harmless
    private func processNewTransactions() { /* fetchHistory after the stored token, upload, store the new token */ }
}
```

## Rules

- **In SwiftUI views, keep `@Query`.** Use `ResultsObserver` where `@Query` is not available.
- **Read the observed property inside the observation closure,** or the closure never fires.
- **Process history incrementally** with stored tokens, advancing the token over every fetched transaction.
