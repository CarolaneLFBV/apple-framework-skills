# Picking media

**SDK Version:** SwiftUI `PhotosPicker`, `PhotosPickerItem.loadTransferable(type:)`: iOS 16, macOS 13. Embedded picker (`photosPickerStyle(.inline)`, `photosPickerDisabledCapabilities`): iOS 17. `PHPickerViewController`: iOS 14.

```swift
// iOS sample (UIImage); on macOS use NSImage.
import PhotosUI
import SwiftUI

struct AvatarPicker: View {
    @State private var item: PhotosPickerItem?
    @State private var image: Image?
    @State private var failed = false

    var body: some View {
        PhotosPicker(selection: $item, matching: .images, photoLibrary: .shared()) {
            Label("Choose Photo", systemImage: "photo")
        }
        .task(id: item) {
            guard let item else { return }
            do {
                guard let data = try await item.loadTransferable(type: Data.self),
                      let full = UIImage(data: data) else { failed = true; return }
                let scale = min(1, 400 / max(full.size.width, full.size.height))   // aspect fit in 400 pt
                let size = CGSize(width: full.size.width * scale, height: full.size.height * scale)
                if let thumbnail = await full.byPreparingThumbnail(ofSize: size) {  // decodes off the main thread
                    image = Image(uiImage: thumbnail)
                }
            } catch {
                failed = true                      // show an error state
            }
        }
    }
}
```

## Rules

- **No permission is needed**; don't request library access before showing the picker.
- **Filter** with `matching:` (`.images`, `.videos`, `.livePhotos`, `.any(of:)`, `.not(.screenshots)`), and set `selectionBehavior` (`.ordered`; `.continuous` is iOS 17, embedded picker only) and `maxSelectionCount` (array binding only).
- **Load with your own `Transferable` type** for videos and large files: import a `FileRepresentation` and copy the file out of the temporary URL inside the importing closure (it's deleted afterwards). Loading a long video as `Data` exhausts memory.
- **Downscale images** before display; loading full-resolution data for a thumbnail wastes memory.
- `itemIdentifier` (the asset's local identifier) is only set when you pass `photoLibrary: .shared()`, and reading the asset with it still needs library access.
- Loading can fail (iCloud download, unsupported type): show an error state.
- Preserve the selection across picker presentations by keeping the `[PhotosPickerItem]` binding and passing `photoLibrary: .shared()` (items then carry `itemIdentifier`); `preferredItemEncoding` only picks the delivered format.
- **Strip metadata you don't need**: only `PHPickerViewController` can (`configuration.metadataOptions = [.removeLocation]`, also `.removeCaptions`; 27, not Mac Catalyst). `PhotosPicker` has no equivalent in 27.2: wrap `PHPickerViewController` in a `UIViewControllerRepresentable`, or strip EXIF and GPS yourself.
- The picker runs out of process: you can't customize its contents beyond the documented options.
