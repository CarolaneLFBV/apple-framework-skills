# Faces, poses and segmentation

**SDK Version:** Swift requests below: iOS 18, macOS 15 unless noted. `DetectHumanBodyPose3DRequest`: iOS 18 (class). `GenerateForegroundInstanceMaskRequest`: iOS 18 (original `VNGenerateForegroundInstanceMaskRequest`: iOS 17). `GeneratePersonSegmentationRequest`: iOS 18 (original iOS 15).

## Faces

- `DetectFaceRectanglesRequest` for boxes (with roll and yaw); `DetectFaceLandmarksRequest` for eyes, nose and mouth points; `DetectFaceCaptureQualityRequest` to pick the best shot of the same person.
- Vision **detects** faces; it doesn't identify people. Don't build face recognition or matching features on top of it.

## Poses

- `DetectHumanBodyPoseRequest`, `DetectHumanHandPoseRequest` (set `maximumHandCount`), `DetectAnimalBodyPoseRequest`, and `DetectHumanBodyPose3DRequest` (needs depth for best results).
- Observations expose joints with normalized locations and confidence: **filter joints by confidence** (for example above 0.3) before using them; occluded joints come back with low confidence.
- For gestures over time, smooth joint positions across frames and use Create ML action classifiers rather than hand-tuned thresholds.

## Segmentation and subject lifting

- `GenerateForegroundInstanceMaskRequest`: masks of salient objects (subject lifting); the observation can create a masked image for selected instances.
- `GeneratePersonInstanceMaskRequest`: separate masks for up to four people; `GeneratePersonSegmentationRequest`: one matte for all people, with `.fast`, `.balanced`, `.accurate` quality (use `.fast` for live video; set `outputPixelFormatType` for the mask format).
- For a tap, box or scribble selection of arbitrary objects, iOS 27 adds `GenerateIterativeSegmentationRequest`: see the vision-whats-new-27 skill.
- For instance masks, use `InstanceMaskObservation.generateScaledMask(for:scaledToImageFrom:)` and `generateMaskedImage(for:imageFrom:croppedToInstancesExtent:)` instead of scaling by hand.
- `PixelBufferObservation.pixelBuffer` exists only from 27 (as a `CVReadOnlyPixelBuffer`). With a deployment target below 27, read masks through `observation.cgImage`, or gate `pixelBuffer` with `#available(iOS 27, macOS 27, tvOS 27, visionOS 27, *)`.
- `GeneratePersonSegmentationRequest` and `DetectHumanBodyPose3DRequest` are stateful classes: reuse one instance across frames (see `camera-and-video.md`).

## Rules

- Respect privacy: process people's faces and bodies on device and explain why the app needs them.
- Check device support; some requests need a Neural Engine and fail on older hardware or in the Simulator.
