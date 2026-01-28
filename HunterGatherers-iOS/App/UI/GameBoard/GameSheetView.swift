import SwiftUI
import HunterGatherersCore
import HunterGatherersGameLoop
import DeviceOrientationAPI

extension UI.GameBoard {
    struct GameSheetView: View {
        @ObservedObject var state: GameBoardState
        let orientation: DeviceOrientation
        let isInputEnabled: Bool
        let shouldShowMeepleActions: Bool
        let multiplayerHUD: MultiplayerHUDInfo?
        let onEndMatch: () -> Void
        let onLeaveSession: () -> Void
        let onForceResync: () -> Void
        let onPlaceMeeple: (MeeplePlacementRequest) -> Void
        let onPlaceHut: (HutPlacementRequest) -> Void
        let onPassMeepleAction: () -> Void
        let onReturnMeeple: (ShamanTarget) -> Void
        let onFoldSheet: () -> Void
        let onRequestSheetDetent: (PresentationDetent) -> Void

        var body: some View {
            VStack(spacing: 0) {
                sheetHandle
                    .padding(.top, 8)
                    .padding(.bottom, 4)

                if state.isSetupPhase {
                    PlayerSetupContainer(
                        state: state,
                        orientation: orientation,
                        onRequestSheetDetent: onRequestSheetDetent
                    )
                } else {
                    GameHUDView(
                        state: state,
                        isInputEnabled: isInputEnabled,
                        shouldShowMeepleActions: shouldShowMeepleActions,
                        multiplayerHUD: multiplayerHUD,
                        onEndMatch: onEndMatch,
                        onLeaveSession: onLeaveSession,
                        onForceResync: onForceResync,
                        onPlaceMeeple: onPlaceMeeple,
                        onPlaceHut: onPlaceHut,
                        onPassMeepleAction: onPassMeepleAction,
                        onReturnMeeple: onReturnMeeple,
                        onFoldSheet: onFoldSheet
                    )
                }
            }
            .background(.ultraThinMaterial)
        }

        private var sheetHandle: some View {
            Capsule()
                .fill(Color.secondary.opacity(0.5))
                .frame(width: 36, height: 5)
        }
    }
}
