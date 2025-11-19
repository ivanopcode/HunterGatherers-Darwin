import Foundation
import Relux
import HunterGatherersCore

public struct GameLoopModule: Relux.Module {
    public let states: [any Relux.AnyState]
    public let sagas: [any Relux.Saga]

    public init(
        state: GameState = GameState(),
        saga: GameLoopSaga = GameLoopSaga()
    ) {
        self.states = [state]
        self.sagas = [saga]
    }
}
