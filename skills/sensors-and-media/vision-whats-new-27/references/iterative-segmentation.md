# Iterative segmentation

**SDK Version:** `GenerateIterativeSegmentationRequest`, `DownloadableAssetsRequest`, `DownloadableAssetsRequestStatus`: iOS, iPadOS, macOS, tvOS, visionOS 27.

`GenerateIterativeSegmentationRequest` produces a mask for an arbitrary object the person selects, then refines it with include and exclude points. It uses an on-device model that Vision downloads on demand.

## Seed

| Selection | Initializer |
| --- | --- |
| Tap on one object | `init(seedPoint: NormalizedPoint)` |
| Drag a rectangle (can cover several objects, like a cup and saucer) | `init(seedBox: NormalizedRect)` |
| Scribble across one or more objects | `init(seedScribbleBuffer: CVReadOnlyPixelBuffer)`: draw the strokes into a `CVPixelBuffer`, then `CVReadOnlyPixelBuffer(unsafeBuffer:)` (it takes the buffer as `sending`: draw into a fresh buffer per scribble and don't touch it afterwards) |

Each takes an optional revision; omit it for the SDK default. The seed counts toward the point limit (a point seed leaves 12 refinements), and a seed outside `regionOfInterest` produces no result. Convert view coordinates to normalized ones and **flip y** (Vision's origin is lower left).

## Download the model first

```swift
let request = GenerateIterativeSegmentationRequest(seedPoint: NormalizedPoint(x: 0.5, y: 0.5))
switch await request.assetStatus {
case .ready: break
case .notReady: try await request.downloadAssets()     // or downloadAssets(progress:) to show progress
case .downloading, .error: return                       // show a state and retry later
@unknown default: return
}
```

Don't rely on `perform` to fetch the model: check `assetStatus` and download first.

## Perform and refine

```swift
let handler = ImageRequestHandler(cgImage, orientation: .up)   // keep it for this object
request.qualityLevel = .balanced                               // .fast, .balanced (default), .accurate
guard let observation = try await handler.perform(request) else { return }   // nil: nothing to segment
let mask = observation.cgImage                                 // or observation.pixelBuffer (CVReadOnlyPixelBuffer)

try request.addIncludedPoint(NormalizedPoint(x: 0.6, y: 0.4))  // expand over missed parts
try request.addExcludedPoint(NormalizedPoint(x: 0.2, y: 0.8))  // trim background
let refined = try await handler.perform(request)?.cgImage
```

- **Serialize refinements**: the request is a shared mutable class; don't add points while a `perform` is in flight (cancel the previous task first).
- **Reuse the same handler** while refining: it keeps intermediate image data, so updates are fast.
- **Point limit**: 13 points in total when seeded with a point or scribble, 11 when seeded with a box; adding more throws. Disable the "add point" tool at the limit.
- **New object on the same image**: create a new request and keep the handler. **New image**: new handler.
- `.fast` for interactive dragging, `.accurate` for the final cut-out.
- The result is a `PixelBufferObservation` with a gray mask. Prefer `observation.cgImage` (then `CIImage(cgImage:)`) to scale and composite with Core Image; `pixelBuffer` is a `CVReadOnlyPixelBuffer` readable only inside `withUnsafeBuffer`.
- Requests that need downloadable models conform to `DownloadableAssetsRequest`; check that protocol rather than special-casing one type.
