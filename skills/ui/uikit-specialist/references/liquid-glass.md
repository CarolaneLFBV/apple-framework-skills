# Liquid Glass

**SDK Version:** `UIGlassEffect`, `UIGlassContainerEffect`: iOS, iPadOS, Mac Catalyst, tvOS 26 (not visionOS). `UIButton.Configuration.glass()` / `.prominentGlass()`: iOS, iPadOS, tvOS 26 (unavailable on Mac Catalyst). `UIScrollEdgeEffect`, `UIScrollEdgeElementContainerInteraction`, `UIBackgroundExtensionView`, `UIBarButtonItem.hidesSharedBackground`: 26, `UIScrollEdgeEffect`, `UIScrollEdgeElementContainerInteraction` and `UIBackgroundExtensionView` also on visionOS. Gate with `#if !os(visionOS)` where needed.

Apps built with the 26 SDK get Liquid Glass automatically in system bars, tab bars, toolbars, sheets and controls. Most adoption is **removing** custom backgrounds that fight the system, then adding glass to a few custom controls.

## Glass on custom views

```swift
let glass = UIGlassEffect(style: .regular)
glass.isInteractive = true                  // reacts to touch
glass.tintColor = .systemBlue.withAlphaComponent(0.3)   // only for emphasis

let effectView = UIVisualEffectView(effect: glass)
effectView.cornerConfiguration = .corners(radius: 20)   // UICornerConfiguration (26; Mac Catalyst: layer.cornerRadius)
effectView.contentView.addSubview(label)    // content goes in contentView
```

- **Several glass elements together**: put them in a `UIVisualEffectView(effect: UIGlassContainerEffect())` (`spacing` controls when shapes blend and morph).
- **Buttons**: `UIButton(configuration: .glass())` or `.prominentGlass()` for the primary action, instead of building glass by hand.

## Bars and scroll views

- Remove custom bar backgrounds, `UIBarAppearance` backgrounds and shadow images that hide the glass, unless the design requires them.
- Toolbar and navigation items share a glass background. `hidesSharedBackground = true` draws an item with no shared glass background (ignored in multi-item groups; iOS, iPadOS, Mac Catalyst 26); to split items into separate glass groups, use spacer items.
- Scroll edge effects replace hard bar dividers: configure `scrollView.topEdgeEffect.style` (`.automatic`, `.hard`), or hide one with `isHidden`.
- Floating controls over a scroll view (a bottom button bar): add `UIScrollEdgeElementContainerInteraction` (set `scrollView` and `edge`) to the container so the edge effect accounts for them.
- Content under sidebars and inspectors: set it as a `UIBackgroundExtensionView`'s `contentView` (not `addSubview`) so it extends under the glass; `automaticallyPlacesContentView` controls safe-area placement.

## Rules

- Glass is for the **controls and navigation layer**, not content: don't put glass behind every card or cell.
- Keep text legible: check contrast over light and dark content, with Reduce Transparency and Increase Contrast on (glass adapts; your custom tints must too).
- Limit the number of glass views on screen, especially animated ones; test on older devices.
- `UIDesignRequiresCompatibility` only worked for apps built with the 26 SDK; the 27 SDKs ignore it, so Liquid Glass is mandatory. Remove the key and fix the UI.
