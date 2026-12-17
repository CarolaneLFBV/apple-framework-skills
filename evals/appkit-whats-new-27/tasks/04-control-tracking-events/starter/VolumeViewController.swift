import AppKit

final class VolumeViewController: NSViewController {
    let slider = NSSlider(value: 0.5, minValue: 0, maxValue: 1, target: nil, action: nil)
    private(set) var isScrubbing = false

    override func loadView() {
        view = slider
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        slider.target = self
        slider.action = #selector(volumeChanged(_:))
    }

    @objc func volumeChanged(_ sender: NSSlider) {}

    func beginScrubbing() { isScrubbing = true }
    func endScrubbing() { isScrubbing = false }
}
