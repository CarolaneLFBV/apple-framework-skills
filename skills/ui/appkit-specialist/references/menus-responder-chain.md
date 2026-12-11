# Menus, the responder chain and Undo

**SDK Version:** AppKit: macOS 10.0. Menu section headers, palettes, badges: macOS 14. `NSMenuItem.preferredImageVisibility`: macOS 27 (see appkit-whats-new-27).

## Nil-targeted actions

```swift
// Menu item: action = #selector(DocumentViewController.duplicateSelection(_:)), target = nil.
final class DocumentViewController: NSViewController, NSMenuItemValidation {
    @IBAction func duplicateSelection(_ sender: Any?) { /* … */ }

    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        switch menuItem.action {
        case #selector(duplicateSelection(_:)): return hasSelection
        default: return true
        }
    }

    private var hasSelection: Bool { false }       // your state
}
```

- With `target = nil`, AppKit sends the action up the responder chain (first responder → superviews, with each view controller after its view → window → window delegate, usually the window controller → document → `NSApp` → app delegate → document controller), so the frontmost relevant object handles it.
- Validate with `NSMenuItemValidation` (and `NSToolbarItemValidation` / `validateUserInterfaceItem` for toolbars); disabled items tell people what's possible.
- View controllers are in the chain when their view is; make custom views `acceptsFirstResponder` when they need keyboard input.

## Menus

- Every command belongs in the main menu with a standard shortcut (⌘N, ⌘O, ⌘S, ⌘Z, ⌘⇧Z, ⌘F…); toolbar buttons and context menus are shortcuts to menu commands, not the only path.
- Use the standard menu items and selectors (`undo:`, `copy:`, `paste:`, `performFindPanelAction:`, `toggleSidebar:`) so system behavior works.
- Context menus: set `menu` on the view or override `menu(for:)`; keep them short and relevant to the clicked item (`clickedRow` in tables).
- Use `NSMenu` section headers and palettes (macOS 14) instead of custom views.

## Undo

```swift
func rename(_ item: Item, to newName: String) {
    let oldName = item.name
    undoManager?.registerUndo(withTarget: self) { target in
        target.rename(item, to: oldName)
    }
    undoManager?.setActionName("Rename")
    item.name = newName
}
```

Register the inverse operation for every user-visible change; group related changes; set action names for the Edit menu.
