import Testing
import CoreGraphics
import HunterGatherersCore
@testable import TundraClans

/// Slots are ordered clockwise around the tile, so on the south/east edges the "left"
/// slot is not on the screen-left side. These pin `slotRectangle` to the canonical
/// positions from `slotPoint` (regression: east/south left/right were swapped).
@Suite("GameBoardLogic slot rectangles")
struct GameBoardSlotRectangleTests {
    private let base = CGRect(x: 0, y: 0, width: 90, height: 90)

    @Test("Each slot rectangle contains its canonical slot point")
    func slotRectanglesContainSlotPoints() {
        for slot in EdgeSlot.allCases {
            let rect = GameBoardLogic.slotRectangle(slot: slot, baseRect: base)
            let point = GameBoardLogic.slotPoint(slot, in: base)
            // The slot point sits on the tile border; test against a slightly inset probe
            // pulled toward the tile center so `contains` is unambiguous.
            let probe = CGPoint(
                x: point.x + (base.midX - point.x) * 0.05,
                y: point.y + (base.midY - point.y) * 0.05
            )
            #expect(rect.contains(probe), "slot \(slot) rect \(rect) misses its slot point \(point)")
        }
    }

    @Test("South and east edge thirds follow the clockwise slot order")
    func southAndEastThirds() {
        // thirdW/H = 30 for a 90pt tile.
        #expect(GameBoardLogic.slotRectangle(slot: .sLeft, baseRect: base).minX == 60)
        #expect(GameBoardLogic.slotRectangle(slot: .sRight, baseRect: base).minX == 0)
        #expect(GameBoardLogic.slotRectangle(slot: .eLeft, baseRect: base).minY == 0)
        #expect(GameBoardLogic.slotRectangle(slot: .eRight, baseRect: base).minY == 60)
    }
}
