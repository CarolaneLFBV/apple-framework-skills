import AppKit

final class InspectorViewController: NSViewController {
    let segmented = NSSegmentedControl(labels: ["General", "Layout", "Advanced"],
                                       trackingMode: .selectOne, target: nil, action: nil)
    let panes: [NSView] = [NSView(), NSView(), NSView()]

    override func loadView() {
        let stack = NSStackView(views: [segmented] + panes)
        stack.orientation = .vertical
        view = stack
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        if #available(macOS 27, *) {
            segmented.role = .tabs
        }
        segmented.target = self
        segmented.action = #selector(selectPane(_:))
        segmented.selectedSegment = 0
        showPane(at: 0)
    }

    @objc private func selectPane(_ sender: NSSegmentedControl) {
        showPane(at: sender.selectedSegment)
    }

    private func showPane(at index: Int) {
        for (i, pane) in panes.enumerated() {
            pane.isHidden = i != index
        }
    }
}
