import SwiftUI
import Relux
import ReluxFeatureManagement

@MainActor
final class ReluxContainer: ObservableObject {
    private(set) var relux: Relux!
    
    init(
        relux: Relux
    ) {
        self.relux = relux
    }
}
