# Collection views

**SDK Version:** Compositional layout, diffable data source: iOS 13. List configuration (`UICollectionLayoutListConfiguration`), cell registrations, content configurations: iOS 14. `reconfigureItems`: iOS 15. List environment trait: iOS 18.

Prefer `UICollectionView` with compositional layout for new lists and grids; use `UITableView` only in existing code.

```swift
final class ItemsViewController: UIViewController {
    private var dataSource: UICollectionViewDiffableDataSource<Int, Item.ID>!
    private let store: ItemStore                     // your model

    init(store: ItemStore) { self.store = store; super.init(nibName: nil, bundle: nil) }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        let layout = UICollectionViewCompositionalLayout.list(using: .init(appearance: .insetGrouped))
        let collectionView = UICollectionView(frame: view.bounds, collectionViewLayout: layout)
        collectionView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(collectionView)

        let registration = UICollectionView.CellRegistration<UICollectionViewListCell, Item.ID> {
            [store] cell, _, id in
            guard let item = store.item(id) else { return }
            var content = cell.defaultContentConfiguration()
            content.text = item.title
            content.secondaryText = item.subtitle
            cell.contentConfiguration = content
            cell.accessories = [.disclosureIndicator()]
        }
        dataSource = UICollectionViewDiffableDataSource(collectionView: collectionView) { cv, indexPath, id in
            cv.dequeueConfiguredReusableCell(using: registration, for: indexPath, item: id)
        }
        applySnapshot(animated: false)
    }

    func applySnapshot(animated: Bool = true) {
        var snapshot = NSDiffableDataSourceSnapshot<Int, Item.ID>()
        snapshot.appendSections([0])
        snapshot.appendItems(store.items.map(\.id))
        dataSource.apply(snapshot, animatingDifferences: animated)
    }
}
```

`Item`, `ItemStore` stand for your code. `Item.ID` must be `Hashable & Sendable` (UUID, Int, String).

## Rules

- **Snapshot identifiers, not models**: use stable IDs as item identifiers and look up the model in the cell provider. Putting whole model structs in snapshots makes every change a delete + insert.
- **Content changed, identity didn't**: `snapshot.reconfigureItems(_:)` (cheaper, keeps the cell) or `reloadItems`.
- **Create registrations once** (in `viewDidLoad`), never inside the cell provider.
- **Apply snapshots from one place** and on the main actor; don't mix diffable data sources with `performBatchUpdates` or `reloadData`.
- **Configurations**: `UIListContentConfiguration` and `UIBackgroundConfiguration` adapt to states (selected, highlighted, editing); override `updateConfiguration(using:)` for custom state handling.
- **Self-sizing**: use estimated dimensions in compositional layout (`.estimated(44)`), and Auto Layout or `UIHostingConfiguration` inside cells.
- **Layout per section**: `UICollectionViewCompositionalLayout { sectionIndex, environment in … }` and read `environment.container.effectiveContentSize` for adaptive columns. On 27, the section provider participates in Observation (see uikit-whats-new-27).
