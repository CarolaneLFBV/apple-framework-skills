# Choosing access

**SDK Version:** `PHPickerViewController`: iOS 14. SwiftUI `PhotosPicker`: iOS 16, macOS 13. `PHAccessLevel` (`.addOnly`, `.readWrite`), `.limited` status, `presentLimitedLibraryPicker(from:)`: iOS 14. `PHPhotoLibraryPreventAutomaticLimitedAccessAlert`: iOS 14.

| App needs to… | Use | Permission |
| --- | --- | --- |
| Let people choose photos or videos | `PhotosPicker` / `PHPickerViewController` (not tvOS; tvOS apps need library access) | **None** (runs out of process) |
| Save captured or generated media | `PHAssetCreationRequest` | Add-only (`NSPhotoLibraryAddUsageDescription`) |
| Browse, organize or edit the library | `PHAsset` fetches, change requests | Read-write (`NSPhotoLibraryUsageDescription`) |

On macOS with App Sandbox, also enable the Photos Library entitlement (`com.apple.security.personal-information.photos-library`); without it, library access fails whatever the usage strings.

## Requesting

Always pass an access level (`authorizationStatus(for:)` / `requestAuthorization(for:)`): the level-less APIs are deprecated and hide `.limited`.

```swift
let status = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
switch status {
case .authorized: break                     // full library
case .limited: break                        // only the assets the person selected
case .denied, .restricted: break            // explain; offer Settings, or fall back to the picker
case .notDetermined: break
@unknown default: break
}
```

- Ask when the feature needs it, not at launch.
- `authorizationStatus(for:)` reads the current state without prompting. Fetching assets while the status is `.notDetermined` triggers the prompt implicitly: check the status before fetching.

## Limited access

- Fetches return only the selected assets. Design the empty and partial states for this.
- Offer a "Manage selection" button that calls `PHPhotoLibrary.shared().presentLimitedLibraryPicker(from:)` (UIKit: SwiftUI apps present it from the hosting view controller) (iOS 15: completion with the newly selected identifiers).
- Set `PHPhotoLibraryPreventAutomaticLimitedAccessAlert` to `YES` to stop the system re-prompting on each launch, and offer your own button instead.
- Observe library changes: the selection can change in Settings.

## Rules

- Apps that only import photos should use the picker and request nothing.
- Don't block the app on full access; never ask people to "Allow All" repeatedly.
