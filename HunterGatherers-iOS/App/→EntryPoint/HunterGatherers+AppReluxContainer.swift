import SwiftUI
import Relux

@MainActor
final class ReluxContainer: ObservableObject {
    private(set) var relux: Relux!
    
    init(
        relux: Relux
    ) {
        self.relux = relux
    }
}
