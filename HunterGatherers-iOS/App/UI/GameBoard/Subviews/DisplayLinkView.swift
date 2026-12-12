import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
import QuartzCore
#endif

/// A lightweight SwiftUI wrapper around `CADisplayLink`.
///
/// Used for deterministic, refresh-rate driven animations where SwiftUI's implicit animations
/// aren't a good fit (e.g. immediate-mode `Canvas` rendering driven by custom state).
///
/// Cross-platform: on iOS/tvOS it wraps a `UIView` + `CADisplayLink`; on macOS (14+) it wraps an
/// `NSView` and creates the display link via `NSView.displayLink(target:selector:)`, which binds the
/// link to the display the view is shown on.

#if canImport(UIKit)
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
        // Initial configuration
        context.coordinator.setActive(isActive)
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        context.coordinator.onFrame = onFrame
        // Capture the screen from the view's window to support 120Hz correctly
        context.coordinator.screen = uiView.window?.screen ?? UIScreen.main
        context.coordinator.setActive(isActive)
    }

    // Crucial: Explicitly stop the display link when the view is removed.
    // This breaks the retain cycle (CADisplayLink retains target) and ensures cleanup.
    static func dismantleUIView(_ uiView: UIView, coordinator: Coordinator) {
        coordinator.stop()
    }

    @MainActor
    final class Coordinator: NSObject {
        var onFrame: (CFTimeInterval) -> Void
        var screen: UIScreen = UIScreen.main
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

            // Enable ProMotion (120Hz)
            if #available(iOS 15.0, *) {
                let maxFPS = Float(screen.maximumFramesPerSecond)
                // Force max refresh rate to prevent OS throttling during short animations
                link.preferredFrameRateRange = CAFrameRateRange(minimum: maxFPS, maximum: maxFPS, preferred: maxFPS)
            } else {
                link.preferredFramesPerSecond = 60
            }

            link.add(to: .main, forMode: .common)
            displayLink = link
        }

        func stop() {
            displayLink?.invalidate()
            displayLink = nil
        }

        @objc private func step(_ link: CADisplayLink) {
            onFrame(link.timestamp)
        }

        // Note: deinit is not used here because CADisplayLink retains self.
        // We rely on dismantleUIView calling stop() to break the cycle.
    }
}
#elseif canImport(AppKit)
struct DisplayLinkView: NSViewRepresentable {
    let isActive: Bool
    let onFrame: (CFTimeInterval) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onFrame: onFrame)
    }

    func makeNSView(context: Context) -> NSView {
        let view = NSView(frame: .zero)
        view.wantsLayer = true
        context.coordinator.attach(to: view)
        context.coordinator.setActive(isActive)
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        context.coordinator.onFrame = onFrame
        context.coordinator.attach(to: nsView)
        context.coordinator.setActive(isActive)
    }

    // Break the retain cycle (CADisplayLink retains target) on removal.
    static func dismantleNSView(_ nsView: NSView, coordinator: Coordinator) {
        coordinator.stop()
    }

    @MainActor
    final class Coordinator: NSObject {
        var onFrame: (CFTimeInterval) -> Void
        private weak var view: NSView?
        private var displayLink: CADisplayLink?
        private var isActive: Bool = false

        init(onFrame: @escaping (CFTimeInterval) -> Void) {
            self.onFrame = onFrame
        }

        func attach(to view: NSView) {
            self.view = view
        }

        func setActive(_ active: Bool) {
            guard active != isActive else { return }
            isActive = active
            if active { start() } else { stop() }
        }

        private func start() {
            guard displayLink == nil, let view else { return }
            // macOS 14+: create a display link bound to the view's display.
            let link = view.displayLink(target: self, selector: #selector(step(_:)))
            link.add(to: .main, forMode: .common)
            displayLink = link
        }

        func stop() {
            displayLink?.invalidate()
            displayLink = nil
        }

        @objc private func step(_ link: CADisplayLink) {
            onFrame(link.timestamp)
        }
    }
}
#endif
