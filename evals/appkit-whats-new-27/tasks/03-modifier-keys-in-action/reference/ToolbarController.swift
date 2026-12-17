import AppKit

@MainActor
final class ToolbarController: NSObject {
    var onDuplicateSelection: () -> Void = {}
    var onDuplicateAll: () -> Void = {}

    @objc func duplicate(_ sender: NSButton) {
        if NSEvent.modifierFlags.contains(.option) {
            onDuplicateAll()
        } else {
            onDuplicateSelection()
        }
    }
}
