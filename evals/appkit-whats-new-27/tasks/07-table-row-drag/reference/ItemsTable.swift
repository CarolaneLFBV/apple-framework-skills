import AppKit

final class ItemsTableView: NSTableView {}

@MainActor
final class ItemsTableController: NSObject, NSTableViewDataSource {
    let tableView = ItemsTableView()
    var titles: [String] = ["Alpha", "Beta", "Gamma"]

    override init() {
        super.init()
        tableView.addTableColumn(NSTableColumn(identifier: NSUserInterfaceItemIdentifier("title")))
        tableView.dataSource = self
        tableView.setDraggingSourceOperationMask(.copy, forLocal: false)
    }

    func numberOfRows(in tableView: NSTableView) -> Int { titles.count }

    func tableView(_ tableView: NSTableView, objectValueFor tableColumn: NSTableColumn?, row: Int) -> Any? {
        titles[row]
    }

    func tableView(_ tableView: NSTableView, pasteboardWriterForRow row: Int) -> (any NSPasteboardWriting)? {
        titles[row] as NSString
    }
}
