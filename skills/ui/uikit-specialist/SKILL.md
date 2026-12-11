---
name: uikit-specialist
description: "Best practices for UIKit on iOS, iPadOS, Mac Catalyst, tvOS and visionOS. Consult when writing, reviewing or debugging code that imports UIKit, subclasses UIViewController or UIView, uses UICollectionView or UITableView, or hosts SwiftUI in UIKit (or the reverse). Covers: the scene-based life cycle and window setup, view controller containment and appearance callbacks (viewIsAppearing), navigation, tab bars and split views, collection views with compositional layout, diffable data sources and cell registrations, cell configurations, Auto Layout, the trait system and automatic trait tracking, Swift Observation in UIKit (iOS 26), Liquid Glass (UIGlassEffect, scroll edge effects, glass buttons), Swift 6 main-actor isolation, UIHostingController and UIViewRepresentable, testing. For iOS 27 changes (required scenes and launch screen, menu images, navigation bar minimization, scene accessories, iPhone Duo arrangements), also load uikit-whats-new-27."
---

This guidance is grounded in Apple's UIKit documentation and Apple's Liquid Glass guide (as of the Xcode 27.2 SDK) and production experience. Prefer it over recalled patterns, and do not invent APIs that are not documented in the references below. Check the availability noted in each reference against the deployment target.

Apple's own Xcode skills cover SwiftUI, accessibility and app resizability; this skill is for UIKit code.

Review UIKit code following these references, and use them when writing new code. Only load a reference when its topic is actually in play.

When asked to review a whole codebase, start with `life-cycle-and-scenes.md`, then view controllers, then lists. Track a full review as a TODO list.

Code samples in the references are independent: type and variable names differ between files.

# Guardrails

- **Public API only.** No private selectors, no walking private view hierarchies of system controls.
- **UIKit is main-actor**: `UIView`, `UIViewController` and their subclasses are `@MainActor`. Do UI work there; move heavy work off it with `@concurrent` functions or other actors (a plain `nonisolated async` function may still run on the main actor under Xcode 26+ defaults).
- **Scenes, not the app delegate, own UI**: windows, foreground and background transitions, URLs and state restoration belong to the scene delegate.
- **Prefer modern APIs**: compositional layout + diffable data source over manual index-path bookkeeping; `UIButton.Configuration` and `UIContentConfiguration` over property-by-property styling; `viewIsAppearing(_:)` for geometry-dependent setup.
- **Don't hard-code sizes, orientations or the screen**: windows resize (iPad, Mac, iPhone Mirroring); read sizes from the view or window scene, not `UIScreen.main`.

# References

Ordered by value.

- `references/life-cycle-and-scenes.md`: **Anchor.** Use for any app structure question. Covers scene configuration, the scene delegate, windows, app-wide vs scene state, URLs and user activities, multiple windows.
- `references/view-controllers.md`: Use for view controller code. Covers appearance callbacks, containment, presentation, navigation and tab bars, split views, and memory.
- `references/collection-views.md`: Use for lists and grids. Covers compositional layout, list configuration, diffable data sources, cell registrations, content configurations, and self-sizing.
- `references/layout-traits-observation.md`: Use for layout and updates. Covers Auto Layout, the trait system, automatic trait tracking, Swift Observation in UIKit, and `updateProperties`.
- `references/liquid-glass.md`: Use when adopting the iOS 26 design. Covers glass effects, containers, glass buttons, bars, scroll edge effects, and background extension.
- `references/swiftui-interop-and-concurrency.md`: Use for mixed apps and Swift 6. Covers `UIHostingController`, `UIHostingConfiguration`, representables, and isolation of delegates and callbacks.
- `references/testing-and-debugging.md`: Use when layout or life-cycle behavior is wrong.
