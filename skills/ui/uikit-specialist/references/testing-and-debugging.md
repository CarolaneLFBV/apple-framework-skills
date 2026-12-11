# Testing and debugging

**SDK Version:** all supported versions.

- **View debugger** (Debug View Hierarchy) for overlapping, hidden or zero-size views and ambiguous constraints; `_autolayoutTrace` is private and stays in the debugger.
- **Memory graph debugger** to confirm dismissed view controllers deallocate.
- **Main Thread Checker** and Swift 6 strict concurrency catch UI calls off the main thread.
- **Test resizing**: iPad windows, Stage Manager, Split View, Mac Catalyst, iPhone Mirroring, Dynamic Type sizes, right-to-left, Dark Mode.
- **UI tests** (XCUITest) with accessibility identifiers; unit-test view models, not views.
- `#Preview { MyViewController() }` previews UIKit view controllers and views (Xcode 15).

## Common failures

| Symptom | Likely cause |
| --- | --- |
| App fails to launch with the 27 SDK | No scene configuration (see uikit-whats-new-27) |
| Lifecycle code never runs | App delegate methods used after adopting scenes |
| Layout wrong on first appearance | Geometry work in `viewDidLoad` instead of `viewIsAppearing` |
| Child view controller misses rotation or traits | Containment calls skipped |
| List flickers or animates wrongly | Models instead of IDs in snapshots, `reloadData` mixed with diffable |
| UI doesn't update from model changes | State read outside a tracked update method; missing `@Observable` |
| Glass looks wrong or invisible | Custom bar backgrounds covering the glass, content inside the effect view instead of `contentView` |
