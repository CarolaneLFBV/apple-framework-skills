# Testing and debugging

**SDK Version:** all supported versions.

- **Simulator**: has a small sample library; add media by dragging files onto it or with `xcrun simctl addmedia`. iCloud-only assets need a device.
- **Reset permissions**: delete the app, Settings › Privacy & Security › Photos, or `xcrun simctl privacy booted reset photos <bundle-id>` (and `reset photos-add`, or `reset all <bundle-id>`) in the Simulator.
- **Test all access levels**: none (picker only), add-only, limited (with a few, zero and many selected), full.

## Common failures

| Symptom | Likely cause |
| --- | --- |
| Crash on save or request | Missing `NSPhotoLibraryAddUsageDescription` / `NSPhotoLibraryUsageDescription` |
| Exception "change request outside change block" | `PHAssetChangeRequest` created outside `performChanges` |
| Grid shows blank images | `isNetworkAccessAllowed` false for iCloud assets, requests not retried after cancel |
| Memory spikes while scrolling | Full-size requests for thumbnails, no request cancellation |
| Picker video fails to load | Loaded as `Data`, or the temporary file not copied inside the import closure |
| Gallery doesn't update | No `PHPhotoLibraryChangeObserver`, stale `PHFetchResult` |
| Crash (`EXC_BREAKPOINT`, queue assertion) inside a PhotoKit callback | Closure inferred `@MainActor` (written in a main-actor context or under Default Actor Isolation = MainActor); mark it `@Sendable` or use the async API |
| Library looks empty | Limited access with no selection |
| Upload extension never runs | Not enabled from the app, missing `BackgroundUploadURLBase`, limited access, Simulator, Developer Mode off |
| Compile error "sending main actor-isolated value" around `performChanges` | Change block not marked `@Sendable` (Default Actor Isolation = MainActor) |
