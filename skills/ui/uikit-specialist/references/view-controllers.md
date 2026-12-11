# View controllers

**SDK Version:** `viewIsAppearing(_:)`: back-deploys to iOS 13 (introduced with the iOS 17 SDK). `UITabBarController.mode = .tabSidebar`, `UITab`: iOS 18. Zoom transition (`preferredTransition = .zoom`): iOS 18. `UISplitViewController` column style: iOS 14.

## Appearance callbacks

| Callback | Use for |
| --- | --- |
| `viewDidLoad()` | One-time setup: subviews, constraints, data source |
| `viewIsAppearing(_:)` | Work that needs the final traits and geometry (scroll to an item, size-dependent layout) |
| `viewWillAppear(_:)` | Starting observation that the view shows; traits and size may not be final yet |
| `viewDidAppear(_:)` | Starting animations, reporting analytics |
| `viewWillDisappear` / `viewDidDisappear` | Stopping work, saving drafts |

Don't rely on `viewDidLoad` for geometry: bounds aren't final there.

## Containment

```swift
func embed(_ child: UIViewController, in container: UIView) {
    addChild(child)
    container.addSubview(child.view)
    child.view.translatesAutoresizingMaskIntoConstraints = false
    NSLayoutConstraint.activate([
        child.view.topAnchor.constraint(equalTo: container.topAnchor),
        child.view.bottomAnchor.constraint(equalTo: container.bottomAnchor),
        child.view.leadingAnchor.constraint(equalTo: container.leadingAnchor),
        child.view.trailingAnchor.constraint(equalTo: container.trailingAnchor),
    ])
    child.didMove(toParent: self)
}
```

Remove with `willMove(toParent: nil)`, `view.removeFromSuperview()`, `removeFromParent()`. Skipping these breaks appearance callbacks, traits and safe areas for the child.

## Navigation and presentation

- Use `UINavigationController` for hierarchies, `UITabBarController` with `UITab` (iOS 18; `.tabSidebar` mode on iPad) for top-level sections, and `UISplitViewController` with columns for master-detail on iPad and Mac.
- Present sheets with `sheetPresentationController` detents (`.medium()`, `.large()`, custom) rather than custom presentation controllers.
- Use the zoom transition for photo or card expansions: `preferredTransition = .zoom { [weak self] _ in self?.thumbnailView }` (iOS and iPadOS 18 only; gate for Mac Catalyst and visionOS; the presented controller stores the closure).
- Configure bars through `navigationItem` (title, `largeTitleDisplayMode`, bar button items, `searchController`), not by reaching into `navigationBar` subviews.

## Rules

- Avoid giant view controllers: move data loading into models, and composed UI into child view controllers or views.
- Break retain cycles in closures (`[weak self]`) for long-lived observers; check with the memory graph that dismissed controllers deallocate.
- Pass dependencies in initializers instead of reaching for singletons from `viewDidLoad`.
