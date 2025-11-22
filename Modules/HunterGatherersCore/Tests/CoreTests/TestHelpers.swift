import Foundation
@testable import HunterGatherersCore

enum TestTiles {
    static let forestStraight = TileDefinition(
        id: "FOREST_STRAIGHT",
        deck: .regular,
        edges: [
            .north: .forest,
            .east: .grass,
            .south: .forest,
            .west: .grass
        ],
        connections: [
            TileConnection(id: 0, from: .north, to: .south, featureType: .forest),
            TileConnection(id: 1, from: .east, to: .west, featureType: .grassland)
        ],
        assets: TileAssets(fish: 0, animals: [], mushrooms: 0, menhir: false)
    )

    static let riverStraight = TileDefinition(
        id: "RIVER_STRAIGHT",
        deck: .regular,
        edges: [
            .north: .river,
            .east: .grass,
            .south: .river,
            .west: .grass
        ],
        connections: [
            TileConnection(id: 0, from: .north, to: .south, featureType: .riverSegment),
            TileConnection(id: 1, from: .east, to: .west, featureType: .grassland)
        ],
        assets: TileAssets(fish: 0, animals: [], mushrooms: 0, menhir: false)
    )

    static let riverCap = TileDefinition(
        id: "RIVER_CAP",
        deck: .regular,
        edges: [
            .north: .river,
            .east: .grass,
            .south: .grass,
            .west: .grass
        ],
        connections: [
            TileConnection(id: 0, from: .north, to: .north, featureType: .riverSegment),
            TileConnection(id: 1, from: .east, to: .west, featureType: .grassland)
        ],
        assets: TileAssets(fish: 0, animals: [], mushrooms: 0, menhir: false)
    )

    static func boardTile(
        definition: TileDefinition,
        coordinate: Coordinate,
        rotation: Rotation = .degrees0
    ) -> BoardTile {
        let instance = TileInstance(definitionID: definition.id, coordinate: coordinate, rotation: rotation)
        return BoardTile(instance: instance, definition: definition)
    }
}
