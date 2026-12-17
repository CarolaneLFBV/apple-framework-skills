import AppKit

@MainActor
final class PasteLinkController: NSObject {
    let pasteButton = NSButton(title: "Paste Link", target: nil, action: nil)
    var onPasteURL: (URL) -> Void = { _ in }

    func updatePasteButton() {
    }

    @objc func paste(_ sender: Any?) {
    }
}
