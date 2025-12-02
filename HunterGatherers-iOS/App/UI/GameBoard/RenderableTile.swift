import Foundation
import HunterGatherersCore
import OrderedIDSet

struct RenderableTile: Identifiable, Hashable {
    var id: Coordinate { coordinate }
    let coordinate: Coordinate
    let tile: BoardTile

    init(tile: BoardTile) {
        self.tile = tile
        self.coordinate = tile.instance.coordinate
    }

    static func == (lhs: RenderableTile, rhs: RenderableTile) -> Bool {
        lhs.coordinate == rhs.coordinate && lhs.tile.definition.id == rhs.tile.definition.id && lhs.tile.instance.rotation == rhs.tile.instance.rotation
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(coordinate)
        hasher.combine(tile.definition.id)
        hasher.combine(tile.instance.rotation)
    }

    static func renderOrder(_ lhs: RenderableTile, _ rhs: RenderableTile) -> Bool {
        let a = lhs.coordinate
        let b = rhs.coordinate
        if a.y == b.y { return a.x < b.x }
        return a.y > b.y
    }
}
