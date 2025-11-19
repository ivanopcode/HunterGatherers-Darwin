import Testing
@testable import HunterGatherersCore

@Suite("Core smoke tests")
struct CoreTests {
    @Test
    func directionRotation() {
        #expect(Direction.north.rotated(by: .degrees90) == .east)
        #expect(Direction.west.rotated(by: .degrees180) == .east)
    }
}
