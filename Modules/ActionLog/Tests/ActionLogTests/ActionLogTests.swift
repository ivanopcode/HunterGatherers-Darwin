import XCTest
@testable import ActionLog

final class ActionLogTests: XCTestCase {
    func testMinimalExport_emptyLogs_returnsEmptyString() {
        XCTAssertEqual(ActionLogExport.minimalText(logs: []), "")
    }

    func testMinimalExport_includesRequiredFieldsAndNewestFirst() {
        let oldDate = Date(timeIntervalSince1970: 0)
        let newDate = Date(timeIntervalSince1970: 1)

        let oldLog = LogEntry(
            timestamp: oldDate,
            category: .placement,
            message: "Placed tile"
        )
        let newLog = LogEntry(
            timestamp: newDate,
            category: .scoring,
            message: "Scored points",
            detail: "Detail line",
            relatedPlayer: "Blue"
        )

        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

        let expected = [
            "\(formatter.string(from: newDate)) [scoring] [Blue] Scored points\nDetail line",
            "\(formatter.string(from: oldDate)) [placement] Placed tile"
        ].joined(separator: "\n\n")

        XCTAssertEqual(ActionLogExport.minimalText(logs: [oldLog, newLog]), expected)
    }
}
