# Asset resources and background upload

**SDK Version:** `PHAssetResource`, `PHAssetResourceManager`: iOS 9. `PHAssetResource.filename`, `dataSize`, `assetResource(forUploadJob:)`: 27 (`originalFilename` deprecated in 27). Background upload: `PHBackgroundResourceUploadJobExtension`, `enableUploadJobExtension(with:)`, `PHAssetResourceUploadJobOptions`: iOS, iPadOS, macOS, Mac Catalyst 27. Deprecated: `PHBackgroundResourceUploadExtension` and `setUploadJobExtensionEnabled(_:)` (iOS 26.1–27.0, never on macOS), `PHAssetResourceUploadJob.resource` (27). `PHAssetResourceUploadJobChangeRequest.creationRequestForJob(destination:resource:)`, `creationRequestForDownloadJob(resource:)`, `cancel()`: iOS 26.4, macOS 27 (`createJob(destination:resource:)` deprecated).

## Originals

```swift
let resources = PHAssetResource.assetResources(for: asset)
guard let original = resources.first(where: { $0.type == .photo || $0.type == .video }) else { return }
let options = PHAssetResourceRequestOptions()
options.isNetworkAccessAllowed = true
try await PHAssetResourceManager.default().writeData(for: original, toFile: destinationURL, options: options)
```

- `writeData(for:toFile:options:)` fails if a file exists at the destination: remove it first or use a unique temporary URL.
- An asset can have several resources (RAW + JPEG, Live Photo photo and video, edited full-size and adjustment data). Pick by `type`.
- Stream large resources with `requestData(for:options:dataReceivedHandler:completionHandler:)` instead of loading them in memory.
- **Filenames** (27): use the optional `filename`; `originalFilename` is deprecated. `dataSize` (27, not Mac Catalyst) is optional: `nil` means unknown, not zero.

## Background upload extension (backup apps)

The system uploads resources to your server in the background through an app extension.

### Setup

1. Add an extension with `EXAppExtensionAttributes.EXExtensionPointIdentifier = com.apple.photos.background-upload`, and a top-level `BackgroundUploadURLBase` string in its Info.plist (required for network access validation).
2. The person must grant **full** library access (`.authorized`); limited access isn't enough.
3. From the app, enable it: `try PHPhotoLibrary.shared().enableUploadJobExtension(with: options)` (27; `PHAssetResourceUploadJobOptions.preventsExpensiveNetworkAccess` controls cellular), check `uploadJobExtensionEnabled`, change options later with `setUploadJobExtensionOptions(_:)`, and call `disableUploadJobExtension()` when the person signs out or turns off backup. On iOS 26.1–26.x, fall back to `setUploadJobExtensionEnabled(_:)`; on 26.1–26.3, create jobs with `createJob(destination:resource:)` (no placeholder); before 27, read `job.resource`.
4. The server must support resumable uploads (an `OPTIONS` preflight answered with `Upload-Limit`, or `501` if unsupported, plus a `104` informational response).

### The extension (27)

```swift
import ExtensionFoundation
import Photos
import Synchronization       // Atomic<Bool> for the cancellation flag

@main
nonisolated final class UploadExtension: PHBackgroundResourceUploadJobExtension {
    required init() {}

    func processJobs() async -> PHBackgroundResourceUploadProcessingResult {
        do {
            // 1. Retry transient failures once, then acknowledge finished jobs (succeeded and failed)
            //    after recording their outcome. Order: retry, acknowledge, then create.
            // 2. Find new resources with fetchPersistentChanges(since:) and a token stored in an App Group.
            // 3. Create jobs:
            try await PHPhotoLibrary.shared().performChanges {
                _ = PHAssetResourceUploadJobChangeRequest.creationRequestForJob(destination: request, resource: resource)
            }
            // .processing: the system calls back once the jobs finish, so they get acknowledged.
            // .completed: no pending work; the system waits for library changes.
            return createdJobs || moreResourcesRemain ? .processing : .completed
        } catch let error as PHPhotosError where error.code == .limitExceeded {
            return .processing            // come back when jobs finish
        } catch {
            return .failure
        }
    }

    func willTerminate() async { /* set a cancellation flag (e.g. Atomic<Bool>) that processJobs() checks between jobs; cancel network work */ }
}
```

- `processJobs()` must return promptly after `willTerminate()`: check the cancellation flag between jobs.

`request` (a `URLRequest` under `BackgroundUploadURLBase`), `resource`, `createdJobs` and `moreResourcesRemain` stand for your code; `PHAssetResource` isn't `Sendable`, which is why the extension is `nonisolated` and the change block isn't marked `@Sendable` here. The 26.1–26.x protocol is `PHBackgroundResourceUploadExtension` (`process()`, `notifyTermination()`); on macOS and Mac Catalyst, the 27 protocol is the only one. Apple doesn't document shipping one extension that serves both; choose by deployment target.

### Jobs

- At most `PHAssetResourceUploadJob.jobLimit` unacknowledged jobs exist, failed ones included. Retry transient failures once (`fetchJobs(action: .retry, …)`, then `retry(destination:)`; a job can be retried only once). Acknowledge **everything** returned by `fetchJobs(action: .acknowledge, …)`, succeeded and failed, after recording the outcome (`job.error`, `responseHeaderFields`); acknowledge permanent errors (bad server response, authentication) instead of retrying. Unacknowledged failures fill the limit and stall backup. Use `PHAssetResourceUploadJobChangeRequest(for: job)` (failable) inside a change block. Return `.processing` only when the run made progress.
- Get a job's resource with `PHAssetResource.assetResource(forUploadJob:)` (27); `job.resource` is deprecated.
- `creationRequestForDownloadJob(resource:)` makes download-only jobs (`type == .downloadOnly`); `cancel()` cancels registered or pending jobs.
- If `fetchPersistentChanges(since:)` throws because the token expired, discard the token and return `.processing`.

### Testing

The extension doesn't run in the Simulator. Developer Mode (27) works only when the app and extension are built and run from Xcode with development signing; also test with it off. Turn on Developer Mode and Settings › Developer › Photos › Resource Upload Test Mode on iOS; on macOS, `defaults write com.apple.photos.shareddefaults backgroundResourceUploadDeveloperMode -bool YES`.
