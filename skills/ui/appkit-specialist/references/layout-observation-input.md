# Layout, Observation and input

**SDK Version:** Observation tracking in `layout()`, `updateConstraints()`, `draw(_:)`, `updateLayer()`, `viewWillLayout()`, `updateViewConstraints()`: macOS 26 by default (macOS 15 with the `NSObservationTrackingEnabled` Info.plist key). Gesture recognizers: macOS 10.10; touch input from Sidecar, `NSControl.Events`: macOS 27. `clipsToBounds` default `false`: macOS 14.

## Layout

- Use Auto Layout with layout guides (`safeAreaLayoutGuide`, `layoutMarginsGuide`) and `NSStackView`; activate constraints in batches.
- Views don't clip by default since macOS 14: set `clipsToBounds = true` where content must stay inside.
- Override `layout()` for manual layout and call `super`; set `needsLayout = true` to request it. Use `wantsLayer` and `updateLayer()` (override `wantsUpdateLayer` to return `true`) for layer-backed drawing instead of `draw(_:)` when possible.

## Observation

```swift
import AppKit
import Observation          // AppKit doesn't re-export it

@Observable final class StatusModel { var text = ""; var isVisible = false }

final class StatusViewController: NSViewController {
    let model: StatusModel
    private let label = NSTextField(labelWithString: "")

    init(model: StatusModel) { self.model = model; super.init(nibName: nil, bundle: nil) }
    required init?(coder: NSCoder) { fatalError() }

    override func loadView() { view = label }

    override func viewWillLayout() {        // reads are tracked; re-runs when they change
        super.viewWillLayout()
        label.stringValue = model.text
        label.alphaValue = model.isVisible ? 1 : 0
    }
}
```

AppKit tracks `@Observable` properties read in these methods (and in drawing methods they call, such as cell drawing overrides) and re-runs them when the properties change. No KVO or manual `needsDisplay`.

## Input

- **Prefer controls and gesture recognizers** (`NSClickGestureRecognizer`, `NSPanGestureRecognizer`, `NSPressGestureRecognizer`, `NSMagnificationGestureRecognizer`, `NSRotationGestureRecognizer`) over `mouseDown` / `mouseDragged` / `mouseUp` tracking loops. On macOS 27, recognizers are the only way to receive Sidecar touch input (see appkit-whats-new-27).
- **Hover**: `NSTrackingArea` with `.mouseEnteredAndExited` / `.mouseMoved` and `.activeInKeyWindow` or `.activeAlways`, plus `.inVisibleRect`; update areas in `updateTrackingAreas()`.
- **Keyboard**: `keyDown(with:)` with `interpretKeyEvents(_:)` for text; `performKeyEquivalent(with:)` for shortcuts outside menus (rare: prefer menus).
- **Drag and drop**: register with `registerForDraggedTypes(_:)` and implement `NSDraggingDestination`; start drags with `beginDraggingSession(with:event:source:)` (or from a gesture recognizer on 27: `beginDraggingSession(items:gesture:source:)`); use `NSFilePromiseProvider` for files you create on drop.
