import AppKit

@MainActor
final class Store {
    private(set) var items: [String] = []

    func reload() async {
        try? await Task.sleep(for: .milliseconds(300))
        items = (1...20).map { "Item \($0)" }
    }
}

final class ListViewController: NSViewController {
    let store = Store()
    private let scrollView = NSScrollView()
    private let tableView = NSTableView()

    override func loadView() {
        tableView.addTableColumn(NSTableColumn(identifier: NSUserInterfaceItemIdentifier("title")))
        scrollView.documentView = tableView
        scrollView.hasVerticalScroller = true
        view = scrollView
    }
}
