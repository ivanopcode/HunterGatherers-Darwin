import SwiftUI
import SwiftUIRelux
import Relux
import Logger
import Foundation
import DeviceOrientationAPI
import ConnectionMonitor

@main
@MainActor
struct HunterGatherers: App {

    init() {
        HunterGatherers.Registry.configure()
    }

    var body: some Scene {
        WindowGroup {
            if isRunningUnitTests {
                Color.clear
                    .ignoresSafeArea()
            } else {
            Relux.Resolver(
                splash: splash,
                content: appContent,
                resolver: resolveModules
            )
            }

        }
    }

    private func splash() -> some View {
        UI.Splash()
    }

    private func appContent(relux: Relux) -> some View {
        // now relux is ready, we can use it strait forward
        EntryPoint.ContentContainer()
    }

    private func resolveModules() async -> Relux {
        let relux = await Registry.resolveAsync(Relux.self)
        await setupAppContext()
        return relux
    }

    /// Effects we want to process before main ui appears.
    /// We should not dispatch any actions taking long to finish,
    /// Only task which are absolutely necessary, and not from main business domain
    private func setupAppContext() async {
        // Start orientation monitoring
        await actions {
            OrientationEffect.startMonitoring
        }

        // Start network monitoring (NWPathMonitor) to observe connectivity changes.
        await actions {
            ConnectionMonitor.SideEffect.startNetworkMonitor
        }

        // Start listening for SharePlay sessions so invited devices join automatically.
        await actions {
            MultiplayerEffect.startSharePlayListening
        }
    }

    private var isRunningUnitTests: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }
}

extension UI {
    struct Splash: View {
        var body: some View {
            #if os(iOS)
            ProgressView()
                .navigationBarBackButtonHidden()
                .navigationBarHidden(true)
            #else
            // macOS has no navigation bar chrome to hide.
            ProgressView()
            #endif
        }
    }
}
