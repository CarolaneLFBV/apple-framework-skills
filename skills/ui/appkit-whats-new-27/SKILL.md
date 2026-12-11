---
name: appkit-whats-new-27
description: "What changed in AppKit with the macOS 27 SDK. Consult when building a Mac app with Xcode 27, when controls, menus or custom mouse handling behave differently after relinking, or when adding Sidecar touch support. Covers: AppKit's move to gesture recognizers (hit testing, tracking-loop fallbacks, exclusive gestures, Info.plist keys), Sidecar touch input and mouse emulation, NSControl.Events, NSGestureRecognizer location(in:) requirement, NSApp.currentEvent in actions, drags from gesture recognizers, NSRefreshController pull-to-refresh and touch scrolling, NSTextSelectionManager, menu item image visibility, segmented control and toolbar group roles, titlebar accessories drawing outside bounds, and open and save panel fixes. Use with appkit-specialist."
---

This guidance covers the AppKit changes in the macOS 27 SDK (as of Xcode 27.2), grounded in Apple's documentation, TN3212 and the macOS 27 release notes. Do not invent APIs beyond those listed in the references. Gate new symbols with `#available(macOS 27, *)` when the deployment target is lower.

For general AppKit guidance, load the appkit-specialist skill.

# Guardrails

- **Behavior changes apply when linked against the 27 SDK**: re-test custom controls, overlapping views, menus and actions that read the current event.
- **Gesture recognizers are the input model**: don't add new `mouseDown` tracking loops; migrate existing ones when touching that code.
- **Touch is not a mouse**: handle input regardless of source; don't branch on `NSScreen` touch capability for core behavior.

# References

Ordered by value.

- `references/gesture-recognizers-and-touch.md`: **Anchor.** Use for any input code. Covers hit testing changes, Sidecar touch, control events, custom recognizers, compatibility fallbacks, exclusivity, mouse emulation and Info.plist keys.
- `references/behavior-changes.md`: Use when the UI differs after relinking. Covers menu images, the text view context menu, titlebar accessories, gesture `location(in:)`, current event in actions, and panel fixes.
- `references/new-apis.md`: Use for 27 additions. Covers pull to refresh and touch scrolling, text selection manager, roles, dragging, and a pointer to Observation tracking (macOS 26).
