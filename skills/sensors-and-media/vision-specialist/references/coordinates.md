# Coordinates

**SDK Version:** `NormalizedPoint`, `NormalizedRect`, `NormalizedRegion`, `CoordinateOrigin`, `BoundingBoxProviding`: iOS 18, macOS 15 (watchOS 27). Original API: `VNImageRectForNormalizedRect`, `VNNormalizedRectForImageRect`.

Vision results use **normalized coordinates** from 0 to 1, with the **origin at the lower left**. UIKit and SwiftUI put the origin at the upper left.

## Converting

```swift
// Observation box → pixel rect in the image (top-left origin for drawing).
let imageRect = observation.boundingBox.toImageCoordinates(imageSize, origin: .upperLeft)
```

- `toImageCoordinates(_:origin:)` on `NormalizedRect` and `NormalizedPoint` converts to pixels; pass `.upperLeft` for UIKit, SwiftUI and Core Graphics contexts flipped for drawing, `.lowerLeft` for Core Image.
- **Image to view**: after converting to image pixels, apply the same scaling and offset the image view uses (`.scaledToFit` leaves letterboxing). For a camera preview, flipping y gives metadata-output coordinates (for `AVCaptureVideoPreviewLayer.layerRectConverted(fromMetadataOutputRect:)`) only if the request ran with the buffer's native orientation (`.up`); otherwise first rotate the rect back from the orientation you passed, or convert through the oriented image size and the preview's `videoGravity` yourself.
- **View to Vision** (a tap to seed a request): convert the tap to image pixels, then `NormalizedPoint(imagePoint:in:)` and `.verticallyFlipped()` when the point has a top-left origin.

## Rules

- Convert in one helper, tested with a known image, instead of ad hoc arithmetic in views.
- The image's orientation affects which way is "up": convert using the oriented size you passed to Vision.
- `regionOfInterest` is normalized too. Check whether a request's results are relative to the region of interest; when they are, convert with `toImageCoordinates(from: regionOfInterest, imageSize:origin:)`.
