# Liquid Glass, toolbars and split views

**SDK Version:** `NSGlassEffectView`, `NSGlassEffectContainerView`, `NSButton.BezelStyle.glass`, `NSBackgroundExtensionView`, `NSSplitViewItemAccessoryViewController`, toolbar `.prominent` style and `backgroundTintColor`, `ControlSize.extraLarge`, `prefersCompactControlSizeMetrics`: macOS 26. Split view inspectors: macOS 14.

Apps built with the 26 SDK get the new design in windows, toolbars, sidebars and controls. The 27 SDK ignores the compatibility opt-out (`UIDesignRequiresCompatibility` is ignored when building for macOS 27, though it may still be honored when running on macOS 26): adopt the design.

## Window chrome

- Use `NSToolbar` with `NSToolbarItem`s (and `NSToolbarItemGroup`); don't draw a custom title bar. Tint a key item with `style = .prominent` and `backgroundTintColor`.
- Sidebars and inspectors: `NSSplitViewController` with `NSSplitViewItem(sidebarWithViewController:)` and `NSSplitViewItem(inspectorWithViewController:)`; set `window.styleMask.insert(.fullSizeContentView)` so content extends under the toolbar and sidebar glass.
- Content under the sidebar or inspector: wrap it in `NSBackgroundExtensionView`.
- Accessory bars above or below a split item: `topAlignedAccessoryViewControllers` / `bottomAlignedAccessoryViewControllers` with `NSSplitViewItemAccessoryViewController`.
- Controls got taller in macOS 26; set `prefersCompactControlSizeMetrics = true` on a view only where dense layouts need the old metrics.

## Custom glass

```swift
let glass = NSGlassEffectView()
glass.cornerRadius = 12
glass.tintColor = .systemBlue.withAlphaComponent(0.2)     // only for emphasis
glass.contentView = label                                  // content goes in contentView

let container = NSGlassEffectContainerView()
container.spacing = 20                                     // glass views closer than this merge
container.contentView = glassStack     // your view holding the glass views; only those inside contentView merge
```

- Only `contentView` is guaranteed to render inside the glass: put content there, not as sibling subviews.
- Group nearby glass views in an `NSGlassEffectContainerView` for merging and performance.
- Buttons: `bezelStyle = .glass` instead of building glass by hand.

## Rules

- Glass belongs to the controls and navigation layer, not to content: don't put glass behind every row.
- Check legibility over light and dark content, and with Reduce Transparency and Increase Contrast.
- Remove custom backgrounds that hide the system glass in toolbars and sidebars.
