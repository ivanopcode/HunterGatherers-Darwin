import Foundation

public enum RenderMode: String, CaseIterable, Identifiable {
    case skeleton = "Skeleton"
    case assets = "Assets"
    
    public var id: String { rawValue }
}
