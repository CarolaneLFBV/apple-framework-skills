---
name: photokit-specialist
description: "Best practices for PhotoKit (Photos and PhotosUI) on iOS, iPadOS, macOS, tvOS and visionOS. Consult when writing, reviewing or debugging code that imports Photos or PhotosUI, or when an app lets people pick photos or videos, saves media to the library, shows a gallery or grid, edits assets, or reads asset metadata. Covers: choosing PhotosPicker (no permission needed) over library access, Transferable loading, add-only vs read-write and limited access, the limited library picker, fetching assets and collections, PHFetchResult and change observation, PHImageManager and PHCachingImageManager with iCloud downloads, saving with PHAssetCreationRequest, change requests, content editing and adjustment data, asset resources, background upload extensions and their 27 migration, persistent change observers; 27 additions (rating, captions, keywords, original resource choice, picker metadata stripping)."
---

This guidance is grounded in Apple's PhotoKit documentation (as of the Xcode 27.2 SDK) and production experience. Prefer it over recalled patterns, and do not invent APIs that are not documented in the references below. Check the availability noted in each reference against the deployment target.

Review PhotoKit code following these references, and use them when writing new code. Only load a reference when its topic is actually in play.

When asked to review a whole codebase, start with `choosing-access.md`: many apps request library access they don't need. Track a full review as a TODO list.

Code samples in the references are independent: type and variable names differ between files.

# Guardrails

- **Public API only.**
- **Ask for the least access**: the system photo picker needs no permission; saving needs add-only; read-write only for apps that are galleries or editors.
- **Respect limited access**: never treat a limited library as empty or broken, and don't nag for full access.
- **Change requests run only inside `performChanges`**; creating one outside a change block raises an exception.
- **PhotoKit callbacks run on arbitrary queues** (change blocks, `photoLibraryDidChange`, progress handlers, persistent change observers, video and resource-manager result handlers, `canHandleAdjustmentData`): mark closures `@Sendable` and protocol methods `nonisolated`.
- **Assets may live only in iCloud**: allow network access deliberately, show progress, and handle failures.
- **Photos are personal data**: don't upload them without the person's clear action and consent.

# References

Ordered by value.

- `references/choosing-access.md`: **Anchor.** Use first. Covers the picker vs library access, authorization levels, limited access and its picker, and Info.plist keys.
- `references/picking-media.md`: Use for `PhotosPicker` and `PHPickerViewController`. Covers filters, selection limits, loading with `Transferable`, large videos, and preserving selection.
- `references/fetching-and-displaying.md`: Use for galleries. Covers fetch options, collections, change observation, image requests, caching, and iCloud downloads.
- `references/saving-and-editing.md`: Use for writing to the library. Covers creating assets, albums, metadata changes, content editing, adjustment data, and deleting.
- `references/resources-and-upload.md`: Use for originals and backups. Covers asset resources, the resource manager, and the background upload extension.
- `references/changes-in-27.md`: Use for 27 SDK projects. Covers rating, caption, keywords, extended metadata, original resource choice, Live Photo playback, and resource filenames.
- `references/testing-and-debugging.md`: Use when images don't load or permissions misbehave.
