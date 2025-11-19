import SwiftUI
import ReluxFeatureManagement
import Relux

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
			Text("Hello World")
		}
	}
}
