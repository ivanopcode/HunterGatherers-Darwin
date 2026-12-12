import SwiftUI
import HunterGatherersCore

struct GameBoardSkeletonRenderer {
    static func color(for palette: GameBoardLogic.Palette) -> Color {
        switch palette {
        case .forest: return Color.green.opacity(0.7)
        case .grass: return Color.yellow.opacity(0.6)
        case .river: return Color.blue.opacity(0.7)
        case .lake: return Color.cyan.opacity(0.7)
        }
    }

    static func render(
        tile: BoardTile,
        rect: CGRect,
        scale: CGFloat,
        context: inout GraphicsContext,
        colorForPalette: (GameBoardLogic.Palette) -> Color
    ) {
        // Background
        let background = Path(rect)
        context.fill(background, with: .color(Color.gray.opacity(0.35)))
        let strokeStyle = StrokeStyle(lineWidth: 1.5 * scale, lineJoin: .round)
        context.stroke(background, with: .color(Color.primary.opacity(0.15)), style: strokeStyle)

        // Edges
        let edges = tile.rotatedEdges()
        for direction in Direction.cardinals {
            guard let terrain = edges[direction] else { continue }
            let edgeRect = GameBoardLogic.edgeRect(direction: direction, baseRect: rect, thickness: rect.width * 0.15)
            context.fill(Path(edgeRect), with: .color(colorForPalette(GameBoardLogic.terrainPalette(terrain))))
        }

        // Center fill
        let centerRect = rect.insetBy(dx: rect.width * 0.3, dy: rect.height * 0.3)
        context.fill(Path(centerRect), with: .color(Color.appSystemBackground.opacity(0.9)))

        drawSlotOverlays(for: tile, in: rect, scale: scale, context: &context, colorForPalette: colorForPalette)
        drawConnections(for: tile, in: rect, scale: scale, context: &context, colorForPalette: colorForPalette)
    }

    private static func drawSlotOverlays(
        for tile: BoardTile,
        in rect: CGRect,
        scale: CGFloat,
        context: inout GraphicsContext,
        colorForPalette: (GameBoardLogic.Palette) -> Color
    ) {
        guard tile.definition.connections.contains(where: { !$0.slots.isEmpty }) else { return }
        for connection in tile.definition.connections where !connection.slots.isEmpty {
            let rotatedSlots = connection.slots.map { $0.rotated(by: tile.instance.rotation) }
            let connectionColor = colorForPalette(GameBoardLogic.featurePalette(connection.featureType)).opacity(0.55)
            var bounding: CGRect?
            for slot in rotatedSlots {
                let slotRect = GameBoardLogic.slotRectangle(slot: slot, baseRect: rect)
                context.fill(Path(slotRect), with: .color(connectionColor))
                bounding = bounding.map { $0.union(slotRect) } ?? slotRect
            }
            if let box = bounding {
                let bg = Path(roundedRect: box.insetBy(dx: box.width * -0.05, dy: box.height * -0.05), cornerRadius: 4)
                context.stroke(bg, with: .color(Color.primary.opacity(0.25)), lineWidth: 1 * scale)
            }
        }
    }

    private static func drawConnections(
        for tile: BoardTile,
        in rect: CGRect,
        scale: CGFloat,
        context: inout GraphicsContext,
        colorForPalette: (GameBoardLogic.Palette) -> Color
    ) {
        for connection in tile.definition.connections {
            let start = GameBoardLogic.anchorPoint(for: connection.from, in: rect, rotation: tile.instance.rotation)
            let end = GameBoardLogic.anchorPoint(for: connection.to, in: rect, rotation: tile.instance.rotation)

            var path = Path()
            path.move(to: start)
            path.addLine(to: end)

            let stroke = StrokeStyle(lineWidth: 2 * scale, lineCap: .round)
            context.stroke(path,
                           with: .color(colorForPalette(GameBoardLogic.featurePalette(connection.featureType)).opacity(0.6)),
                           style: stroke)
        }
    }
}
