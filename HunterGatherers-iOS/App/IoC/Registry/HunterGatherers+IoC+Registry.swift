import SwiftIoC
import Foundation
import Relux
import ReluxFeatureManagement
import ReluxRouter
import Logger
import SwiftUI
//import SwiftUIPlus
import FoundationPlus


extension HunterGatherers {
    @MainActor
    enum Registry {
        /// Our single IoC container instance.
        static let ioc = IoC(logger: IoC.Logger(enabled: false))
        
        /// Call this at app launch to configure all registrations.
        @MainActor
        static func configure() {
            registerReluxStore()
            registerReluxRootSaga()
            registerLogger()
            
            registerFeatureManagement()
            registerNavigationModule()
            registerRelux()
        }
        
        
    }
}

// resolvers
extension HunterGatherers.Registry {
    static func optionalResolveAsync<T: Sendable>(_ type: T.Type) async -> T? where T.Type: Sendable {
        await ioc.getAsync(by: type)
    }
    
    static func resolveAsync<T: Sendable>(_ type: T.Type) async -> T {
        await ioc.getAsync(by: type)!
    }

}


// MARK: - Helpers
internal extension HunterGatherers.Registry {
    @MainActor
    static func resolve<T>(_ type: T.Type) -> T {
        guard let resolved = ioc.get(by: type) else {
            fatalError("Failed to resolve \(type)")
        }
        return resolved
    }
    
    @MainActor
    static func optionalResolve<T>(_ type: T.Type) -> T? {
        ioc.get(by: type)
    }
    
    @MainActor
    static func registerRelux() {
        ioc.register(Relux.self, lifecycle: .container, resolver: Self.buildRelux)
    }
    
    private static func buildRelux() async -> Relux {
        await Relux.init(
            logger: resolve((any Relux.Logger).self),
            appStore: resolve(Relux.Store.self),
            rootSaga: .init()
        )
        .register { @MainActor in
            await resolveAsync(HunterGatherers.Navigation.Module.self)
            await resolveAsync(FeatureManagement.Module.self)
        }
    }
}


private extension HunterGatherers.Registry {
    
    @MainActor
    private static func registerReluxStore() {
        ioc.register((Relux.Store).self, lifecycle: .container) {
            Relux.Store()
        }
    }
    
    @MainActor
    private static func registerReluxRootSaga() {
        ioc.register((Relux.RootSaga).self, lifecycle: .container) {
            Relux.RootSaga()
        }
    }

    
    @MainActor
    static func registerLogger() {
        ioc.register((any Relux.Logger).self, lifecycle: .container) {
            Relux.ReluxLogger()
        }
    }
}


private extension HunterGatherers.Registry {
    @MainActor
    static func registerFeatureManagement() {
        ioc.register((any FeatureManagement.Data.IStore).self, lifecycle: .container) {
            FeatureManagement.Data.Store(keychain: .init())
        }
        
        ioc.register([FeatureManagement.Business.Model.Feature].self, lifecycle: .container) {
            FeatureManagement.Business.Model.HunterGatherersFeature
                .allCases
                .map { .init(key: $0.rawValue, label: $0.label) }
        }
        
        ioc.register(FeatureManagement.Module.self, lifecycle: .container) {
            await FeatureManagement.Module(
                store: resolve((any FeatureManagement.Data.IStore).self),
                allFeatures: resolve([FeatureManagement.Business.Model.Feature].self)
            )
        }
    }
    
    @MainActor
    static func registerNavigationModule() {
        ioc.register(HunterGatherers.Navigation.Module.self, lifecycle: .container) {
            HunterGatherers.Navigation.Module()
        }
    }
}

extension HunterGatherers {
    enum Navigation {
        @MainActor
        struct Module: Relux.Module {
            let states: [any Relux.AnyState]
            let sagas: [any Relux.Saga] = []
            
            init() {
                self.states = [
                    Relux.Navigation.ModalRouter<UI.Navigation.ModalPage>(maxPages: 4)
                ]
            }
        }
    }
}
