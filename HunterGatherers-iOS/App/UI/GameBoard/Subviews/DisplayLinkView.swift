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
