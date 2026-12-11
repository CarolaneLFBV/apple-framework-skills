# Testing and debugging

**SDK Version:** Xcode location simulation and GPX files: all supported Xcode versions.

- **Simulator**: Features › Location (Apple, City Run, Freeway Drive, custom). Background behavior and accuracy differ from a device.
- **Xcode**: Debug › Simulate Location, or add a GPX file to the scheme (Edit Scheme › Run › Options › Default Location). GPX waypoints with `<time>` simulate movement.
- **Device testing** is required for background delivery, relaunch, geofences and battery.
- **Reset permissions**: Settings › General › Transfer or Reset › Reset Location & Privacy, or delete the app.
- **Log diagnostics** from `CLLocationUpdate`, `CLMonitor.Event` and `CLServiceSession.diagnostics` (iOS 18) with `Logger` while testing.

## Common failures

| Symptom | Likely cause |
| --- | --- |
| No prompt, no updates | Missing `NSLocationWhenInUseUsageDescription`; `NSLocationRequireExplicitServiceSession` set without a session; manager deallocated |
| Updates stop in the background | No Location updates background mode, no `CLBackgroundActivitySession` (When In Use), session created in the background |
| Nothing after relaunch | Loops and sessions not restarted at launch |
| Location kilometers off | Precise Location turned off (`accuracyLimited`) |
| Geofence events late or missing | Radius too small, more than 20 conditions, `events` not iterated at launch |
| Battery drain | Stream never cancelled, `…BestForNavigation` for a feature that needs a city |
| Delegate warnings in Swift 6 | Manager created off the main thread, non-`nonisolated` delegate methods |
