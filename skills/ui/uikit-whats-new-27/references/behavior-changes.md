# Behavior changes when linking the 27 SDK

**SDK Version:** iOS, iPadOS, macOS (Catalyst) 27 SDK, per item.

| Area | What changes | What to do |
| --- | --- | --- |
| **Menu images** (iPadOS 27, macOS 27) | The menu bar and context menus show a reduced set of images and hide images on menu elements by default | Decide per element with `preferredImageVisibility` on `UIMenuElement` (and the updated `UIMenu`, `UIAction`, `UICommand`, `UIKeyCommand` initializers), following the updated HIG. Common items (Settings, Share, Print) keep system images |
| **Search scope bar** | With centered search bar placement, the scope bar sits inline on the same row as the search field (inside the navigation bar when hosted there) | Re-check layouts that assumed a second row |
| **Trait inheritance for presented view controllers** | A presented view controller inherits traits through its view's superview chain, not directly from the presentation controller | Custom `UIPresentationController`s or presented controllers that relied on traits from the presentation controller may need to propagate or override traits |
| **Navigation bar minimization** | New in 27: `UINavigationItem.navigationBarMinimization` (`UIBarMinimization`); it replaces the beta-only `barMinimizeBehavior` / `barMinimizationSafeAreaAdjustment` | Move to `navigationBarMinimization`, a `UIBarMinimization` value (iOS, iPadOS, tvOS, visionOS 27; not Mac Catalyst), inside `if #available(iOS 27, *)`; read the `UIBarMinimization` docs for its members rather than guessing field names |
| **Drag interactions and Siri** | Siri and Apple Intelligence can load content through your `UIDragInteractionDelegate` without a drag gesture | Don't animate or present UI in `dragInteraction(_:sessionWillBegin:)`; do it in `dragInteraction(_:sessionDidMove:)` |
| **State restoration** | `UIScene.extendStateRestoration()` / `completeStateRestoration()` (existing since iOS 15) now also extend restoration across the background → foreground transition | Use them when restoration needs async work; no `#available` needed to compile, but the background → foreground extension applies only when linked on the 27 SDKs: on older OS versions, don't rely on it for that transition |
| **Scroll edge effects** | A `UIScrollEdgeElementContainerInteraction` container's size and position can shape the edge effect | Size containers to their visible content |

## Resizing and orientation (fixes)

Several issues were fixed for apps built with the 27 SDK: iPad apps with incomplete `UISupportedInterfaceOrientations` were treated as not continuously resizable; iPhone-only apps on iPad kept honoring orientations after resizing; `UIRequiresFullScreen` apps received continuous resize updates instead of a new `UIScreen` per resize; iPhone Mirroring scenes started on a non-main screen. Don't build workarounds around these; read sizes from the window scene.

Deprecated status bar accessors on `UIApplication` (`statusBarFrame`, `statusBarOrientation`, …) could return NaN or nil: use `windowScene.statusBarManager` and `effectiveGeometry` instead.
