import SwiftUI
import Relux

extension UI.GameBoard {
    struct Container: Relux.UI.Container {
        @EnvironmentObject private var state: GameBoardState
        @State private var isSheetPresented: Bool = true

        var body: some SwiftUI.View {
            BoardView(state: state)
                .ignoresSafeArea()
                .sheet(isPresented: $isSheetPresented) {
                    GameSheetView(state: state)
                        .presentationDetents(state.availableDetents, selection: $state.sheetDetent)
                        .presentationDragIndicator(.hidden)
                        .presentationBackgroundInteraction(.enabled(upThrough: .fraction(SheetDetent.peekFraction)))
                        .interactiveDismissDisabled(true)
                }
        }
    }
}
