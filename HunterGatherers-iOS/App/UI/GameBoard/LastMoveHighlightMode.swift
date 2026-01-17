import Foundation
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

extension UI.GameBoard {
    enum LastMoveHighlightMode: Int, CaseIterable, Identifiable, Sendable {
        case off = 0
        case all = 1
        case single = 2

        var id: Int { rawValue }

        var next: LastMoveHighlightMode {
            switch self {
            case .off: return .all
            case .all: return .single
            case .single: return .off
            }
        }

        var systemImageName: String {
            switch self {
            case .off:
                return Self.firstAvailableSystemImageName(["sparkles.slash", "eye.slash", "sparkles"])
            case .all:
                return Self.firstAvailableSystemImageName(["sparkles.rectangle.stack", "square.stack.3d.up.fill", "square.on.square"])
            case .single:
                return Self.firstAvailableSystemImageName(["sparkles.square.fill", "sparkles", "circle.dotted"])
            }
        }

        var accessibilityLabel: String {
            switch self {
            case .off:
                return "Last move highlights off"
            case .all:
                return "Show all last move highlights"
            case .single:
                return "Show last move highlights one at a time"
            }
        }

        private static func firstAvailableSystemImageName(_ candidates: [String]) -> String {
            #if canImport(UIKit)
            for name in candidates {
                if UIImage(systemName: name) != nil {
                    return name
                }
            }
            #elseif canImport(AppKit)
            for name in candidates {
                if NSImage(systemSymbolName: name, accessibilityDescription: nil) != nil {
                    return name
                }
            }
            #endif

            return candidates.first ?? "questionmark.circle"
        }
    }
}
