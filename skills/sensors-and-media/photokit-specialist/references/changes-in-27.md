# Changes in the 27 SDKs

**SDK Version:** iOS, iPadOS, Mac Catalyst, macOS, tvOS, visionOS 27 unless noted. Gate with `#available`.

## Ratings, captions and keywords

- `PHAsset.rating` (`PHAsset.Rating`: `.unset`, `.one` … `.five`); set it with `PHAssetChangeRequest.rating`.
- `PHAsset.extendedMetadata` (`PHAssetExtendedMetadata`): `caption`, `keywords`, `originalFilename: String?`. Fetched on demand; set `PHFetchOptions.prefetchAssetExtendedMetadata` when you'll read them for many assets.
- Change them with `PHAssetChangeRequest.caption` (nil or empty clears it), `addKeyword(_:)` / `removeKeyword(_:)` (adding an existing keyword or removing a missing one is ignored).
- There's no API to fetch assets by keyword; filter fetched assets yourself.

## Editing and Live Photos

- `PHAsset.originalResourceChoice` and `PHAssetChangeRequest.revertAssetContent(to:)` with `PHAsset.OriginalResourceChoice` (`.compressed`, `.raw`): for RAW+JPEG assets, choose which original is the base when reverting.
- `PHAssetChangeRequest.setLivePhotoVideoPlaybackEnabled(_:)`: turn a Live Photo's motion off (still image) or on.

## Resources and changes

- `PHAssetResource.filename: String?` replaces `originalFilename`, deprecated in 27. `PHAssetResource.dataSize: Int?` (not Mac Catalyst): `nil` means unknown.
- `PHPhotoLibraryPersistentChangesObserver`, registered with `PHPhotoLibrary.register(_:)` / `unregisterPersistentChangesObserver(_:)`: needs read-write access, is held weakly, and `photoLibraryPersistentChangesDidUpdate(_:)` arrives on an arbitrary serial queue. Pair it with `fetchPersistentChanges(since:)`.
- Background upload: new async `PHBackgroundResourceUploadJobExtension` (iOS, macOS, Mac Catalyst 27), `enableUploadJobExtension(with:)`, `disableUploadJobExtension()`, `PHAssetResourceUploadJobOptions`, `PHAssetResource.assetResource(forUploadJob:)`. Deprecated: `PHBackgroundResourceUploadExtension`, `setUploadJobExtensionEnabled(_:)`, `PHAssetResourceUploadJob.resource`. See `resources-and-upload.md`.

## PhotosUI

- `PHPickerConfiguration.metadataOptions` (UIKit/AppKit picker only; SwiftUI `PhotosPicker` has no equivalent in 27.2) (`PHPickerMetadataOptions.removeLocation`, `.removeCaptions`) and `searchText: PHPickerSearchText?` (`PHPickerSearchText("beach")`; iOS, macOS, visionOS 27; not Mac Catalyst). Use `.removeLocation` when the app doesn't need GPS data.
- `PHSharedAlbumCreationViewController` (not tvOS) lets people create a shared album.
- **Not in the 27.2 SDK** (27.3): `PHAssetChangeRequest.timeZone`, `PHAssetExtendedMetadata.timeZone`, `PHPickerConfiguration` `minimumSelectionLimit`, `aspectRatio`, `prompt`, `containerIdentifier`, `title`, `primaryButtonType`, `secondaryButtonType`, and the `PhotosPicker(selection:selectionRange:…)` initializers. Don't use them with Xcode 27.2.

Already in 26: `PHAsset.addedDate: Date?` (when the asset was added to the library) and `PHAsset.contentType: UTType`.
