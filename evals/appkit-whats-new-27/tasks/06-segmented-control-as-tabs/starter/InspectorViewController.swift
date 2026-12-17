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
    }
}
