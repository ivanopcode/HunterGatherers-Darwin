import HunterGatherersCore

extension Coordinate: Comparable {
    public static func < (lhs: Coordinate, rhs: Coordinate) -> Bool {
        if lhs.y == rhs.y { return lhs.x < rhs.x }
        return lhs.y > rhs.y // higher y first
    }
}
