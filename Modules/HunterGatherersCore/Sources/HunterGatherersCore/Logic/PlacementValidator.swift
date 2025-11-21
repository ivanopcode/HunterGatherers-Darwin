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

    /// Returns true if the tile can be placed anywhere on the board with any rotation.
    public func hasAnyLegalPlacement(
        definition: TileDefinition,
        on board: BoardSnapshot
    ) -> Bool {
        let candidates: [Coordinate]
        if board.isEmpty {
            candidates = [.init(x: 0, y: 0)]
        } else {
            let open = board.openCoordinates
            candidates = open.isEmpty ? Array(board.tilesMap.keys) : Array(open)
        }

        for coordinate in candidates {
            for rotation in Rotation.allCases {
                let result = validate(definition: definition, at: coordinate, rotation: rotation, on: board)
                if result.isValid {
                    return true
                }
            }
        }
        return false
    }
}
