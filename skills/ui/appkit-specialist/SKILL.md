---
name: appkit-specialist
description: "Best practices for AppKit on macOS. Consult when writing, reviewing or debugging code that imports AppKit, subclasses NSViewController, NSView, NSWindowController or NSDocument, uses NSTableView, NSOutlineView or NSCollectionView, builds menus or toolbars, or hosts SwiftUI in AppKit (or the reverse). Covers: app and window life cycle, window controllers and restoration, documents, the responder chain and actions, menus and keyboard shortcuts, toolbars and split views with sidebars and inspectors, table, outline and collection views with diffable data sources, Auto Layout and view layout, Liquid Glass (NSGlassEffectView, glass buttons, background extension), Swift Observation tracking, input with gesture recognizers, sandboxing and file access, Swift 6 main-actor isolation, NSHostingView and NSViewRepresentable, testing. For macOS 27 changes (gesture recognizers and Sidecar touch, NSControl events, pull to refresh, menu images), also load appkit-whats-new-27."
---

This guidance is grounded in Apple's AppKit documentation and Apple's Liquid Glass guide (as of the Xcode 27.2 SDK, macOS 27) and production experience. Prefer it over recalled patterns, and do not invent APIs that are not documented in the references below. Check the availability noted in each reference against the deployment target.

Apple's own Xcode skills cover SwiftUI and accessibility; this skill is for AppKit code.

Review AppKit code following these references, and use them when writing new code. Only load a reference when its topic is actually in play.

When asked to review a whole codebase, start with `app-windows-documents.md`, then menus and the responder chain, then lists. Track a full review as a TODO list.

Code samples in the references are independent: type and variable names differ between files.

# Guardrails

- **Public API only.** No private methods, no walking private view hierarchies of system controls.
- **AppKit is main-actor**: `NSView`, `NSViewController`, `NSWindow`, `NSDocument` and their subclasses are `@MainActor` (but `NSDocument.read(from:ofType:)` and `write(to:ofType:)` are `nonisolated`, while `data(ofType:)` and `fileWrapper(ofType:)` are `@MainActor`). Keep UI work there; move file, network and heavy work off it.
- **Use the responder chain** for menu and toolbar actions (nil-targeted actions with `validateMenuItem` / `validateUserInterfaceItem`) instead of wiring every item to a specific object.
- **Prefer gesture recognizers and control events over `mouseDown` tracking loops** (required for Sidecar touch on macOS 27).
- **Respect Mac conventions**: menus for every command with standard shortcuts, multiple windows, state restoration, Undo, drag and drop.
- **Sandbox-friendly file access**: open and save panels, security-scoped bookmarks; never assume access to arbitrary paths.

# References

Ordered by value.

- `references/app-windows-documents.md`: **Anchor.** Use for app structure. Covers the app delegate, window controllers, restoration, `NSDocument`, and multiple windows.
- `references/menus-responder-chain.md`: Use for commands. Covers the main menu, nil-targeted actions, validation, keyboard shortcuts, context menus, and Undo.
- `references/lists-and-collections.md`: Use for tables, outlines and grids. Covers view-based tables, diffable data sources, cell reuse, sorting, and selection.
- `references/layout-observation-input.md`: Use for views. Covers Auto Layout, `layout()` and `updateConstraints()`, Observation tracking, gesture recognizers, tracking areas, and drag and drop.
- `references/liquid-glass-and-chrome.md`: Use for the macOS 26 design. Covers toolbars, split views with sidebars and inspectors, glass effect views, glass buttons, background extension, control sizes.
- `references/swiftui-interop-and-concurrency.md`: Use for mixed apps and Swift 6. Covers `NSHostingView`, `NSHostingController`, `NSViewRepresentable`, and isolation.
- `references/files-sandbox-testing.md`: Use for file access, distribution, and debugging.
