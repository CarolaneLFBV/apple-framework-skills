# Tables, outlines and collections

**SDK Version:** View-based `NSTableView`: macOS 10.7. `NSTableViewDiffableDataSource`, `NSCollectionViewDiffableDataSource`: macOS 11. `NSCollectionViewCompositionalLayout`: macOS 10.15. Table column visibility delegate (`userCanChangeVisibilityOf`): macOS 14.

## View-based table with a diffable data source

```swift
final class ItemsViewController: NSViewController {
    @ViewLoading var tableView: NSTableView
    private let titleColumn = NSUserInterfaceItemIdentifier("title")
    private var dataSource: NSTableViewDiffableDataSource<Int, Item.ID>!
    private let store: ItemStore                       // your model

    init(store: ItemStore) { self.store = store; super.init(nibName: nil, bundle: nil) }
    required init?(coder: NSCoder) { fatalError() }

    override func loadView() {                         // built in code: no nib
        let tableView = NSTableView()
        tableView.addTableColumn(NSTableColumn(identifier: titleColumn))
        tableView.headerView = nil
        let scrollView = NSScrollView()
        scrollView.documentView = tableView
        scrollView.hasVerticalScroller = true
        self.tableView = tableView
        view = scrollView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        dataSource = NSTableViewDiffableDataSource(tableView: tableView) { [store] tableView, column, row, id in
            let cell = tableView.makeView(withIdentifier: column.identifier, owner: nil) as? NSTableCellView
                ?? Self.makeCell(identifier: column.identifier)
            cell.textField?.stringValue = store.item(id)?.title ?? ""
            return cell
        }
        applySnapshot()
    }

    func applySnapshot() {
        var snapshot = NSDiffableDataSourceSnapshot<Int, Item.ID>()
        snapshot.appendSections([0])
        snapshot.appendItems(store.items.map(\.id))
        dataSource.apply(snapshot, animatingDifferences: true)
    }

    private static func makeCell(identifier: NSUserInterfaceItemIdentifier) -> NSTableCellView {
        let cell = NSTableCellView()
        cell.identifier = identifier                    // lets makeView reuse it
        let label = NSTextField(labelWithString: "")
        label.translatesAutoresizingMaskIntoConstraints = false
        cell.addSubview(label)
        cell.textField = label
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: cell.leadingAnchor, constant: 4),
            label.trailingAnchor.constraint(equalTo: cell.trailingAnchor, constant: -4),
            label.centerYAnchor.constraint(equalTo: cell.centerYAnchor),
        ])
        return cell
    }
}
```

`Item`, `ItemStore` stand for your code (with a nib, mark the property `@IBOutlet @ViewLoading` and drop `loadView`); `Item.ID` must be `Hashable & Sendable`.

## Rules

- **View-based tables only** (`makeView(withIdentifier:owner:)` reuses views); cell-based tables are legacy.
- **Snapshot identifiers, not models**, as in UIKit; reconfigure rows by reloading their identifiers.
- **Selection and editing through the delegate**: `tableView(_:shouldSelectRow:)`, `selectionIndexes`, `tableViewSelectionDidChange(_:)`. Don't override `mouseDown` / `mouseDragged` / `mouseUp` in table, outline, collection or browser subclasses (even calling `super`, it forces the tracking-loop fallback; see appkit-whats-new-27). Start drags with the data source (`tableView(_:pasteboardWriterForRow:)`, `outlineView(_:pasteboardWriterForItem:)`, `collectionView(_:pasteboardWriterForItemAt:)`).
- **Sorting**: set `sortDescriptorPrototype` on columns and apply `sortDescriptors` in `tableView(_:sortDescriptorsDidChange:)`.
- **Outlines**: `NSOutlineView` with item-based data (stable item objects), and autosave expanded items (`autosaveExpandedItems`, which also needs `autosaveName` and the data source methods `outlineView(_:persistentObjectForItem:)` / `outlineView(_:itemForPersistentObject:)`).
- **Sidebars**: `NSOutlineView` with `style = .sourceList` (or `.automatic` in a sidebar split item).
- **Large data**: tables are lazy; keep `numberOfRows` cheap and load row content on demand.
- **Grids**: `NSCollectionView` with compositional layout and `NSCollectionViewItem` subclasses.
