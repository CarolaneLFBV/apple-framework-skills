# App, windows and documents

**SDK Version:** AppKit: macOS 10.0. `@WindowLoading` / `@ViewLoading`: macOS 13.3. Window tiling: macOS 15.

## Structure

- Keep `NSApplicationDelegate` for app-level events (launch, termination, reopen, open URLs and files, dock menu).
- Use one `NSWindowController` per window type, owning its content `NSViewController`; don't build windows in the app delegate.
- Return `true` from `applicationSupportsSecureRestorableState(_:)` and let windows restore (`isRestorable`, `restorationClass`, `encodeRestorableState(with:)`).

`@main` on an `NSApplicationDelegate` only works with a main nib or storyboard that creates the delegate (MainMenu.xib with an App Delegate object, `NSMainNibFile` set): without one, the delegate is never created and the app does nothing. The sample below has no nib, so it provides its own entry point and must build `NSApp.mainMenu` in code (not shown).

```swift
@main
final class AppDelegate: NSObject, NSApplicationDelegate {
    var windowControllers: [MainWindowController] = []

    static func main() {                                // only without a main nib
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate                         // weak reference
        withExtendedLifetime(delegate) { app.run() }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Restored windows arrive before this; don't open a duplicate.
        if windowControllers.isEmpty { showNewWindow() }
    }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool { true }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            if let controller = windowControllers.first { controller.showWindow(nil) } else { showNewWindow() }
        }
        return true
    }

    @discardableResult
    func showNewWindow() -> MainWindowController {
        let controller = MainWindowController()
        windowControllers.append(controller)            // the delegate owns window controllers
        controller.showWindow(nil)
        return controller
    }
}

final class MainWindowController: NSWindowController, NSWindowDelegate {
    convenience init() {
        let window = NSWindow(contentViewController: MainViewController())
        window.setContentSize(NSSize(width: 900, height: 600))
        window.styleMask.insert(.fullSizeContentView)
        window.setFrameAutosaveName("MainWindow")       // one window per name: later windows get false and rely on restoration
        window.identifier = NSUserInterfaceItemIdentifier("main")
        window.restorationClass = MainWindowRestoration.self
        window.isRestorable = true
        self.init(window: window)
        window.delegate = self                          // otherwise windowWillClose never fires
    }

    func windowWillClose(_ notification: Notification) {
        (NSApp.delegate as? AppDelegate)?.windowControllers.removeAll { $0 === self }
    }
}

final class MainWindowRestoration: NSObject, NSWindowRestoration {
    static func restoreWindow(withIdentifier identifier: NSUserInterfaceItemIdentifier,
                              state: NSCoder,
                              completionHandler: @escaping (NSWindow?, (any Error)?) -> Void) {
        let controller = MainWindowController()
        (NSApp.delegate as? AppDelegate)?.windowControllers.append(controller)   // keep it alive
        completionHandler(controller.window, nil)
    }
}
```

Windows created in code that no window controller owns need `isReleasedWhenClosed = false` under ARC.

## Documents

- Document-based apps: subclass `NSDocument`, implement `read(from:ofType:)` and `data(ofType:)` (or file wrappers), declare types in Info.plist (`CFBundleDocumentTypes`, exported and imported UTTypes), and let `NSDocumentController` handle open, save, autosave, versions and recent documents.
- Return `true` from `autosavesInPlace` for modern autosave and versions.
- Register changes with `undoManager` so the document knows it's edited.
- **Isolation (Swift 6)**: `NSDocument` is `@MainActor`, but `read(from:ofType:)` (Data, URL and FileWrapper variants) and `write(to:ofType:)` / `write(to:ofType:for:originalContentsURL:)` are `nonisolated`; `data(ofType:)` and `fileWrapper(ofType:)` are `@MainActor`.
- **Reading**: in every Swift 6 subclass, `nonisolated override func read(from:ofType:)` can't touch `@MainActor` properties. Decode into a `Sendable` value, store it in lock-protected storage (`Mutex`, macOS 15; `OSAllocatedUnfairLock`, macOS 13), and apply it on the main actor (for example in `makeWindowControllers()`). Without concurrent reading, you can instead wrap the assignment in `MainActor.assumeIsolated { }`. With `canConcurrentlyReadDocuments(ofType:)` returning `true`, reading runs on a background thread: return `true` only when reading touches no shared state.
- **Asynchronous saving**: return `true` from `canAsynchronouslyWrite(to:ofType:for:)` only after overriding `nonisolated write(to:ofType:)` to serialize a `Sendable` snapshot taken on the main actor, calling `unblockUserInteraction()` there. Otherwise `data(ofType:)` runs off the main thread and traps.

## Rules

- Activation is cooperative (macOS 14): use `NSApp.activate()` in response to user intent; don't force your app to the front.
- Don't rely on a single "main window" singleton: users open several windows and tabs (`tabbingMode`, `tabbingIdentifier`).
- Save window and split view state with autosave names.
