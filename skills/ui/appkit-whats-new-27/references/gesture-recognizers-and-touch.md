# Gesture recognizers and Sidecar touch

**SDK Version:** macOS 27 (TN3212). `NSControl.Events`, `NSGestureRecognizer.isCancellableByScrollGesture`, `NSPanGestureRecognizer.minimumNumberOfTouches` / `maximumNumberOfTouches`, `NSView.exclusiveGestureBehavior`, `NSScreen.TouchCapabilities`: macOS 27. `NSGestureRecognizer.mouseCancelled(with:)`: macOS 26.

AppKit standardizes on gesture recognizers for input, and they're the **only** way to receive direct touches (`NSTouch`) and multi-finger gestures from a Sidecar-connected iPad running iPadOS 27; single-finger taps and drags are emulated as mouse events for legacy `mouseDown` code. Touch events don't go through the responder chain, `sendEvent(_:)` or event monitors.

## Hit testing works differently

Recognizers are gathered at mouse-down or touch-began by a strict walk from the top-most hit-tested view up to the window, unlike the responder chain:

- A view covered by another (even transparent) view won't get recognizer events.
- **Don't place views on top of standard controls**: controls now use recognizers internally, and the overlapping view blocks them. Reorder siblings, or return `nil` from the covering view's `hitTest(_:)`.
- Recognizers attach to views: for a view controller, add the recognizer to its view and make the controller the target and delegate.

## Migrating from tracking loops

- Replace `mouseDown` / `mouseDragged` / `mouseUp` and `nextEvent(matching:)` loops with built-in recognizers (`NSClickGestureRecognizer`, `NSPressGestureRecognizer`, `NSPanGestureRecognizer`, `NSMagnificationGestureRecognizer`, `NSRotationGestureRecognizer`) or a custom subclass.
- **Subclassing AppKit controls** and overriding left-mouse methods drops the control to a compatibility tracking-loop path: observe `NSControl.Events` instead, with `addTarget(_:action:for:)` (weak target; a `nil` target goes up the responder chain; the selector may take the sender, the event, or both):

```swift
slider.addTarget(self, action: #selector(sliderChanged(_:)), for: .valueChanged)
button.addTarget(self, action: #selector(activated(_:)), for: [.primaryActionTriggered, .menuActionTriggered])
```

  Cases: `.trackingBegan`, `.trackingInside`, `.trackingOutside`, `.trackingEntered`, `.trackingExited`, `.trackingRepeated`, `.trackingEndedInside`, `.trackingEndedOutside`, `.trackingCancelled`, `.allTrackingEvents`, `.valueChanged`, `.primaryActionTriggered`, `.menuActionTriggered`, `.applicationReserved` (your own), `.systemReserved`, `.allEvents`. The symbols' metadata lists macOS 11, but TN3212 presents them as part of the 27 input model: register tracking-event targets inside `if #available(macOS 27, *)` and keep the existing path for earlier systems; the docs only describe this behavior for macOS 27 and later.
- **Tables and collection views**: use delegate methods (`tableView(_:shouldSelectRow:)` and similar), not responder overrides.
- Keyboard and scroll-wheel events still use the responder chain; hover still uses `NSTrackingArea`.
- `NSApp.currentEvent` isn't reliable in control actions or in delegate callbacks driven by clicks (for example `tableViewSelectionDidChange(_:)`): read `NSEvent.modifierFlags` and `NSEvent.pressedMouseButtons` (class properties, reporting state at query time) instead. A touch isn't part of `pressedMouseButtons`.

## Custom recognizers

- Implement `mouseCancelled(with:)` (macOS 26; mark the override `@available(macOS 26, *)` when the deployment target is lower) and `touchesCancelled(with:)`, moving to `.failed` or `.cancelled`.
- Update internal state in event methods and move through `.began`, `.changed`, `.ended`; respond in the action method.
- Cache the originating `NSEvent` or `NSTouch` during event processing if the action needs it.
- Always end (`.ended`, `.failed`, `.cancelled`): a stuck recognizer blocks others.
- In every action method, handle `.cancelled` by reverting changes made since `.began` (the system cancels stuck gestures and, with `isCancellableByScrollGesture`, on scroll).
- Override `reset()` (call `super`) to clear cached events, touches and state.
- **Override `location(in:)`** in direct `NSGestureRecognizer` subclasses: with the 27 SDK, the base implementation returns `NSZeroPoint` and logs an error (built-in recognizers already implement it).
- Stuck gestures are cancelled automatically a few seconds after input ends. While debugging, set the user defaults `NSCrashOnStuckGestureTimeout` / `NSGestureRecognizerCrashOnMissingOverrides` (for example `-NSCrashOnStuckGestureTimeout YES` in the scheme's launch arguments) to crash on stuck gestures and missing overrides.
- Filter candidates with the delegate: `gestureRecognizer(_:shouldAttemptToRecognizeWith:)` (mouse) and `gestureRecognizer(_:shouldReceive:)` (touch).
- Touch recognizers that should yield to scrolling: `isCancellableByScrollGesture = true`.
- `NSPanGestureRecognizer.minimumNumberOfTouches` / `maximumNumberOfTouches` replace `numberOfTouchesRequired` (set maximum to `0` to require exactly the minimum).

## Exclusivity and compatibility

- By default, AppKit allows gesture activations in only one view hierarchy at a time (like the implicit modality of tracking loops; scrolling excepted). Xcode 27 templates add `NSViewGestureRecognizerIsExclusive = NO` to new projects: check Info.plist. Change it per view with `exclusiveGestureBehavior` (inherited by subviews), or app-wide with `NSViewGestureRecognizerIsExclusive` in Info.plist.
- `NSGestureRecognizerSuppressesMainMenuActions` (Info.plist) controls whether main menu actions can be invoked while gesture recognizers are active.

## Third-party UI and touch emulation

For embedded UI frameworks without touch support, AppKit emulates mouse input: tap → click, touch-hold-move → left-mouse drag, touch and pan → trackpad scroll, long press → right click, pinch or rotate → magnify and rotate. `NSIsTouchNative` in Info.plist turns emulation off app-wide: set it only when no view still depends on mouse-event overrides.

## Detecting touch

`screen.touchCapabilities.contains(.multiTouch)` reports touch capability, but is `true` for **all** displays while a touch-capable Sidecar display is connected. Prefer handling input regardless of source; in SwiftUI, limit gestures with `GestureInputKinds`.
