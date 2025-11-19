import Foundation

public struct PlacementValidationResult: Equatable, Sendable {
    public let isValid: Bool
    public let errors: [PlacementValidationError]
}

public enum PlacementValidationError: Equatable, Sendable {
    case tileAlreadyPlaced
    case noAdjacentTile
    case edgeMismatch(Direction)
}

public struct PlacementValidator {
    public init() {}

    public func validate(
        definition: TileDefinition,
        at coordinate: Coordinate,
        rotation: Rotation,
        on board: BoardSnapshot
    ) -> PlacementValidationResult {
        var errors: [PlacementValidationError] = []

        if board.tile(at: coordinate) != nil {
            return .init(isValid: false, errors: [.tileAlreadyPlaced])
        }

        let neighbors = board.neighbors(of: coordinate)
        if !board.isEmpty && neighbors.isEmpty {
            errors.append(.noAdjacentTile)
        }

        let candidateInstance = TileInstance(
            definitionID: definition.id,
            coordinate: coordinate,
            rotation: rotation
        )
        let candidateEdges = candidateInstance.rotatedEdges(from: definition)

        for (direction, neighborTile) in neighbors {
            guard let candidateTerrain = candidateEdges[direction] else {
                errors.append(.edgeMismatch(direction))
                continue
            }
            guard let neighborTerrain = neighborTile.terrain(at: direction.opposite) else {
                errors.append(.edgeMismatch(direction))
                continue
            }
            if candidateTerrain != neighborTerrain {
                errors.append(.edgeMismatch(direction))
            }
        }

        return .init(isValid: errors.isEmpty, errors: errors)
    }
}
