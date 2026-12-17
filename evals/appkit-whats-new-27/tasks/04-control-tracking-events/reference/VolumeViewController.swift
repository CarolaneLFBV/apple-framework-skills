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
        if #available(macOS 27, *) {
            slider.addTarget(self, action: #selector(trackingBegan(_:)), for: .trackingBegan)
            slider.addTarget(self, action: #selector(trackingEnded(_:)),
                             for: [.trackingEndedInside, .trackingEndedOutside, .trackingCancelled])
        }
    }

    @objc func volumeChanged(_ sender: NSSlider) {}
    @objc private func trackingBegan(_ sender: NSSlider) { beginScrubbing() }
    @objc private func trackingEnded(_ sender: NSSlider) { endScrubbing() }

    func beginScrubbing() { isScrubbing = true }
    func endScrubbing() { isScrubbing = false }
}
