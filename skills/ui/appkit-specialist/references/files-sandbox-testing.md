# Files, sandbox, distribution and testing

**SDK Version:** App Sandbox: macOS 10.7. Security-scoped bookmarks: macOS 10.7.3. Pasteboard privacy (`accessBehavior`, `detected…` methods): macOS 15.4.

## File access

- Use `NSOpenPanel` / `NSSavePanel` (with `allowedContentTypes`) so the sandbox grants access to what the person picks; use `beginSheetModal(for:)` on a window.
- Keep access across launches with security-scoped bookmarks (`url.bookmarkData(options: .withSecurityScope, …)`) and `startAccessingSecurityScopedResource()` / `stop…` around use.
- Coordinate reads and writes of user files with `NSFileCoordinator` and present changes with `NSFilePresenter` (iCloud Drive, other apps).
- Store app data in Application Support (`FileManager.default.url(for: .applicationSupportDirectory, …)`), not in the home folder.

## Pasteboard privacy

Programmatic reads of the general pasteboard that aren't triggered by a paste action can show an alert. Use the async throwing `detected…` methods (`try await NSPasteboard.general.detectedPatterns(for: [\.calendarEvents])`, `detectedValues(for:)`, `detectedMetadata(for:)`) to inspect what's on the pasteboard without reading it, and read only on user intent.

## Distribution

- Mac App Store apps must be sandboxed; Developer ID apps must be notarized and hardened (`codesign --options runtime`, `notarytool`).
- Intel Macs can't run macOS 27. Keep a Universal (arm64 + x86_64) build while your deployment target includes macOS 26 or earlier. Intel binaries stop running in macOS 28 (except legacy games).

## Testing and debugging

- View Debugger for layout; Instruments (Time Profiler, Hangs) for main-thread work.
- Test multiple windows, tabs, full screen, window tiling, Dark Mode, increased contrast, right-to-left, different displays (and Sidecar on macOS 27).
- XCUITest with accessibility identifiers for UI tests; unit-test models and documents without windows.

## Common failures

| Symptom | Likely cause |
| --- | --- |
| Menu item always disabled | No object in the responder chain implements the action; wrong selector signature |
| Gesture recognizer never fires | A transparent view on top, or a sibling covering it (macOS 27 hit testing; see appkit-whats-new-27) |
| File access denied after relaunch | No security-scoped bookmark |
| Window size or split position not remembered | Missing autosave names |
| UI doesn't update from model changes | Reads outside tracked methods, model not `@Observable` |
