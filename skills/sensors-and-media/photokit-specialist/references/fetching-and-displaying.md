# Fetching and displaying

**SDK Version:** `PHAsset`, `PHFetchResult`, `PHImageManager`, `PHCachingImageManager`, `PHPhotoLibraryChangeObserver`: iOS 8. `PHAsset` is `Sendable`. `PHFetchOptions.prefetchAssetExtendedMetadata`: 27.

## Fetch

```swift
let options = PHFetchOptions()
options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
options.predicate = NSPredicate(format: "mediaType == %ld", PHAssetMediaType.image.rawValue)   // or fetchAssets(with: .image, options:)
let assets = PHAsset.fetchAssets(with: options)        // lazy: objects are faulted in as accessed
```

- `PHFetchResult` is lazy and fast even for large libraries; don't copy it into an array.
- Fetch collections with `PHAssetCollection.fetchAssetCollections(with:subtype:options:)` (albums, smart albums) and their assets with `PHAsset.fetchAssets(in:options:)`.
- Persist `localIdentifier` to find an asset again on the same device; across devices, map with `PHPhotoLibrary.shared().cloudIdentifierMappings(forLocalIdentifiers:)` / `localIdentifierMappings(for:)` (iOS 15, macOS 12) and store `PHCloudIdentifier`s.

## Images

```swift
let manager = PHCachingImageManager()
let options = PHImageRequestOptions()
options.deliveryMode = .opportunistic        // fast low quality, then high quality
options.isNetworkAccessAllowed = true        // allow iCloud downloads
options.progressHandler = { @Sendable progress, _, _, _ in   // called off the main thread
    Task { @MainActor in /* update UI */ }
}

let id = manager.requestImage(for: asset, targetSize: CGSize(width: 300, height: 300),
                              contentMode: .aspectFill, options: options) { @Sendable image, info in
    // May be called more than once (degraded first). info isn't Sendable: read it before hopping.
    let degraded = (info?[PHImageResultIsDegradedKey] as? Bool) ?? false
    Task { @MainActor in /* show image; replace it when !degraded */ }
}
```

- The handler's queue isn't documented (and differs on the iCloud download path): mark it `@Sendable` and hop to the main actor. A main-actor-inferred closure traps if Photos calls it off the main thread.
- **Request the size you display** (points × scale), not the full image.
- **Cancel** requests for cells that scroll away (`cancelImageRequest(_:)`).
- **Cache** for grids with `startCachingImages(for:targetSize:contentMode:options:)` / `stopCachingImages`, around the visible range.
- The handler may run once or twice (check `PHImageResultIsDegradedKey`), and the first call can happen before `requestImage` returns.
- Errors and cancellation are in `info` (`PHImageErrorKey`, `PHImageCancelledKey`, `PHImageResultIsInCloudKey`).
- Videos: `requestAVAsset(forVideo:options:resultHandler:)` or `requestPlayerItem` (result handlers run off the main thread: mark them `@Sendable`); Live Photos: `requestLivePhoto` with `PHLivePhotoView`.

## Observing changes

```swift
@MainActor final class LibraryObserver: NSObject, PHPhotoLibraryChangeObserver {
    private(set) var fetchResult: PHFetchResult<PHAsset>

    init(fetchResult: PHFetchResult<PHAsset>) {
        self.fetchResult = fetchResult
        super.init()
        PHPhotoLibrary.shared().register(self)
    }
    deinit { PHPhotoLibrary.shared().unregisterChangeObserver(self) }

    nonisolated func photoLibraryDidChange(_ change: PHChange) {     // arbitrary serial queue
        Task { @MainActor [weak self] in
            guard let self, let details = change.changeDetails(for: self.fetchResult) else { return }
            self.fetchResult = details.fetchResultAfterChanges
            // Apply removed/inserted/changed/moved indexes if details.hasIncrementalChanges, else reload.
        }
    }
}
```

`photoLibraryDidChange(_:)` arrives on an arbitrary queue, so it must be `nonisolated` in a main-actor type; `PHChange` and `PHFetchResult` are `Sendable`, so they can cross to the main actor.
