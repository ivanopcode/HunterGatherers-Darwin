import DeviceOrientationAPI
import Testing

@Suite("DeviceOrientation Enum Tests")
struct DeviceOrientationEnumTests {

    // MARK: - Rotation Angles

    @Test("Portrait rotation angle is zero")
    func portraitRotationAngle() {
        #expect(DeviceOrientation.portrait.rotationAngle.degrees == 0)
    }

    @Test("Landscape left rotation angle is 90 degrees")
    func landscapeLeftRotationAngle() {
        #expect(DeviceOrientation.landscapeLeft.rotationAngle.degrees == 90)
    }

    @Test("Landscape right rotation angle is -90 degrees")
    func landscapeRightRotationAngle() {
        #expect(DeviceOrientation.landscapeRight.rotationAngle.degrees == -90)
    }

    @Test("Portrait upside down rotation angle is 180 degrees")
    func portraitUpsideDownRotationAngle() {
        #expect(DeviceOrientation.portraitUpsideDown.rotationAngle.degrees == 180)
    }

    @Test("Face up rotation angle is zero")
    func faceUpRotationAngle() {
        #expect(DeviceOrientation.faceUp.rotationAngle.degrees == 0)
    }

    @Test("Face down rotation angle is zero")
    func faceDownRotationAngle() {
        #expect(DeviceOrientation.faceDown.rotationAngle.degrees == 0)
    }

    @Test("Unknown rotation angle is zero")
    func unknownRotationAngle() {
        #expect(DeviceOrientation.unknown.rotationAngle.degrees == 0)
    }

    // MARK: - Landscape Detection

    @Test("Landscape left is landscape")
    func landscapeLeftIsLandscape() {
        #expect(DeviceOrientation.landscapeLeft.isLandscape == true)
    }

    @Test("Landscape right is landscape")
    func landscapeRightIsLandscape() {
        #expect(DeviceOrientation.landscapeRight.isLandscape == true)
    }

    @Test("Portrait is not landscape")
    func portraitIsNotLandscape() {
        #expect(DeviceOrientation.portrait.isLandscape == false)
    }

    @Test("Portrait upside down is not landscape")
    func portraitUpsideDownIsNotLandscape() {
        #expect(DeviceOrientation.portraitUpsideDown.isLandscape == false)
    }

    @Test("Face up is not landscape")
    func faceUpIsNotLandscape() {
        #expect(DeviceOrientation.faceUp.isLandscape == false)
    }

    // MARK: - Portrait Detection

    @Test("Portrait is portrait")
    func portraitIsPortrait() {
        #expect(DeviceOrientation.portrait.isPortrait == true)
    }

    @Test("Portrait upside down is portrait")
    func portraitUpsideDownIsPortrait() {
        #expect(DeviceOrientation.portraitUpsideDown.isPortrait == true)
    }

    @Test("Landscape left is not portrait")
    func landscapeLeftIsNotPortrait() {
        #expect(DeviceOrientation.landscapeLeft.isPortrait == false)
    }

    @Test("Landscape right is not portrait")
    func landscapeRightIsNotPortrait() {
        #expect(DeviceOrientation.landscapeRight.isPortrait == false)
    }

    // MARK: - Flat Detection

    @Test("Face up is flat")
    func faceUpIsFlat() {
        #expect(DeviceOrientation.faceUp.isFlat == true)
    }

    @Test("Face down is flat")
    func faceDownIsFlat() {
        #expect(DeviceOrientation.faceDown.isFlat == true)
    }

    @Test("Portrait is not flat")
    func portraitIsNotFlat() {
        #expect(DeviceOrientation.portrait.isFlat == false)
    }

    @Test("Landscape left is not flat")
    func landscapeLeftIsNotFlat() {
        #expect(DeviceOrientation.landscapeLeft.isFlat == false)
    }

    // MARK: - All Cases

    @Test("All cases contains all orientations")
    func allCasesComplete() {
        let allCases = DeviceOrientation.allCases
        #expect(allCases.count == 7)
        #expect(allCases.contains(.portrait))
        #expect(allCases.contains(.portraitUpsideDown))
        #expect(allCases.contains(.landscapeLeft))
        #expect(allCases.contains(.landscapeRight))
        #expect(allCases.contains(.faceUp))
        #expect(allCases.contains(.faceDown))
        #expect(allCases.contains(.unknown))
    }

    // MARK: - Sendable

    @Test("DeviceOrientation is Sendable")
    func orientationIsSendable() async {
        let orientation: DeviceOrientation = .portrait

        // This compiles only if DeviceOrientation is Sendable
        await Task.detached {
            _ = orientation
        }.value
    }
}
