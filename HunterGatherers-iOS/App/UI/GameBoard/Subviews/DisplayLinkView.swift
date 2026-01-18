import SwiftUI
import UIKit

/// A lightweight SwiftUI wrapper around `CADisplayLink`.
///
/// Used for deterministic, refresh-rate driven animations where SwiftUI's implicit animations
/// aren't a good fit (e.g. immediate-mode `Canvas` rendering driven by custom state).
struct DisplayLinkView: UIViewRepresentable {
    let isActive: Bool
    let onFrame: (CFTimeInterval) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onFrame: onFrame)
    }

    func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: .zero)
        view.backgroundColor = .clear
        view.isUserInteractionEnabled = false
        context.coordinator.setActive(isActive)
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        context.coordinator.onFrame = onFrame
        context.coordinator.setActive(isActive)
    }

    final class Coordinator: NSObject {
        var onFrame: (CFTimeInterval) -> Void
        private var displayLink: CADisplayLink?
        private var isActive: Bool = false

        init(onFrame: @escaping (CFTimeInterval) -> Void) {
            self.onFrame = onFrame
        }

        func setActive(_ active: Bool) {
            guard active != isActive else { return }
            isActive = active
            if active { start() } else { stop() }
        }

        private func start() {
            guard displayLink == nil else { return }
            let link = CADisplayLink(target: self, selector: #selector(step(_:)))
            // ProMotion note:
            // UIKit-driven gestures tend to ramp the display to 120Hz automatically, but passive animations
            // can remain at 60Hz unless we explicitly request a higher cadence.
            if #available(iOS 15.0, *) {
                link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
            } else {
                link.preferredFramesPerSecond = 60
            }
            link.add(to: .main, forMode: .common)
            displayLink = link
        }

        private func stop() {
            displayLink?.invalidate()
            displayLink = nil
        }

        @objc private func step(_ link: CADisplayLink) {
            onFrame(link.timestamp)
        }

        deinit {
            stop()
        }
    }
}
