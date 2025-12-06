import Combine
import DeviceOrientationAPI
import Relux
import Testing
@testable import DeviceOrientation

@Suite("OrientationState Tests")
@MainActor
struct OrientationStateTests {

    // MARK: - Initial State

    @Test("Initial state has portrait orientation")
    func initialOrientation() async {
        let state = OrientationState()
        #expect(state.current.orientation == .portrait)
    }

    @Test("Initial state is not monitoring")
    func initialMonitoringState() async {
        let state = OrientationState()
        #expect(state.current.isMonitoring == false)
    }

    @Test("Initial snapshot rotation angle is zero")
    func initialRotationAngle() async {
        let state = OrientationState()
        #expect(state.current.rotationAngle.degrees == 0)
    }

    // MARK: - Reducer: OrientationChanged

    @Test("Reducer updates orientation on orientationChanged action")
    func reducerUpdatesOrientation() async {
        let state = OrientationState()

        await state.reduce(with: OrientationAction.orientationChanged(.landscapeLeft))

        #expect(state.current.orientation == .landscapeLeft)
    }

    @Test("Reducer updates orientation to all types")
    func reducerUpdatesAllOrientations() async {
        let state = OrientationState()

        for orientation in DeviceOrientation.allCases {
            await state.reduce(with: OrientationAction.orientationChanged(orientation))
            #expect(state.current.orientation == orientation)
        }
    }

    // MARK: - Reducer: SetMonitoringActive

    @Test("Reducer sets monitoring active to true")
    func reducerSetsMonitoringActive() async {
        let state = OrientationState()

        await state.reduce(with: OrientationAction.setMonitoringActive(true))

        #expect(state.current.isMonitoring == true)
    }

    @Test("Reducer sets monitoring active to false")
    func reducerSetsMonitoringInactive() async {
        let state = OrientationState()
        await state.reduce(with: OrientationAction.setMonitoringActive(true))

        await state.reduce(with: OrientationAction.setMonitoringActive(false))

        #expect(state.current.isMonitoring == false)
    }

    // MARK: - Snapshot Computed Properties

    @Test("Snapshot rotation angle is correct for landscape left")
    func rotationAngleLandscapeLeft() async {
        let state = OrientationState()
        await state.reduce(with: OrientationAction.orientationChanged(.landscapeLeft))

        #expect(state.current.rotationAngle.degrees == 90)
    }

    @Test("Snapshot rotation angle is correct for landscape right")
    func rotationAngleLandscapeRight() async {
        let state = OrientationState()
        await state.reduce(with: OrientationAction.orientationChanged(.landscapeRight))

        #expect(state.current.rotationAngle.degrees == -90)
    }

    @Test("Snapshot rotation angle is correct for portrait upside down")
    func rotationAnglePortraitUpsideDown() async {
        let state = OrientationState()
        await state.reduce(with: OrientationAction.orientationChanged(.portraitUpsideDown))

        #expect(state.current.rotationAngle.degrees == 180)
    }

    @Test("Snapshot isLandscape is true for landscape orientations")
    func isLandscapeTrue() async {
        let state = OrientationState()

        await state.reduce(with: OrientationAction.orientationChanged(.landscapeLeft))
        #expect(state.current.isLandscape == true)

        await state.reduce(with: OrientationAction.orientationChanged(.landscapeRight))
        #expect(state.current.isLandscape == true)
    }

    @Test("Snapshot isLandscape is false for portrait orientations")
    func isLandscapeFalse() async {
        let state = OrientationState()

        await state.reduce(with: OrientationAction.orientationChanged(.portrait))
        #expect(state.current.isLandscape == false)

        await state.reduce(with: OrientationAction.orientationChanged(.portraitUpsideDown))
        #expect(state.current.isLandscape == false)
    }

    @Test("Snapshot isPortrait is true for portrait orientations")
    func isPortraitTrue() async {
        let state = OrientationState()

        await state.reduce(with: OrientationAction.orientationChanged(.portrait))
        #expect(state.current.isPortrait == true)

        await state.reduce(with: OrientationAction.orientationChanged(.portraitUpsideDown))
        #expect(state.current.isPortrait == true)
    }

    @Test("Snapshot isPortrait is false for landscape orientations")
    func isPortraitFalse() async {
        let state = OrientationState()

        await state.reduce(with: OrientationAction.orientationChanged(.landscapeLeft))
        #expect(state.current.isPortrait == false)
    }

    // MARK: - Cleanup

    @Test("Cleanup resets state to defaults")
    func cleanupResetsState() async {
        let state = OrientationState()
        await state.reduce(with: OrientationAction.orientationChanged(.landscapeLeft))
        await state.reduce(with: OrientationAction.setMonitoringActive(true))

        await state.cleanup()

        #expect(state.current.orientation == .portrait)
        #expect(state.current.isMonitoring == false)
    }

    // MARK: - Ignores Unrelated Actions

    @Test("Reducer ignores unrelated actions")
    func reducerIgnoresUnrelatedActions() async {
        let state = OrientationState()
        let initialSnapshot = state.current

        // Create a mock unrelated action
        struct UnrelatedAction: Relux.Action {}
        await state.reduce(with: UnrelatedAction())

        #expect(state.current == initialSnapshot)
    }

    // MARK: - Publisher

    @Test("Publisher emits snapshots on state changes")
    func publisherEmitsSnapshots() async {
        let state = OrientationState()
        var receivedSnapshots: [OrientationSnapshot] = []
        var cancellables = Set<AnyCancellable>()

        state.publisher
            .sink { receivedSnapshots.append($0) }
            .store(in: &cancellables)

        await state.reduce(with: OrientationAction.orientationChanged(.landscapeLeft))

        // Give time for publisher to emit
        try? await Task.sleep(nanoseconds: 50_000_000)

        #expect(receivedSnapshots.contains { $0.orientation == .landscapeLeft })
    }

    // MARK: - Protocol Conformance

    @Test("State conforms to OrientationStateProtocol")
    func stateConformsToProtocol() async {
        let state = OrientationState()
        let protocolState: any OrientationStateProtocol = state

        #expect(protocolState.current.orientation == .portrait)
    }
}
