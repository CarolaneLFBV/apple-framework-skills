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

    override func viewDidLoad() {
        super.viewDidLoad()
        if #available(macOS 27, *) {
            let refresh = NSRefreshController()
            refresh.target = self
            refresh.action = #selector(reload(_:))
            scrollView.refreshController = refresh
        }
    }

    @available(macOS 27, *)
    @objc private func reload(_ sender: NSRefreshController) {
        Task {
            await store.reload()
            tableView.reloadData()
            sender.endRefreshing()
        }
    }
}
