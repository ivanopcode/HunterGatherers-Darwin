import SwiftUI
import UIKit

struct BoardGestureView: UIViewRepresentable {
    @Binding var zoom: CGFloat
    @Binding var offset: CGSize
    @Binding var doubleTapDragZoomDirection: UI.GameBoard.DoubleTapDragZoomDirection
    
    // Zoom limits matching the original GameBoardView logic
    private let minZoom: CGFloat = 0.25
    private let maxZoom: CGFloat = 4.0
    
    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.backgroundColor = .clear
        view.isMultipleTouchEnabled = true
        
        let pinch = UIPinchGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handlePinch))
        pinch.delegate = context.coordinator
        view.addGestureRecognizer(pinch)
        
        let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handlePan))
        pan.delegate = context.coordinator
        // Default max touches for pan is usually fine, but we want to allow 2-finger pan alongside pinch?
        // Standard behavior allows 1 or 2 finger pan.
        pan.maximumNumberOfTouches = 2
        view.addGestureRecognizer(pan)
        
        return view
    }
    
    func updateUIView(_ uiView: UIView, context: Context) {
        // We don't need to push state updates to the view here, 
        // as the view acts as a source of truth for the gesture processing.
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var parent: BoardGestureView
        
        init(_ parent: BoardGestureView) {
            self.parent = parent
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
            return true
        }
        
        @objc func handlePinch(_ gesture: UIPinchGestureRecognizer) {
            guard let view = gesture.view else { return }
            
            switch gesture.state {
            case .changed, .ended:
                let scale = gesture.scale
                let currentZoom = parent.zoom
                var newZoom = currentZoom * scale
                
                // Clamp zoom
                newZoom = max(parent.minZoom, min(parent.maxZoom, newZoom))
                
                // If we hit the limit, we might want to stop panning to avoid drift, 
                // or just clamp the effective scale applied to the offset.
                // Calculating effective scale used for this step:
                let effectiveScale = newZoom / currentZoom
                
                let location = gesture.location(in: view)
                let viewCenter = CGPoint(x: view.bounds.midX, y: view.bounds.midY)
                
                // Current board origin (center of board content) relative to view center
                // origin = viewCenter + offset
                let currentOffset = parent.offset
                let currentOrigin = CGPoint(
                    x: viewCenter.x + currentOffset.width,
                    y: viewCenter.y + currentOffset.height
                )
                
                // Vector from board origin to pinch location
                let vector = CGPoint(
                    x: location.x - currentOrigin.x,
                    y: location.y - currentOrigin.y
                )
                
                // New vector after scaling
                let newVector = CGPoint(
                    x: vector.x * effectiveScale,
                    y: vector.y * effectiveScale
                )
                
                // The shift needed to keep the point under finger stationary
                // shift = newVector - vector
                let shift = CGSize(
                    width: newVector.x - vector.x,
                    height: newVector.y - vector.y
                )
                
                // Update state
                parent.zoom = newZoom
                parent.offset = CGSize(
                    width: currentOffset.width - shift.width,
                    height: currentOffset.height - shift.height
                )
                
                gesture.scale = 1.0
                
            default:
                break
            }
        }
        
        @objc func handlePan(_ gesture: UIPanGestureRecognizer) {
            guard let view = gesture.view else { return }
            
            switch gesture.state {
            case .changed, .ended:
                let translation = gesture.translation(in: view)
                
                parent.offset = CGSize(
                    width: parent.offset.width + translation.x,
                    height: parent.offset.height + translation.y
                )
                
                gesture.setTranslation(.zero, in: view)
            default:
                break
            }
        }
    }
}
