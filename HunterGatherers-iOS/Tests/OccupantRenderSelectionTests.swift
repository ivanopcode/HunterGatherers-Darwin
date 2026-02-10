import Testing
@testable import TundraClans
@testable import HunterGatherersCore

struct OccupantRenderSelectionTests {
    @Test
    func defaultMode_rendersOccupantOnlyOnPlacementCoordinate() {
        let placementCoordinate = Coordinate(x: 0, y: 0)
        let otherCoordinate = Coordinate(x: 1, y: 0)

        let featureID = FeatureID(1)
        let occupant = PieceOccupant(
            player: .red,
            piece: .tribeMember(.standing),
            placement: PiecePlacement(coordinate: placementCoordinate, connectionID: 0)
        )
        let feature = Feature(id: featureID, type: .forest, memberTiles: [placementCoordinate, otherCoordinate], occupants: [occupant])

        let topology = TopologySnapshot(
            features: [featureID: feature],
            tileFeatures: [
                placementCoordinate: [0: featureID],
                otherCoordinate: [0: featureID]
            ]
        )

        let renderedOnPlacement = renderedOccupants(
            at: placementCoordinate,
            topology: topology,
            replicateAcrossFeature: false,
            isShamanSelectionActive: false
        )
        #expect(renderedOnPlacement.count == 1)
        #expect(renderedOnPlacement[0].placement?.coordinate == placementCoordinate)

        let renderedOnOther = renderedOccupants(
            at: otherCoordinate,
            topology: topology,
            replicateAcrossFeature: false,
            isShamanSelectionActive: false
        )
        #expect(renderedOnOther.isEmpty)
    }

    @Test
    func debugMode_canReplicateOccupantAcrossFeatureWhenEnabledExplicitly() {
        let placementCoordinate = Coordinate(x: 0, y: 0)
        let otherCoordinate = Coordinate(x: 1, y: 0)

        let featureID = FeatureID(1)
        let occupant = PieceOccupant(
            player: .red,
            piece: .tribeMember(.standing),
            placement: PiecePlacement(coordinate: placementCoordinate, connectionID: 0)
        )
        let feature = Feature(id: featureID, type: .forest, memberTiles: [placementCoordinate, otherCoordinate], occupants: [occupant])

        let topology = TopologySnapshot(
            features: [featureID: feature],
            tileFeatures: [
                placementCoordinate: [0: featureID],
                otherCoordinate: [0: featureID]
            ]
        )

        let renderedOnPlacement = renderedOccupants(
            at: placementCoordinate,
            topology: topology,
            replicateAcrossFeature: true,
            isShamanSelectionActive: false
        )
        #expect(renderedOnPlacement.count == 1)
        #expect(renderedOnPlacement[0].placement?.coordinate == placementCoordinate)

        let renderedOnOther = renderedOccupants(
            at: otherCoordinate,
            topology: topology,
            replicateAcrossFeature: true,
            isShamanSelectionActive: false
        )
        #expect(renderedOnOther.count == 1)
        #expect(renderedOnOther[0].placement?.coordinate == placementCoordinate)
    }

    @Test
    func shamanReturnSelection_disablesFeatureWideReplicationForForestsAndRiverSystems() {
        let forestPlacement = Coordinate(x: 0, y: 0)
        let forestOther = Coordinate(x: 1, y: 0)
        let riverPlacement = Coordinate(x: 0, y: 1)
        let riverOther = Coordinate(x: 1, y: 1)

        let forestFeatureID = FeatureID(1)
        let riverFeatureID = FeatureID(2)

        let forestOccupant = PieceOccupant(
            player: .red,
            piece: .tribeMember(.standing),
            placement: PiecePlacement(coordinate: forestPlacement, connectionID: 0)
        )
        let riverOccupant = PieceOccupant(
            player: .red,
            piece: .tribeMember(.standing),
            placement: PiecePlacement(coordinate: riverPlacement, connectionID: 0)
        )

        let forestFeature = Feature(
            id: forestFeatureID,
            type: .forest,
            memberTiles: [forestPlacement, forestOther],
            occupants: [forestOccupant]
        )
        let riverFeature = Feature(
            id: riverFeatureID,
            type: .riverSystem,
            memberTiles: [riverPlacement, riverOther],
            occupants: [riverOccupant]
        )

        let topology = TopologySnapshot(
            features: [
                forestFeatureID: forestFeature,
                riverFeatureID: riverFeature
            ],
            tileFeatures: [
                forestPlacement: [0: forestFeatureID],
                forestOther: [0: forestFeatureID],
                riverPlacement: [0: riverFeatureID],
                riverOther: [0: riverFeatureID]
            ]
        )

        #expect(
            renderedOccupants(
                at: forestPlacement,
                topology: topology,
                replicateAcrossFeature: true,
                isShamanSelectionActive: true
            ).count == 1
        )
        #expect(
            renderedOccupants(
                at: riverPlacement,
                topology: topology,
                replicateAcrossFeature: true,
                isShamanSelectionActive: true
            ).count == 1
        )

        #expect(
            renderedOccupants(
                at: forestOther,
                topology: topology,
                replicateAcrossFeature: true,
                isShamanSelectionActive: true
            ).isEmpty
        )
        #expect(
            renderedOccupants(
                at: riverOther,
                topology: topology,
                replicateAcrossFeature: true,
                isShamanSelectionActive: true
            ).isEmpty
        )
    }

    private func renderedOccupants(
        at coordinate: Coordinate,
        topology: TopologySnapshot,
        replicateAcrossFeature: Bool,
        isShamanSelectionActive: Bool
    ) -> [PieceOccupant] {
        let selections = GameBoardOccupantRenderSelectionLogic.selections(
            for: coordinate,
            topology: topology,
            replicateAcrossFeature: replicateAcrossFeature,
            isShamanSelectionActive: isShamanSelectionActive
        )

        var occupants: [PieceOccupant] = []
        for selection in selections {
            occupants.append(contentsOf: selection.occupantsPlacedOnTile)
            occupants.append(contentsOf: selection.occupantsWithoutPlacement)
            occupants.append(contentsOf: selection.replicatedOccupants)
        }
        return occupants
    }
}

