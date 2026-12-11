# iPhone Duo and 27.1 additions

**SDK Version:** iOS, iPadOS, Mac Catalyst, tvOS, visionOS **27.1** (`UIArrangementViewController` and related types; the Swift `Arrangement` protocol, `.overlay` / `.split`, `reservedRegions(kind:options:)` and `UIView.LayoutRegion.bar(onEdge:extent:)` are unavailable on Mac Catalyst; the camera capture accessory is iOS and iPadOS only, and `UISceneAccessory` doesn't exist on tvOS, visionOS or Mac Catalyst, so wrap it in `#if os(iOS) && !targetEnvironment(macCatalyst)` plus `#available(iOS 27.1, *)`). Check each symbol's availability; gate with `#available(iOS 27.1, *)`.

iPhone Duo can be closed, fully open (a flat display like other iPhones and iPads) or folded. Most apps need no special code beyond resizing well; these APIs help apps that want a better folded layout.

## Arrangement view controller

`UIArrangementViewController` lays out a primary and a secondary view controller depending on size class, orientation and reserved regions (the fold).

```swift
let arrangement = UIArrangementViewController()
arrangement.setViewController(videoController, for: .secondary, animated: false)
arrangement.setViewController(controlsController, for: .primary, animated: false)
arrangement.updateArrangement(.overlay, animated: false)     // or .split
```

- **Overlay**: the primary view floats over the secondary on a flat display, and they sit side by side when folded (video and its controls).
- **Split**: always side by side, horizontally in landscape and vertically in portrait (on a closed device in landscape, only the primary is shown) (`UISplitArrangement` sizes with `DimensionRange` / `Dimension`; `.axes(_:)` limits the axes).
- Custom arrangements conform to `UIArrangementViewController.Arrangement`.
- Inspect with `viewController(for:)`, `placement(for:)`, `state(for:)`; descendants find it with `arrangementViewController`.
- Don't nest it inside scroll views, split view controllers or other containers, and don't put split or tab view controllers inside it.

## Reserved regions and the hinge

- `view.reservedRegions(kind:options:)` returns regions reserved by hardware (`.occlusion` such as a camera, `.division` such as the hinge); `.includeInactive` includes inactive ones. Keep interactive content out of them. Read them in `updateConstraints()`: UIKit tracks the read and re-runs the method when regions change.
- `UIHingeInteraction` delivers `UIHinge` updates (angle and status: `.closed`, `.partiallyOpen`, `.fullyOpen`) to a view; `update.hinge` is `nil` when the interaction leaves a hierarchy that provides hinge updates (`guard let hinge = update.hinge else { … }`). Use hinge updates only as input (angle display, animation, game control), never for layout: use `UIArrangementViewController` or reserved regions for that.

## Vertical bars

- Bars can place controls on a vertical edge: opt out by overriding the get-only property: `@available(iOS 27.1, tvOS 27.1, visionOS 27.1, *) override var preferredVerticalBarBehavior: UIVerticalBarBehavior { .disabled }` (declarations need `@available`; `#available` is for statements, and multiplatform targets must list tvOS and visionOS too). Disable only for UIs better served by horizontal bars (full-screen video, a calculator), and don't toggle it with view state. Containers forward to their top or selected child by default (or defer to a child with `childForPreferredVerticalBarBehavior`, and call `setNeedsUpdateOfVerticalBarConfiguration()` after changes).
- Read the edge with `traitCollection.verticalBarEdge` (`.leading`, `.trailing`, `.unspecified`, no preferred edge; register for changes with `UITraitCollection.systemTraitsAffectingVerticalBarEdge`); reserve space with the `bar(onEdge:extent:)` layout region.
- Per item: `UIBarButtonItem.axisBehavior` (`.horizontalOnly`, `.verticalPreferred`, …); per navigation item: `verticalBarCompressionBehavior` (`.prefersBarItems`, `.prefersTabBar`).

## Outer display during capture

`UISceneAccessory.cameraCapture(sceneConfiguration:)` presents content on the outer display while the device is open, the app is in the foreground, and a capture session runs (session role `windowCameraCaptureAccessory`), for example a framing preview for the people being photographed.
