import AppKit

@MainActor
final class PasteLinkController: NSObject {
    let pasteButton = NSButton(title: "Paste Link", target: nil, action: nil)
    var onPasteURL: (URL) -> Void = { _ in }

    func updatePasteButton() {
        Task {
            // Detection doesn't read the contents, so it doesn't show the privacy alert.
            let patterns = (try? await NSPasteboard.general.detectedPatterns(for: [\.probableWebURL])) ?? []
            pasteButton.isEnabled = patterns.contains(\.probableWebURL)
        }
    }

    @objc func paste(_ sender: Any?) {
        // Reading on an explicit click is user intent.
        guard let url = NSPasteboard.general.readObjects(forClasses: [NSURL.self])?.first as? URL else { return }
        onPasteURL(url)
    }
}
