import HunterGatherersCore

enum GameBoardOrdering {
    static func sortedRenderableTiles(from map: [Coordinate: BoardTile]) -> [RenderableTile] {
        map.values
            .map { RenderableTile(tile: $0) }
            .sorted(by: RenderableTile.renderOrder)
    }
}
