# Testing and debugging

**SDK Version:** all supported versions.

- **Test with fixtures**: a folder of real images (rotated, low light, small text, multiple languages) with expected results; run requests in unit tests on a Mac or device.
- **The Simulator** runs many requests on the CPU, slower and sometimes with different results; some requests aren't available there. Verify on devices.
- **Draw the results**: overlay boxes and joints on the image during development; most bugs are coordinate or orientation bugs.

## Common failures

| Symptom | Likely cause |
| --- | --- |
| No text or faces found | Wrong orientation, image too small, `minimumTextHeightFraction` too high, region of interest wrong |
| Boxes upside down or shifted | Lower-left origin not flipped, letterboxing not accounted for |
| Wrong language or mangled codes | `recognitionLanguages` not set, language correction on for codes |
| UI stutters | Image preparation or synchronous `VN` perform on the main actor, analyzing every camera frame |
| Request throws on some devices | Hardware requirement (Neural Engine, A14/M1), unsupported revision |
| Results change after an OS update | Default revision changed; pin the revision |
