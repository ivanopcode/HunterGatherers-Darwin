import Foundation

public enum TileDatabaseMode: String, CaseIterable, Identifiable {
    case legacy = "Legacy (db)"
    case new = "New (db_new)"
    
    public var id: String { rawValue }
    
    public var filename: String {
        switch self {
        case .legacy: return "tile_db"
        case .new: return "tile_db_new"
        }
    }
}
