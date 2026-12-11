# Layout, traits and Observation

**SDK Version:** Trait registration (`registerForTraitChanges`), custom traits: iOS 17. Automatic trait tracking in `layoutSubviews`, `updateConstraints`, `drawRect`, `viewWillLayoutSubviews` and similar: iOS 18. Swift Observation in UIKit update methods: iOS 26; on iOS 18 with the `UIObservationTrackingEnabled` Info.plist key, only `layoutSubviews` / `viewWillLayoutSubviews`-style methods track. `updateProperties()` (UIView and UIViewController): iOS 26 only (`@available(iOS 26, *)` or a 26 deployment target).

## Auto Layout

- Activate constraints in batches (`NSLayoutConstraint.activate`), set `translatesAutoresizingMaskIntoConstraints = false` on views you constrain.
- Use layout guides: `safeAreaLayoutGuide`, `layoutMarginsGuide`, `keyboardLayoutGuide` (iOS 15) for content above the keyboard, `readableContentGuide` for text.
- Prefer `UIStackView` for linear layouts; adjust priorities (`setContentHuggingPriority`, compression resistance) instead of fixed sizes.
- Fix ambiguous and unsatisfiable constraints from the console log; don't ship with layout warnings.

## Traits

- Read traits from `traitCollection` inside update methods (`layoutSubviews`, `updateProperties`, `viewWillLayoutSubviews`): since iOS 18, UIKit records which traits you read and invalidates the method when they change.
- For other code, register: `registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (self: Self, previous) in … }`. `traitCollectionDidChange` is deprecated.
- Define custom traits (`UITraitDefinition`) to pass app-wide values (theme, density) down the hierarchy, and set them with `traitOverrides`.

## Observation (iOS 26)

```swift
@MainActor @Observable final class Player { var title = ""; var isPlaying = false }   // mutate UI-bound models on the main actor

@available(iOS 26, *)                         // updateProperties() needs iOS 26
final class PlayerView: UIView {
    let player: Player
    private let titleLabel = UILabel()

    init(player: Player) { self.player = player; super.init(frame: .zero); addSubview(titleLabel) }   // constraints omitted
    required init?(coder: NSCoder) { fatalError() }

    override func updateProperties() {        // iOS 26: runs before layout; reads are tracked
        super.updateProperties()
        titleLabel.text = player.title
    }
}
```

- Cell `configurationUpdateHandler` closures are tracked too.
- On iOS 18 (with `UIObservationTrackingEnabled` in Info.plist), there's no `updateProperties()`: put the reads in `viewWillLayoutSubviews()` or `layoutSubviews()`.
- UIKit tracks `@Observable` properties read in `updateProperties()`, `layoutSubviews()`, `viewWillLayoutSubviews()`, `draw(_:)` and other update methods, and re-runs them when those properties change. No manual KVO, Combine or `setNeedsLayout` calls.
- Put property updates (text, colors, images) in `updateProperties()`; keep `layoutSubviews()` for geometry.
- Call `setNeedsUpdateProperties()` to force an update for non-observable inputs.
