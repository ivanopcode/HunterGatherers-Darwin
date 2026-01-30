import Foundation

public enum ActionLogExport {
    public static func minimalText(logs: [LogEntry]) -> String {
        guard !logs.isEmpty else { return "" }

        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

        return logs
            .reversed()
            .map { log in
                var line = "\(formatter.string(from: log.timestamp)) [\(log.category.exportName)]"
                if let relatedPlayer = log.relatedPlayer {
                    line += " [\(relatedPlayer)]"
                }
                line += " \(log.message)"

                if let detail = log.detail, !detail.isEmpty {
                    line += "\n\(detail)"
                }

                return line
            }
            .joined(separator: "\n\n")
    }
}

public extension LogEntry.LogCategory {
    var exportName: String {
        switch self {
        case .placement: return "placement"
        case .meeple: return "meeple"
        case .scoring: return "scoring"
        case .system: return "system"
        }
    }
}
