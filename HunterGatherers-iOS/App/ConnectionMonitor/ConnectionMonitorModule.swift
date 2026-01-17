import Relux
import ConnectionMonitor

@MainActor
struct ConnectionMonitorModule: Relux.Module {
    let states: [any Relux.AnyState]
    let sagas: [any Relux.Saga]

    init(
        state: ConnectionMonitor.State,
        saga: ConnectionMonitor.ConnectionMonitorSaga
    ) {
        self.states = [state]
        self.sagas = [saga]
    }
}

