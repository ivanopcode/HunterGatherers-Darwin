import SwiftUI
import ReluxFeatureManagement
import SwiftUIRelux
import Relux
import Logger

@main
@MainActor
struct HunterGatherers: App {
    
    
    init() {
        HunterGatherers.Registry.configure()
    }
    
    var body: some Scene {
        WindowGroup {
            Relux.Resolver(
                splash: splash,
                content: appContent,
                resolver: resolveModules
            )
            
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
        await actions(.concurrently) {
            FeatureManagement.Business.Effect.obtainEnabledFeatures
        }
    }
}

extension UI {
    struct Splash: View {
        var body: some View {
            ProgressView()
                .navigationBarBackButtonHidden()
                .navigationBarHidden(true)
        }
    }
}
