import Foundation

public struct BoardTile: Sendable {
    public let instance: TileInstance
    public let definition: TileDefinition

    public init(instance: TileInstance, definition: TileDefinition) {
        self.instance = instance
        self.definition = definition
    }

    public func rotatedEdges() -> TileDefinition.EdgeMap {
        instance.rotatedEdges(from: definition)
    }

    public func terrain(at direction: Direction) -> TerrainType? {
        rotatedEdges()[direction]
    }
}

public struct BoardSnapshot: Sendable {
    private var tiles: [Coordinate: BoardTile]

    public init(tiles: [Coordinate: BoardTile] = [:]) {
        self.tiles = tiles
    }

    public var isEmpty: Bool { tiles.isEmpty }

    public func tile(at coordinate: Coordinate) -> BoardTile? {
        tiles[coordinate]
    }

    public mutating func place(_ tile: BoardTile) {
        tiles[tile.instance.coordinate] = tile
    }

    public func placing(_ tile: BoardTile) -> BoardSnapshot {
        var copy = self
        copy.place(tile)
        return copy
    }

    public func neighbors(of coordinate: Coordinate) -> [Direction: BoardTile] {
        var result: [Direction: BoardTile] = [:]
        for direction in Direction.cardinals {
            let neighbor = coordinate.neighbor(in: direction)
            if let tile = tiles[neighbor] {
                result[direction] = tile
            }
        }
        return result
    }

    public var tilesMap: [Coordinate: BoardTile] {
        tiles
    }

    /// Returns the empty coordinates directly adjacent to at least one placed tile.
    public var openCoordinates: Set<Coordinate> {
        var open: Set<Coordinate> = []
        for (coordinate, _) in tiles {
            for direction in Direction.cardinals {
                let candidate = coordinate.neighbor(in: direction)
                if tiles[candidate] == nil {
                    open.insert(candidate)
                }
            }
        }
        return open
    }
}

extension BoardSnapshot: CustomDebugStringConvertible {
    public var debugDescription: String {
        let sortedCoords = tiles.keys.sorted { lhs, rhs in
            if lhs.y == rhs.y { return lhs.x < rhs.x }
            return lhs.y < rhs.y
        }
        let preview = sortedCoords.prefix(6).map { "(\($0.x),\($0.y))" }.joined(separator: ", ")
        let suffix = sortedCoords.count > 6 ? ", …" : ""
        return "BoardSnapshot(\(tiles.count) tiles: [\(preview)\(suffix)])"
    }
}
