import Foundation

public enum RenderMode: String, CaseIterable, Identifiable {
    case skeleton = "Skeleton"
    case assets = "Assets"
    
    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .skeleton: return "Trail Map"
        case .assets: return "Living Lands"
        }
    }
}
