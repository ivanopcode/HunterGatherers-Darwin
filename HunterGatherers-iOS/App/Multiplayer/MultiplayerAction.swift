import Foundation
import Relux
import MultiplayerCore

enum MultiplayerAction: Relux.Action {
    case setSnapshot(MultiplayerSnapshot)
    case setLastError(String?)
    case setActiveTransport(MultiplayerTransportSelection)
}
