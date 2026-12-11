# Saving and editing

**SDK Version:** `PHPhotoLibrary.performChanges` async: iOS 15 (completion form iOS 8). `PHAssetCreationRequest`: iOS 9. Content editing: iOS 8. 27 change-request additions: see `changes-in-27.md`.

## Save

```swift
func saveVideo(at url: URL) async throws {
    guard await PHPhotoLibrary.requestAuthorization(for: .addOnly) == .authorized else { throw SaveError.denied }
    try await PHPhotoLibrary.shared().performChanges { @Sendable in     // runs on an arbitrary queue
        let request = PHAssetCreationRequest.forAsset()
        let options = PHAssetResourceCreationOptions()
        options.shouldMoveFile = true                         // the file is moved, not copied
        request.addResource(with: .video, fileURL: url, options: options)
    }
}

enum SaveError: Error { case denied }
```

- Use `PHAssetCreationRequest` with resources to keep originals intact (HEIC, RAW + JPEG pairs with `.photo` and `.alternatePhoto`, Live Photos with `.photo` and `.pairedVideo`).
- To add to an album (needs read-write, to fetch the collection), use `placeholderForCreatedAsset` in the same change block with `PHAssetCollectionChangeRequest(for:)`. Create an album with `PHAssetCollectionChangeRequest.creationRequestForAssetCollection(withTitle:)` and use its `placeholderForCreatedAssetCollection`.
- Saving works with add-only access; reading the saved asset back needs read-write.

## Metadata changes

```swift
try await PHPhotoLibrary.shared().performChanges { @Sendable in
    let request = PHAssetChangeRequest(for: asset)
    request.isFavorite = true
}
```

- Change requests are valid only inside the change block. The block runs on an arbitrary serial queue: mark it `@Sendable` and capture only `Sendable` values (`PHAsset`, `PHFetchResult`, `PHPhotoLibrary` are).
- **Batch edits**: each `performChanges` call that modifies existing assets can ask the person for permission; put several edits in one change block, never one call per asset.
- Check `asset.canPerform(.properties)` / `.content` / `.delete` before offering the action.
- Deleting (`PHAssetChangeRequest.deleteAssets`) shows a system confirmation; handle the error when the person declines.

## Content editing

1. `asset.requestContentEditingInput(with:)` to get the input (full-size image URL, adjustment data).
2. Render your edit and write it to the output: photos as JPEG at `renderedContentURL` (videos as a QuickTime movie there), or on iOS 17 / macOS 14 for photos use `renderedContentURL(for:)` with `defaultRenderedContentType` / `supportedRenderedContentTypes`.
3. Set `output.adjustmentData = PHAdjustmentData(formatIdentifier:formatVersion:data:)` describing your edit, so it can be re-edited or reverted.
4. In `performChanges`, set `PHAssetChangeRequest(for: asset).contentEditingOutput = output`. `PHContentEditingOutput` (like `PHAssetResource`) isn't `Sendable`: bind it as a `nonisolated(unsafe) let` local before the block.

- Set `PHContentEditingInputRequestOptions.canHandleAdjustmentData = { @Sendable data in data.formatIdentifier == myFormatID && data.formatVersion == "1.0" }` (and `isNetworkAccessAllowed = true`): if you can read your own format, you get the original and reapply; otherwise you edit the rendered image.
- Live Photos are edited with `PHLivePhotoEditingContext` and `saveLivePhoto(to:options:completionHandler:)`.
- `revertAssetContentToOriginal()` removes edits (27 adds a choice of original for RAW+JPEG assets).
