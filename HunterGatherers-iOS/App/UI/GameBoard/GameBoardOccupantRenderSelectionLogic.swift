import HunterGatherersCore

enum GameBoardOccupantRenderSelectionLogic {
    struct FeatureSelection: Sendable {
        let featureID: FeatureID
        let fallbackConnectionID: Int?
        let occupantsPlacedOnTile: [PieceOccupant]
        let occupantsWithoutPlacement: [PieceOccupant]
        let replicatedOccupants: [PieceOccupant]
    }

    static func selections(
        for tileCoordinate: Coordinate,
        topology: TopologySnapshot,
        replicateAcrossFeature: Bool,
        isShamanSelectionActive: Bool
    ) -> [FeatureSelection] {
        guard let connectionMap = topology.tileFeatures[tileCoordinate] else { return [] }

        var featureConnections: [FeatureID: [Int]] = [:]
        for (connectionID, featureID) in connectionMap {
            featureConnections[featureID, default: []].append(connectionID)
        }

        let sortedFeatureIDs = featureConnections.keys.sorted { lhs, rhs in
            lhs.rawValue < rhs.rawValue
        }

        return sortedFeatureIDs.compactMap { featureID in
            guard let feature = topology.features[featureID], !feature.occupants.isEmpty else { return nil }

            let fallbackConnectionID = featureConnections[featureID]?.sorted().first

            let occupantsPlacedOnTile = feature.occupants.filter { occupant in
                occupant.placement?.coordinate == tileCoordinate
            }

            let shouldReplicate = replicateAcrossFeature &&
                !isShamanSelectionActive &&
                occupantsPlacedOnTile.isEmpty

            let replicatedOccupants = shouldReplicate
                ? feature.occupants.filter { $0.placement != nil }
                : []

            let occupantsWithoutPlacement = feature.occupants.filter { $0.placement == nil }
            let shouldRenderUnplaced = !occupantsWithoutPlacement.isEmpty &&
                deterministicFallbackCoordinate(for: feature) == tileCoordinate

            return FeatureSelection(
                featureID: featureID,
                fallbackConnectionID: fallbackConnectionID,
                occupantsPlacedOnTile: occupantsPlacedOnTile,
                occupantsWithoutPlacement: shouldRenderUnplaced ? occupantsWithoutPlacement : [],
                replicatedOccupants: replicatedOccupants
            )
        }
    }

    static func deterministicFallbackCoordinate(for feature: Feature) -> Coordinate? {
        feature.memberTiles.min { lhs, rhs in
            if lhs.y != rhs.y {
                return lhs.y < rhs.y
            }
            return lhs.x < rhs.x
        }
    }
}

