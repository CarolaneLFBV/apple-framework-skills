import AppKit

@MainActor
func makeFormatMenu() -> NSMenu {
    let menu = NSMenu(title: "Format")
    let entries: [(symbol: String, label: String, action: String)] = [
        ("bold", "Bold", "toggleBold:"),
        ("italic", "Italic", "toggleItalic:"),
        ("underline", "Underline", "toggleUnderline:"),
    ]
    for entry in entries {
        let item = NSMenuItem(title: "", action: Selector(entry.action), keyEquivalent: "")
        item.image = NSImage(systemSymbolName: entry.symbol, accessibilityDescription: entry.label)
        item.toolTip = entry.label
        if #available(macOS 27, *) {
            item.preferredImageVisibility = .visible
        }
        menu.addItem(item)
    }
    return menu
}
