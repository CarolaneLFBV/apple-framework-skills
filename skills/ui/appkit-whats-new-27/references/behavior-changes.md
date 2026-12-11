# Behavior changes when linking the macOS 27 SDK

**SDK Version:** macOS 27 SDK.

| Area | What changes | What to do |
| --- | --- | --- |
| **Menu item images** | Menu bar and context menus show a reduced set of images: `NSMenu` hides symbol **and** non-symbol item images by default (apps linked on earlier SDKs keep non-symbol images). With the 27 SDK, images of items with an empty title are hidden too (the item renders blank); set `preferredImageVisibility = .visible` for image-only items | Choose per item with `NSMenuItem.preferredImageVisibility`, following the updated HIG. In xibs, the "macOS 26.0 only" checkbox controls visibility. System items (Settings, Share, Print) keep their images |
| **Text view context menu** | `NSTextView.menu(for:)` moves Layout Orientation into the Font submenu | Update code that looked for it at the top level |
| **Titlebar accessories** | `NSTitlebarAccessoryViewController` may draw outside its bounds (shadows, interactive glass); it can be clipped during reveal animations or when hidden | Check accessories that relied on clipping |
| **Gesture `location(in:)`** | The base `NSGestureRecognizer.location(in:)` returns `NSZeroPoint` and logs an error | Override it in custom recognizers |
| **Current event in actions** | Control actions are sent with gesture recognizer timing: `NSApp.currentEvent` isn't reliable in control actions or click-driven delegate callbacks (`tableViewSelectionDidChange(_:)`) | Use `NSEvent.modifierFlags` / `pressedMouseButtons`, which report state at query time |
| **Multi-click recognizers** | `NSClickGestureRecognizer` with a click count above 1 sends its action before the multi-click timeout | Don't assume the timeout elapsed |
| **Open panel types** | Setting `allowedContentTypes` and `treatsFilePackagesAsDirectories` updates `canChooseFiles` / `canChooseDirectories` to match the types | Remove workarounds |
| **File promises** | `NSFilePromiseReceiver.receivePromisedFiles(atDestination:…)` must be called during `prepareForDragOperation`, `performDragOperation` or `concludeDragOperation`, or the app throws and terminates | Call it from those methods only |

Also fixed: `NSTextContentManager` subclasses can be instantiated, `NSSavePanel` no longer appends extra extensions, `NSScrollView` hides the scroll edge effect without visible scrollers, `NSSegmentedCell` subclasses that draw labels work under Liquid Glass, and keyboard focus order in open and save panels.

On macOS 27.2, the `EnablePasteboardPrivacyDeveloperPreview` user default was removed and can't be used for testing. Use `NSPasteboard.detectedPatterns(for:)` / `detectedValues(for:)` and read on user intent.
