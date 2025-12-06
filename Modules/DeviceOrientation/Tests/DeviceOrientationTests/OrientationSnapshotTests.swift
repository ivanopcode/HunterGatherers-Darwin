import DeviceOrientationAPI
import Testing

@Suite("OrientationSnapshot Tests")
struct OrientationSnapshotTests {

    // MARK: - Initialization

    @Test("Snapshot initializes with provided values")
    func snapshotInitialization() {
        let snapshot = OrientationSnapshot(orientation: .landscapeLeft, isMonitoring: true)

        #expect(snapshot.orientation == .landscapeLeft)
        #expect(snapshot.isMonitoring == true)
    }

    @Test("Initial snapshot has portrait and not monitoring")
    func initialSnapshot() {
        let snapshot = OrientationSnapshot.initial

        #expect(snapshot.orientation == .portrait)
        #expect(snapshot.isMonitoring == false)
    }

    // MARK: - Computed Properties

    @Test("Rotation angle is derived from orientation")
    func rotationAngleDerived() {
        let snapshot = OrientationSnapshot(orientation: .landscapeLeft, isMonitoring: false)
        #expect(snapshot.rotationAngle.degrees == 90)

        let snapshot2 = OrientationSnapshot(orientation: .landscapeRight, isMonitoring: false)
        #expect(snapshot2.rotationAngle.degrees == -90)
    }

    @Test("isLandscape is derived from orientation")
    func isLandscapeDerived() {
        let landscape = OrientationSnapshot(orientation: .landscapeLeft, isMonitoring: false)
        #expect(landscape.isLandscape == true)

        let portrait = OrientationSnapshot(orientation: .portrait, isMonitoring: false)
        #expect(portrait.isLandscape == false)
    }

    @Test("isPortrait is derived from orientation")
    func isPortraitDerived() {
        let portrait = OrientationSnapshot(orientation: .portrait, isMonitoring: false)
        #expect(portrait.isPortrait == true)

        let landscape = OrientationSnapshot(orientation: .landscapeLeft, isMonitoring: false)
        #expect(landscape.isPortrait == false)
    }

    @Test("isFlat is derived from orientation")
    func isFlatDerived() {
        let faceUp = OrientationSnapshot(orientation: .faceUp, isMonitoring: false)
        #expect(faceUp.isFlat == true)

        let portrait = OrientationSnapshot(orientation: .portrait, isMonitoring: false)
        #expect(portrait.isFlat == false)
    }

    // MARK: - Equatable

    @Test("Snapshots with same values are equal")
    func snapshotsEqual() {
        let snapshot1 = OrientationSnapshot(orientation: .portrait, isMonitoring: true)
        let snapshot2 = OrientationSnapshot(orientation: .portrait, isMonitoring: true)

        #expect(snapshot1 == snapshot2)
    }

    @Test("Snapshots with different orientation are not equal")
    func snapshotsDifferentOrientation() {
        let snapshot1 = OrientationSnapshot(orientation: .portrait, isMonitoring: true)
        let snapshot2 = OrientationSnapshot(orientation: .landscapeLeft, isMonitoring: true)

        #expect(snapshot1 != snapshot2)
    }

    @Test("Snapshots with different monitoring state are not equal")
    func snapshotsDifferentMonitoring() {
        let snapshot1 = OrientationSnapshot(orientation: .portrait, isMonitoring: true)
        let snapshot2 = OrientationSnapshot(orientation: .portrait, isMonitoring: false)

        #expect(snapshot1 != snapshot2)
    }

    // MARK: - Sendable

    @Test("OrientationSnapshot is Sendable")
    func snapshotIsSendable() async {
        let snapshot = OrientationSnapshot(orientation: .portrait, isMonitoring: true)

        await Task.detached {
            _ = snapshot
        }.value
    }
}
