---
name: uikit-whats-new-27
description: "What changed in UIKit with the iOS 27, iPadOS 27, Mac Catalyst 27, tvOS 27 and visionOS 27 SDKs (including 27.1). Consult when building a UIKit app with the 27 SDK, when an app fails to launch or is rejected after moving to Xcode 27, or when adapting to iPhone Duo. Covers: the required scene-based life cycle and launch screen, the removed Liquid Glass opt-out, extended state restoration, scene accessories for external displays, menu image visibility on iPad and Mac, inline search scope bars, navigationBarMinimization, presented view controller trait inheritance, drag interactions used by Siri, canOpenURL deprecation, sensor alignment with a view, Observation in compositional layouts, text tables and viewport rendering, iPad and iPhone Mirroring resizing fixes; 27.1: UIArrangementViewController, reserved regions, hinge, vertical bars. Use with uikit-specialist."
---

This guidance covers the UIKit changes in the 27 SDKs (as of Xcode 27.2), grounded in Apple's documentation and release notes. Do not invent APIs beyond those listed in the references. Gate every new symbol with `#available` when the deployment target is lower than 27 (or 27.1).

For general UIKit guidance, load the uikit-specialist skill.

# Guardrails

- **Two changes block shipping**: no scene life cycle means launch failure; no launch screen means App Store rejection. Check both first.
- **Behavior changes apply when linked against the 27 SDK**, even without code changes: re-test menus, search, presentations and external displays.
- **iPhone Duo APIs are 27.1**: gate them separately from 27.0.

# References

Ordered by value.

- `references/required-changes.md`: **Anchor.** Use for any app moving to the 27 SDK. Covers the scene life cycle requirement, the launch screen requirement, `canOpenURL` deprecation, and external display scenes.
- `references/behavior-changes.md`: Use when UI looks or behaves differently after relinking. Covers menu images, search scope bars, trait inheritance, navigation bar minimization, drag sessions started by Siri, state restoration, and resizing fixes.
- `references/new-apis.md`: Use for 27.0 additions. Covers sensor alignment, Observation in compositional layouts, drag timing, text tables and viewport rendering, Mac Catalyst controls.
- `references/iphone-duo-27-1.md`: Use for foldable layouts. Covers `UIArrangementViewController`, reserved regions, the hinge, vertical bars and the camera capture accessory.
