# Text, barcodes and documents

**SDK Version:** `RecognizeTextRequest`, `DetectBarcodesRequest`, `DetectDocumentSegmentationRequest`: iOS 18, macOS 15 (`DetectBarcodesRequest` also watchOS 27; text and document recognition aren't on watchOS). `RecognizeDocumentsRequest`, `DocumentObservation`: iOS, macOS, tvOS, visionOS 26. VisionKit `DataScannerViewController`: iOS 16; `VNDocumentCameraViewController`: iOS 13.

## Choose the tool

| Need | Use |
| --- | --- |
| Live scanning of text or codes with system UI | VisionKit `DataScannerViewController` (check `isSupported` and `isAvailable`) |
| Scanning paper documents with edge detection and perspective correction | VisionKit `VNDocumentCameraViewController` |
| Text from an existing image | `RecognizeTextRequest` |
| Structure (paragraphs, lists, tables, barcodes in a document) | `RecognizeDocumentsRequest` (26) |
| Codes in an image | `DetectBarcodesRequest` |

## Text

```swift
var request = RecognizeTextRequest()
request.recognitionLevel = .accurate                  // .fast for live frames
request.recognitionLanguages = [Locale.Language(identifier: "fr-FR"), Locale.Language(identifier: "en-US")]
request.usesLanguageCorrection = true
request.customWords = ["SKU", "Pro Max"]               // domain vocabulary
let lines = try await request.perform(on: image)
for line in lines {
    guard let best = line.topCandidates(1).first, best.confidence > 0.5 else { continue }
    print(best.string, line.boundingBox)
}
```

- `recognitionLanguages` is in priority order; check `supportedRecognitionLanguages` for the level and revision. Or set `automaticallyDetectsLanguage = true`.
- `minimumTextHeightFraction` skips tiny text and speeds up recognition.
- Each observation is a line; `transcript` gives its best string. Use `topCandidates(_:)` when alternatives matter (codes, names).
- Language correction helps prose and hurts codes and serial numbers: turn it off for those.

## Barcodes

`DetectBarcodesRequest` with `symbologies` set to only what you need (`[.qr, .ean13]`); each observation has optional `payloadString` and `payloadData`, and `symbology`. Treat payloads (QR codes especially) as untrusted input: validate URLs before opening them. Fewer symbologies means faster and fewer false positives.

## Documents (26)

`RecognizeDocumentsRequest` returns `DocumentObservation`s whose `document` gives text grouped by paragraphs, lines and words, plus tables, lists and barcodes. Use it for receipts, forms and labels instead of rebuilding structure from text boxes.

## Rules

- Validate extracted data (dates, totals, codes) before trusting it; OCR makes plausible mistakes.
- Crop to the region the person framed (`regionOfInterest`) for speed and fewer stray lines.
