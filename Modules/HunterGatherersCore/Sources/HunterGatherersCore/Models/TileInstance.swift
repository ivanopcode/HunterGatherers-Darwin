import Foundation

public struct TileInstance: Identifiable, Codable, Sendable {
    public typealias ID = UUID

    public let id: ID
    public let definitionID: TileDefinition.ID
    public let coordinate: Coordinate
    public let rotation: Rotation

    public init(
        id: ID = ID(),
        definitionID: TileDefinition.ID,
        coordinate: Coordinate,
        rotation: Rotation = .degrees0
    ) {
        self.id = id
        self.definitionID = definitionID
        self.coordinate = coordinate
        self.rotation = rotation
    }

    public func rotatedEdges(from definition: TileDefinition) -> TileDefinition.EdgeMap {
        var output: TileDefinition.EdgeMap = [:]
        for direction in Direction.cardinals {
            guard let terrain = definition.edges[direction] else { continue }
            output[direction.rotated(by: rotation)] = terrain
        }
        return output
    }

    public func rotatedDirection(for direction: Direction) -> Direction {
        direction.rotated(by: rotation)
    }
}
