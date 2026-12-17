import AppKit

final class PressAndDragGestureRecognizer: NSGestureRecognizer {
    var minimumPressDuration: TimeInterval = 0.3
    private var startLocation: NSPoint = .zero
    private var currentLocation: NSPoint = .zero
    private var pressTask: Task<Void, Never>?

    private func beginPress(at point: NSPoint) {
        startLocation = point
        currentLocation = point
        pressTask = Task { [weak self, minimumPressDuration] in
            try? await Task.sleep(for: .seconds(minimumPressDuration))
            guard !Task.isCancelled, let self, self.state == .possible else { return }
            self.state = .began
        }
    }

    private func move(to point: NSPoint) {
        currentLocation = point
        switch state {
        case .possible:
            if hypot(point.x - startLocation.x, point.y - startLocation.y) > 10 { state = .failed }
        case .began, .changed:
            state = .changed
        default:
            break
        }
    }

    private func finish(at point: NSPoint) {
        currentLocation = point
        state = (state == .began || state == .changed) ? .ended : .failed
    }

    private func cancel() {
        state = (state == .began || state == .changed) ? .cancelled : .failed
    }

    override func mouseDown(with event: NSEvent) { beginPress(at: event.locationInWindow) }
    override func mouseDragged(with event: NSEvent) { move(to: event.locationInWindow) }
    override func mouseUp(with event: NSEvent) { finish(at: event.locationInWindow) }
    override func mouseCancelled(with event: NSEvent) { cancel() }

    override func touchesBegan(with event: NSEvent) {
        guard let touch = event.touches(matching: .began, in: view).first else { return }
        beginPress(at: touch.location(in: nil))
    }
    override func touchesMoved(with event: NSEvent) {
        guard let touch = event.touches(matching: .moved, in: view).first else { return }
        move(to: touch.location(in: nil))
    }
    override func touchesEnded(with event: NSEvent) {
        guard let touch = event.touches(matching: .ended, in: view).first else { return }
        finish(at: touch.location(in: nil))
    }
    override func touchesCancelled(with event: NSEvent) { cancel() }

    override func location(in view: NSView?) -> NSPoint {
        guard let view else { return currentLocation }
        return view.convert(currentLocation, from: nil)
    }

    override func reset() {
        super.reset()
        pressTask?.cancel()
        pressTask = nil
        startLocation = .zero
        currentLocation = .zero
    }
}

final class CanvasView: NSView {
    var selectionOrigin: NSPoint = .zero { didSet { needsDisplay = true } }
    private var originAtStart: NSPoint = .zero
    private var dragStart: NSPoint = .zero

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        addGestureRecognizer(PressAndDragGestureRecognizer(target: self, action: #selector(handlePressAndDrag(_:))))
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    @objc private func handlePressAndDrag(_ recognizer: PressAndDragGestureRecognizer) {
        let point = recognizer.location(in: self)
        switch recognizer.state {
        case .began:
            originAtStart = selectionOrigin
            dragStart = point
        case .changed:
            selectionOrigin = NSPoint(x: originAtStart.x + point.x - dragStart.x,
                                      y: originAtStart.y + point.y - dragStart.y)
        case .cancelled:
            selectionOrigin = originAtStart
        default:
            break
        }
    }
}
