# Model and attributes

**SDK Version:** all. Derived attributes: iOS 13. `NSSecureUnarchiveFromDataTransformer`: iOS 12.

## Codegen

- **Class Definition:** Xcode generates the subclass; you cannot edit it. Add behavior in an extension.
- **Category/Extension:** you write the class, Xcode generates the properties.
- **Manual/None:** you write everything.

Pick one per entity and keep it consistent. Two classes with the same name (manual + generated) fail to compile with duplicate definitions.

## Rules

- **Optional in the model ≠ optional in Swift.** Generated scalar properties (`Int64`, `Bool`, `Double`) are non-optional in Swift even when the attribute is optional in the model, and read as `0` / `false` when unset. Use `NSNumber` or the "Use Scalar Type" setting deliberately, and do not treat `0` as "missing".
- **Required attributes are validated at save.** A nil required attribute makes `save()` fail with a validation error, not a crash at assignment.
- **Uniqueness constraints need a merge policy.** With constraints and the default `NSMergePolicy.error`, saving a duplicate fails. With `NSMergePolicy.mergeByPropertyObjectTrump`, the save updates the existing row. Not supported with CloudKit mirroring.
- **Transformable attributes need a secure transformer.** Set the attribute's transformer to `NSSecureUnarchiveFromDataTransformer` (or a subclass listing your allowed classes). The default unsecure transformer is deprecated and logs warnings. Register custom transformers with `ValueTransformer.setValueTransformer(_:forName:)` **before** loading the stores.
- **Prefer plain attributes over Transformable.** Transformable values are opaque: they cannot be used in predicates or sorting. Store `Codable` values as `Binary Data` you encode yourself only when you never query them.
- **Large binary data:** enable "Allows External Storage" so big blobs are stored outside the database file.
- **Derived attributes** (iOS 13+) keep computed values such as counts or normalized search keys up to date in the store, usable in predicates.

## Reserved names

Do not name attributes after `NSManagedObject` or `NSObject` members: `description`, `hash`, `entity`, `objectID`, `isDeleted`, `managedObjectContext`, `isFault`. They crash or misbehave at runtime. Use `summary`, `details`, `checksum`.

## Entity names and modules

Core Data must find the Swift class for each entity. Xcode-generated classes declare `@objc(Note)`, which is enough. Hand-written classes without `@objc(Name)` need the entity's Module set to "Current Product Module". A mismatch makes fetches return plain `NSManagedObject` instances and casts fail.
