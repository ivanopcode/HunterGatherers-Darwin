import Foundation
import Relux

@MainActor
struct MultiplayerModule: Relux.Module {
    let states: [any Relux.AnyState]
    let sagas: [any Relux.Saga]

    init(
        state: MultiplayerState,
        saga: MultiplayerSaga
    ) {
        self.states = [state]
        self.sagas = [saga]
    }
}

