import SwiftUI
import HunterGatherersCore
import HunterGatherersGameLoop
import DeviceOrientationAPI

extension UI.GameBoard {
    struct GameSheetView: View {
        @ObservedObject var state: GameBoardState
        let orientation: DeviceOrientation

        var body: some View {
            VStack(spacing: 0) {
                sheetHandle
                    .padding(.top, 8)
                    .padding(.bottom, 4)

                if state.isSetupPhase {
                    PlayerSetupContainer(state: state, orientation: orientation)
                } else {
                    GameHUDView(state: state)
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
