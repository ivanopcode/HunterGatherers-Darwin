import SwiftUI
import Relux

extension UI.GameBoard {
    struct Container: Relux.UI.Container {
        @EnvironmentObject private var state: GameBoardState

        var body: some SwiftUI.View {
            View(state: state)
                .ignoresSafeArea()
        }
    }
}
