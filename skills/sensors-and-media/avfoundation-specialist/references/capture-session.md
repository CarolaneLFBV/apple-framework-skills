# Capture session

**SDK Version:** `AVCaptureSession`: iOS 4, macOS 10.7. `AVCaptureDevice.requestAccess(for:)` async: iOS 15 (callback form iOS 7). `AVCaptureDevice.RotationCoordinator`: iOS 17, macOS 14. Deferred start (`automaticallyRunsDeferredStart`, `AVCaptureOutput.isDeferredStartEnabled`, `runDeferredStartWhenNeeded()`, `AVCaptureSessionDeferredStartDelegate`): iOS, macOS, tvOS, Mac Catalyst 26. `hardwareCost`: iOS 16 (not macOS). `AVCaptureDevice.systemPressureState`: iOS 11.1. Camera Control (`supportsControls`, `addControl`): iOS 18. Actor with a `DispatchSerialQueue` executor: iOS 17, macOS 14 (older targets: a class confined to a serial `DispatchQueue`). Multitasking camera access: iOS 16. On visionOS, the main cameras need an enterprise entitlement (the Persona front camera doesn't); on tvOS, Continuity Camera only.

## Authorization

```swift
func cameraAuthorized() async -> Bool {
    switch AVCaptureDevice.authorizationStatus(for: .video) {
    case .authorized: return true
    case .notDetermined: return await AVCaptureDevice.requestAccess(for: .video)
    default: return false          // .denied or .restricted: explain and link to Settings
    }
}
```

`NSCameraUsageDescription` (and `NSMicrophoneUsageDescription` for audio) are required; without them the app crashes when it touches the camera.

## Isolation

Own the session in an actor backed by a **serial dispatch queue**, so blocking calls (`startRunning()`, `stopRunning()`, configuration) never run on the main thread or tie up the cooperative pool.

```swift
import AVFoundation

actor CameraController {
    private let sessionQueue = DispatchSerialQueue(label: "camera.session")
    nonisolated var unownedExecutor: UnownedSerialExecutor { sessionQueue.asUnownedSerialExecutor() }

    /// Not Sendable: only handed to AVCaptureVideoPreviewLayer(session:) on the main actor.
    nonisolated(unsafe) let session = AVCaptureSession()
    private let photoOutput = AVCapturePhotoOutput()

    func configure() throws {
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        session.sessionPreset = .photo

        guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back)
        else { throw CameraError.unavailable }
        let input = try AVCaptureDeviceInput(device: camera)
        guard session.canAddInput(input), session.canAddOutput(photoOutput) else { throw CameraError.unavailable }
        session.addInput(input)
        session.addOutput(photoOutput)
        photoOutput.maxPhotoQualityPrioritization = .quality      // configure outputs before commit
    }

    func start() { if !session.isRunning { session.startRunning() } }
    func stop()  { if session.isRunning { session.stopRunning() } }
}

enum CameraError: Error { case unavailable }
```

Construct the controller off the main actor, in parallel with UI setup (`let controller = await Task.detached { CameraController() }.value`): creating `AVCaptureSession` blocks. Commit one configuration before `startRunning()`; each extra commit lengthens launch.

The preview layer only needs the session reference: create `AVCaptureVideoPreviewLayer(session: controller.session)` on the main actor, in a `UIViewRepresentable` whose view's `layerClass` is `AVCaptureVideoPreviewLayer`. Never call other session methods from the main actor. Use the same `sessionQueue` for `setDeferredStartDelegate(_:deferredStartDelegateCallbackQueue:)` and other delegate queues tied to configuration.

## Configuration rules

- **Batch changes** between `beginConfiguration()` and `commitConfiguration()`; always check `canAddInput` / `canAddOutput`.
- **Discover cameras** with `AVCaptureDevice.DiscoverySession(deviceTypes:mediaType:position:)`; prefer virtual devices (`.builtInTripleCamera`, `.builtInDualWideCamera`) for automatic lens switching when the device has them.
- **Device settings** (focus, exposure, zoom, frame rate): `lockForConfiguration()` / `unlockForConfiguration()` on the session's queue.
- **Formats**: choose `activeFormat` from `device.formats` for high frame rates or specific resolutions; a preset can't express those.
- **Camera Control** (iPhone 16 and later): check `session.supportsControls`, then `canAddControl(_:)` (at most `maxControlsCount`) before you add `AVCaptureSystemZoomSlider` and similar controls with `addControl(_:)`, and set `setControlsDelegate(_:queue:)`.
- **iPad multitasking**: the camera stops in Split View and Stage Manager unless `isMultitaskingCameraAccessSupported` and you set `isMultitaskingCameraAccessEnabled`.

## Rotation (iOS 17)

Use `AVCaptureDevice.RotationCoordinator(device:previewLayer:)`: observe `videoRotationAngleForHorizonLevelPreview` for the preview connection and read `videoRotationAngleForHorizonLevelCapture` when capturing, setting `connection.videoRotationAngle`. Don't derive rotation from `UIDevice.orientation`; `videoOrientation` is deprecated.

## Interruptions

Observe `AVCaptureSession.wasInterruptedNotification` (another app took the camera, a phone call, multitasking without multitasking camera access), `interruptionEndedNotification`, and `runtimeErrorNotification` (restart the session after `mediaServicesWereReset`). Show a placeholder while interrupted.

## Fast launch: deferred start (26)

- For apps linked against 26 or later, `automaticallyRunsDeferredStart` is `true`, and `isDeferredStartEnabled` is **already `true` for photo and movie file outputs** where supported: they start after the first preview frame. Responsive capture (see `photo-capture.md`) therefore matters even if you changed nothing.
- Set the property only when supported, before `commitConfiguration()`: `if output.isDeferredStartSupported { output.isDeferredStartEnabled = true }`. Setting `true` when unsupported raises an exception.
- Keep what renders the preview non-deferred. With `AVCaptureVideoPreviewLayer`, automatic mode works. When an `AVCaptureVideoDataOutput` draws the preview, use **manual mode** (`automaticallyRunsDeferredStart = false`, only if `isManualDeferredStartSupported`, otherwise an exception) and call `runDeferredStartWhenNeeded()` once per configuration commit, after the first frame is presented (for example from the first `MTLDrawable`'s `addPresentedHandler`), off the main actor (on the session queue). Calling it while `automaticallyRunsDeferredStart` is `true` raises an exception.
- `AVCaptureSessionDeferredStartDelegate` (`sessionWillRunDeferredStart(_:)`, `sessionDidRunDeferredStart(_:)`) tells you when deferred outputs start and are ready; mark it `nonisolated`.

## Sustained performance

- `session.hardwareCost` (iOS) is meaningful with several video data outputs, or a movie output plus a video data output. Above 1.0 the configuration can't run: lower frame rates with `videoMinFrameDurationOverride` or pick a cheaper format.
- Observe `device.systemPressureState` (KVO): at `.serious` or `.critical`, lower the frame rate, reduce GPU or Neural Engine work, simplify UI; at `.shutdown` the system stops the session.
- Test on hot days and with long sessions, not only on a cool device at the desk.
