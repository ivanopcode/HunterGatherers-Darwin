import SwiftUI
import Relux
import HunterGatherersGameLoop
import DeviceOrientationAPI
import SwiftUIRelux

extension UI.GameBoard {
    struct Container: Relux.UI.Container {
        @EnvironmentObject private var state: GameBoardState
        @EnvironmentObject private var orientationObserver: OrientationObserver
        @State private var isSheetPresented: Bool = true

        var body: some SwiftUI.View {
            BoardView(state: state)
                .ignoresSafeArea()
                .sheet(isPresented: $isSheetPresented) {
                    GameSheetView(state: state, orientationSnapshot: orientationObserver.value)
                        .presentationDetents(state.availableDetents, selection: $state.sheetDetent)
                        .presentationDragIndicator(.hidden)
                        .presentationBackgroundInteraction(.enabled)
                        .interactiveDismissDisabled(true)
                }
                .onChange(of: state.phase) { _, newPhase in
                    if newPhase == .meepleAction {
                        let optionCount = state.meepleHighlights.anchors.count
                        let detent = PresentationDetent.fraction(SheetDetent.meepleActionFraction(optionCount: optionCount))
                        withAnimation(.easeInOut(duration: 0.3)) {
                            state.sheetDetent = detent
                            state.focusCoordinate = state.meepleHighlights.tileCoordinate
                        }
                    }
                }
        }
    }
}
