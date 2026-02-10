import SwiftUI
import UIKit

struct BoardGestureView: UIViewRepresentable {
    @Binding var zoom: CGFloat
    @Binding var offset: CGSize
    @Binding var doubleTapDragZoomDirection: UI.GameBoard.DoubleTapDragZoomDirection
    
    // Zoom limits matching the original GameBoardView logic
    private let minZoom: CGFloat = 0.25
    private let maxZoom: CGFloat = 4.0
    private let doubleTapDragZoomPointsPerDoubling: CGFloat = 200
    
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

        let doubleTapDragZoom = DoubleTapDragZoomGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handleDoubleTapDragZoom)
        )
        doubleTapDragZoom.delegate = context.coordinator
        view.addGestureRecognizer(doubleTapDragZoom)
        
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
        private var zoomDragState: ZoomDragState?
        
        init(_ parent: BoardGestureView) {
            self.parent = parent
        }

        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            if gestureRecognizer is UIPanGestureRecognizer, zoomDragState != nil {
                return false
            }

            return true
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
            return true
        }
        
        @objc func handlePinch(_ gesture: UIPinchGestureRecognizer) {
            guard let view = gesture.view else { return }
            
            switch gesture.state {
            case .began:
                zoomDragState = nil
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
                guard zoomDragState == nil else {
                    gesture.setTranslation(.zero, in: view)
                    return
                }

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

        @objc func handleDoubleTapDragZoom(_ gesture: DoubleTapDragZoomGestureRecognizer) {
            guard let view = gesture.view else { return }

            switch gesture.state {
            case .began:
                zoomDragState = ZoomDragState(
                    startZoom: parent.zoom,
                    startOffset: parent.offset,
                    startLocation: gesture.currentLocation
                )

            case .changed:
                guard let zoomDragState else { return }

                let location = gesture.currentLocation
                let deltaY = location.y - zoomDragState.startLocation.y

                // Match the user's preferred direction mapping (Apple Maps vs Google Maps).
                let scale = GameBoardDoubleTapDragZoomLogic.zoomScale(
                    deltaY: deltaY,
                    direction: parent.doubleTapDragZoomDirection,
                    pointsPerDoubling: parent.doubleTapDragZoomPointsPerDoubling
                )

                var newZoom = zoomDragState.startZoom * scale
                newZoom = max(parent.minZoom, min(parent.maxZoom, newZoom))

                let effectiveScale = newZoom / zoomDragState.startZoom
                let viewCenter = CGPoint(x: view.bounds.midX, y: view.bounds.midY)

                // Keep the original double-tap location anchored as zoom changes.
                let startOrigin = CGPoint(
                    x: viewCenter.x + zoomDragState.startOffset.width,
                    y: viewCenter.y + zoomDragState.startOffset.height
                )
                let startVector = CGPoint(
                    x: zoomDragState.startLocation.x - startOrigin.x,
                    y: zoomDragState.startLocation.y - startOrigin.y
                )
                let newVector = CGPoint(
                    x: startVector.x * effectiveScale,
                    y: startVector.y * effectiveScale
                )
                let newOrigin = CGPoint(
                    x: zoomDragState.startLocation.x - newVector.x,
                    y: zoomDragState.startLocation.y - newVector.y
                )

                parent.zoom = newZoom
                parent.offset = CGSize(
                    width: newOrigin.x - viewCenter.x,
                    height: newOrigin.y - viewCenter.y
                )

            case .ended, .cancelled, .failed:
                zoomDragState = nil

            default:
                break
            }
        }

        private struct ZoomDragState {
            let startZoom: CGFloat
            let startOffset: CGSize
            let startLocation: CGPoint
        }
    }

    /// Recognizes a "double-tap, hold, then drag" gesture (like Maps zoom).
    ///
    /// `UILongPressGestureRecognizer(numberOfTapsRequired: 2, minimumPressDuration: 0)` looks like it should work,
    /// but in practice it's easy to miss `.changed` updates (often only `.began/.ended` fire). This custom recognizer
    /// begins on the second tap's touch-down and stays active while the finger drags.
    final class DoubleTapDragZoomGestureRecognizer: UIGestureRecognizer {
        private enum Phase {
            case idle
            case trackingFirstTap(startTime: TimeInterval, startLocation: CGPoint)
            case awaitingSecondTap(firstTapEndTime: TimeInterval, firstTapLocation: CGPoint)
            case zooming
        }

        var currentLocation: CGPoint = .zero

        private var phase: Phase = .idle

        // Tuned for "feel" rather than strict tap semantics.
        private let maxTapDuration: TimeInterval = 0.30
        private let maxInterTapInterval: TimeInterval = 0.40
        private let maxTapMovement: CGFloat = 24
        private let maxDistanceBetweenTaps: CGFloat = 44

        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
            guard touches.count == 1, let touch = touches.first, let view else {
                state = .failed
                return
            }

            guard (event.allTouches?.count ?? 0) == 1 else {
                // Multi-touch should be handled by pinch.
                state = .failed
                return
            }

            let location = touch.location(in: view)
            currentLocation = location
            let timestamp = touch.timestamp

            switch phase {
            case .idle:
                phase = .trackingFirstTap(startTime: timestamp, startLocation: location)

            case let .awaitingSecondTap(firstTapEndTime, firstTapLocation):
                let dt = timestamp - firstTapEndTime
                let distance = hypot(location.x - firstTapLocation.x, location.y - firstTapLocation.y)

                if dt <= maxInterTapInterval, distance <= maxDistanceBetweenTaps {
                    phase = .zooming
                    state = .began
                } else {
                    // Treat as a new first tap attempt.
                    phase = .trackingFirstTap(startTime: timestamp, startLocation: location)
                }

            case .trackingFirstTap:
                // A second finger down / re-entrant touches begin shouldn't happen for a 1-touch gesture.
                state = .failed

            case .zooming:
                state = .failed
            }
        }

        override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
            guard touches.count == 1, let touch = touches.first, let view else {
                state = .failed
                return
            }

            guard (event.allTouches?.count ?? 0) == 1 else {
                state = .failed
                return
            }

            let location = touch.location(in: view)
            currentLocation = location

            switch phase {
            case let .trackingFirstTap(_, startLocation):
                let movement = hypot(location.x - startLocation.x, location.y - startLocation.y)
                if movement > maxTapMovement {
                    state = .failed
                }

            case .zooming:
                if state == .began {
                    state = .changed
                } else if state == .changed {
                    // keep sending updates
                    state = .changed
                }

            case .idle, .awaitingSecondTap:
                break
            }
        }

        override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
            guard touches.count == 1, let touch = touches.first, let view else {
                state = .failed
                return
            }

            let location = touch.location(in: view)
            currentLocation = location
            let timestamp = touch.timestamp

            switch phase {
            case let .trackingFirstTap(startTime, startLocation):
                let duration = timestamp - startTime
                let movement = hypot(location.x - startLocation.x, location.y - startLocation.y)

                if duration <= maxTapDuration, movement <= maxTapMovement {
                    phase = .awaitingSecondTap(firstTapEndTime: timestamp, firstTapLocation: location)
                } else {
                    state = .failed
                }

            case .zooming:
                if state == .began || state == .changed {
                    state = .ended
                } else {
                    state = .failed
                }

            case .awaitingSecondTap, .idle:
                state = .failed
            }
        }

        override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
            if state == .began || state == .changed {
                state = .cancelled
            } else {
                state = .failed
            }
        }

        override func reset() {
            phase = .idle
            currentLocation = .zero
        }
    }
}
