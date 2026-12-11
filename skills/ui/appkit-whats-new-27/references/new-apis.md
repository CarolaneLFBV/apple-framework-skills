# New APIs in macOS 27

**SDK Version:** macOS 27.

## Pull to refresh and touch scrolling

```swift
final class ListViewController: NSViewController {
    @IBOutlet var scrollView: NSScrollView!
    let store = Store()                         // your code: @MainActor, or Sendable with an async reload()

    override func viewDidLoad() {
        super.viewDidLoad()
        if #available(macOS 27, *) {
            let refresh = NSRefreshController()
            refresh.target = self
            refresh.action = #selector(reload(_:))
            scrollView.refreshController = refresh
        }
    }

    @available(macOS 27, *)
    @objc func reload(_ sender: NSRefreshController) {
        Task {                                  // inherits main-actor isolation
            await store.reload()
            sender.endRefreshing()              // runs on the main actor
        }
    }
}
```

Call `beginRefreshing()` to start a refresh from code. New `NSScrollView` properties tune touch scrolling: `isTouchScrollingEnabled`, `minimumNumberOfTouchesForScrolling`, `maximumNumberOfTouchesForScrolling`, and `scrollGestureForRelationships`, a read-only `NSGestureRecognizer` to set up failure and exclusion relationships against scrolling.

## Text

`NSTextSelectionManager` gives custom text views the standard selection interactions (click, drag, shift-click, double and triple click) through gesture recognizers. `NSTextView` uses it; subclasses that override `mouseDown` keep working through a compatibility path. Adoption pieces: a `delegate` (`NSTextSelectionManager.Delegate`), a `textSelectionDataSource` (`NSTextSelectionDataSource`), and `gesturesForFailureRequirements`; keyboard selection uses `NSTextSelectionNavigation`.

## Roles

- `segmented.role = .tabs` (`NSSegmentedControl.Role`: `.automatic` default, `.tabs`, `.valueSelection`) for controls that switch tabs or content: VoiceOver reads them as tabs and they look distinct from value pickers.
- `group.role = .tabs` or `.valueSelection` (`NSToolbarItemGroup.Role`, same cases) tags toolbar groups semantically.

## Dragging

- `NSView.beginDraggingSession(items:gesture:source:)` starts a drag from a gesture recognizer; `NSDraggingSession` gains APIs that work with recognizers.
- `NSColor` supports gesture-based dragging; `NSBrowser` dragging is improved.

## Observation

Observation tracking (macOS 26) covers `viewWillLayout()`, `updateViewConstraints()`, `layout()`, `updateConstraints()`, `updateLayer()` and `draw(_:)` including cell drawing overrides; see Apple's "Updating views automatically with observation tracking in AppKit" and the appkit-specialist skill.

## Panels

Open and save panels: ⌘⇧F opens the Recents list, and Window › Move & Resize and Full Screen Tile work on panels that aren't sheets.
