import ActionLog
import Foundation

enum ActionLogExportService {
    static func exportMinimal(logs: [LogEntry]) throws -> URL {
        let directory = try exportDirectory()
        let filename = "action-log-minimal-\(timestamp()).txt"
        let url = directory.appendingPathComponent(filename)

        let payload = ActionLogExport.minimalText(logs: logs)
        guard let data = payload.data(using: .utf8, allowLossyConversion: false) else {
            throw ExportError.failedToEncodeUTF8
        }
        try data.write(to: url, options: .atomic)

        return url
    }

    private static func exportDirectory() throws -> URL {
        let base = try FileManager.default.url(for: .cachesDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        let directory = base.appendingPathComponent("ActionLogExports", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    private static func timestamp() -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        return formatter.string(from: Date())
    }

    enum ExportError: Error {
        case failedToEncodeUTF8
    }
}
