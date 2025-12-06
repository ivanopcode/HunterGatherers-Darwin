import DeviceOrientationAPI
import Relux
import Testing
@testable import DeviceOrientation

@Suite("OrientationSaga Tests", .serialized)
struct OrientationSagaTests {

    // MARK: - Test Helpers

    @MainActor
    private func makeRelux(mockService: MockOrientationService) async -> (Relux, OrientationState, OrientationSaga) {
        let relux = await Relux(
            logger: Relux.Testing.Logger(),
            appStore: Relux.Store(),
            rootSaga: Relux.RootSaga(),
            bindToShared: false
        )

        let state = OrientationState()
        let saga = OrientationSaga(service: mockService)
        let module = OrientationModule(state: state, saga: saga)

        _ = await relux.register { module }
        await saga.injectDispatcher(relux.dispatcher)

        return (relux, state, saga)
    }

    // MARK: - Start Monitoring

    @Test("Start monitoring calls service startMonitoring")
    func startMonitoringCallsService() async {
        let mockService = MockOrientationService()
        let (relux, _, _) = await makeRelux(mockService: mockService)

        await relux.dispatcher.actions {
            OrientationEffect.startMonitoring
        }

        // Give time for async operations
        try? await Task.sleep(nanoseconds: 100_000_000)

        let callCount = await mockService.startMonitoringCallCount
        #expect(callCount == 1)
    }

    @Test("Start monitoring dispatches setMonitoringActive true")
    func startMonitoringDispatchesActive() async {
        let mockService = MockOrientationService()
        let (relux, state, _) = await makeRelux(mockService: mockService)

        await relux.dispatcher.actions {
            OrientationEffect.startMonitoring
        }

        try? await Task.sleep(nanoseconds: 100_000_000)

        let isMonitoring = await MainActor.run { state.current.isMonitoring }
        #expect(isMonitoring == true)
    }

    @Test("Start monitoring dispatches orientation changes from service")
    func startMonitoringDispatchesOrientationChanges() async {
        let mockService = MockOrientationService()
        await mockService.configure(orientations: [.landscapeLeft])

        let (relux, state, _) = await makeRelux(mockService: mockService)

        await relux.dispatcher.actions {
            OrientationEffect.startMonitoring
        }

        try? await Task.sleep(nanoseconds: 200_000_000)

        let orientation = await MainActor.run { state.current.orientation }
        #expect(orientation == .landscapeLeft)
    }

    // MARK: - Stop Monitoring

    @Test("Stop monitoring calls service stopMonitoring")
    func stopMonitoringCallsService() async {
        let mockService = MockOrientationService()
        let (relux, _, _) = await makeRelux(mockService: mockService)

        await relux.dispatcher.actions {
            OrientationEffect.startMonitoring
        }
        try? await Task.sleep(nanoseconds: 50_000_000)

        await relux.dispatcher.actions {
            OrientationEffect.stopMonitoring
        }
        try? await Task.sleep(nanoseconds: 50_000_000)

        let callCount = await mockService.stopMonitoringCallCount
        #expect(callCount == 1)
    }

    @Test("Stop monitoring dispatches setMonitoringActive false")
    func stopMonitoringDispatchesInactive() async {
        let mockService = MockOrientationService()
        let (relux, state, _) = await makeRelux(mockService: mockService)

        await relux.dispatcher.actions {
            OrientationEffect.startMonitoring
        }
        try? await Task.sleep(nanoseconds: 100_000_000)

        await relux.dispatcher.actions {
            OrientationEffect.stopMonitoring
        }
        try? await Task.sleep(nanoseconds: 100_000_000)

        let isMonitoring = await MainActor.run { state.current.isMonitoring }
        #expect(isMonitoring == false)
    }

    // MARK: - Multiple Orientation Changes

    @Test("Saga dispatches multiple orientation changes")
    func sagaDispatchesMultipleOrientationChanges() async {
        let mockService = MockOrientationService()
        await mockService.configure(orientations: [.portrait, .landscapeLeft, .landscapeRight])

        let (relux, state, _) = await makeRelux(mockService: mockService)

        await relux.dispatcher.actions {
            OrientationEffect.startMonitoring
        }

        try? await Task.sleep(nanoseconds: 300_000_000)

        let orientation = await MainActor.run { state.current.orientation }
        #expect(orientation == .landscapeRight)
    }

    // MARK: - Multiple Start Calls

    @Test("Multiple start calls restart monitoring")
    func multipleStartCallsRestartMonitoring() async {
        let mockService = MockOrientationService()
        let (relux, _, _) = await makeRelux(mockService: mockService)

        await relux.dispatcher.actions {
            OrientationEffect.startMonitoring
        }
        try? await Task.sleep(nanoseconds: 50_000_000)

        await relux.dispatcher.actions {
            OrientationEffect.startMonitoring
        }
        try? await Task.sleep(nanoseconds: 50_000_000)

        let callCount = await mockService.startMonitoringCallCount
        #expect(callCount == 2)
    }
}
