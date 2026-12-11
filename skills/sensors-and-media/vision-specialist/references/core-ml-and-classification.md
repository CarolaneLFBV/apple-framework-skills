# Classification, similarity and Core ML

**SDK Version:** `ClassifyImageRequest`, `GenerateImageFeaturePrintRequest`, `CalculateImageAestheticsScoresRequest`, `CoreMLRequest`: iOS 18, macOS 15 (these requests and their observations also watchOS 27).

## Built-in analysis

- `ClassifyImageRequest`: labels with confidence; filter with `hasMinimumPrecision(_:forRecall:)` or a confidence threshold rather than taking every label.
- `GenerateImageFeaturePrintRequest`: a feature print per image; compare two with `try a.distance(to: b)` for "similar photos". Compare prints from the same revision only.
- `CalculateImageAestheticsScoresRequest`: `overallScore` and `isUtility` (screenshots, receipts) to pick the best photos or skip utility images.
- Saliency (`GenerateAttentionBasedSaliencyImageRequest`, `GenerateObjectnessBasedSaliencyImageRequest`): where to crop thumbnails.

## Custom models

```swift
let model = try await MLModel.load(contentsOf: compiledURL)
let request = CoreMLRequest(model: try CoreMLModelContainer(model: model, featureProvider: nil))
let results = try await request.perform(on: image)     // classification or pixel-buffer observations
```

- Load the model once and reuse it; loading is expensive.
- Vision scales and crops the image to the model's input: set `cropAndScaleAction` to match how the model was trained.
- Extra non-image inputs go in `CoreMLModelContainer(model:featureProvider:)`; for custom pre-processing, use Core ML directly.
- Vision forwards the model's confidences as-is; they aren't normalized to 0–1.

## Rules

- Don't present labels as facts; show confidence or use them for suggestions and search.
- Store feature prints with their revision; recompute when the revision changes.
