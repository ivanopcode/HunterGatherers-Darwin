import SwiftUI
import Relux
import HunterGatherersGameLoop

enum EntryPoint {}

extension EntryPoint {
    struct ContentContainer: View {
        var body: some View {
            ContentView()
        }
    }
}

extension EntryPoint {
    struct ContentView: View {
        var body: some View {
            UI.GameBoard.Container()
                .task {
                    await EntryPoint.bootstrapDemoGame()
                }
        }
    }
}
