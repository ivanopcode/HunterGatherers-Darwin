import Foundation
import HunterGatherersCore
import HunterGatherersGameLoop
import Relux

extension EntryPoint {
    @MainActor
    static func bootstrapDemoGame() async {
        guard await DemoBootstrapper.shared.shouldBootstrap else { return }
        let demo = await DemoBootstrapper.shared.makeSetup()
        await actions {
            GameEffect.startGame(demo)
        }
    }
}

private actor DemoBootstrapper {
    static let shared = DemoBootstrapper()
    private var didStart = false

    var shouldBootstrap: Bool {
        get async {
            guard !didStart else { return false }
            didStart = true
            return true
        }
    }

    func makeSetup() -> GameSetup {
        let start = TileDefinition(
            id: "START",
            deck: .start,
            edges: [.north: .forest, .east: .grass, .south: .forest, .west: .grass],
            connections: [TileConnection(id: 0, from: .north, to: .south, featureType: .forest)],
            assets: TileAssets(fish: 0, animals: [], mushrooms: 0, menhir: false)
        )

        let straightRiver = TileDefinition(
            id: "RIVER_STRAIGHT",
            deck: .regular,
            edges: [.north: .river, .east: .grass, .south: .river, .west: .grass],
            connections: [
                TileConnection(id: 0, from: .north, to: .south, featureType: .riverSegment),
                TileConnection(id: 1, from: .east, to: .west, featureType: .grassland)
            ],
            assets: TileAssets(fish: 1, animals: [.deer], mushrooms: 0, menhir: false)
        )

        let forestBend = TileDefinition(
            id: "FOREST_BEND",
            deck: .regular,
            edges: [.north: .forest, .east: .forest, .south: .grass, .west: .grass],
            connections: [
                TileConnection(id: 0, from: .north, to: .east, featureType: .forest),
                TileConnection(id: 1, from: .south, to: .west, featureType: .grassland)
            ],
            assets: TileAssets(fish: 0, animals: [.mammoth], mushrooms: 1, menhir: false)
        )

        let players = [
            Player(color: .yellow),
            Player(color: .red),
            Player(color: .blue)
        ]

        return GameSetup(
            tileDefinitions: [start, straightRiver, forestBend],
            decks: TileDeckSet(
                startTileID: start.id,
                regularDeck: [straightRiver.id, forestBend.id],
                menhirDeck: []
            ),
            players: players
        )
    }
}
