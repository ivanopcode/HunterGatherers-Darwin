import SwiftUI
import HunterGatherersCore
import HunterGatherersGameLoop

struct GameBoardDebugRenderer {
    static func color(for debugColor: GameBoardLogic.DebugColor) -> Color {
        switch debugColor {
        case .red: return .red
        case .green: return .green
        case .black: return .black
        case .white: return .white
        }
    }

    static func renderDebugFeatureInfo(
        tile: BoardTile,
        topology: TopologySnapshot,
        connectionLookup: [Int: TileConnection],
        coordinate: Coordinate,
        tileSize: CGFloat,
        origin: CGPoint,
        context: inout GraphicsContext,
        showConnectionIndicators: Bool = true,
        colorMapper: (GameBoardLogic.DebugColor) -> Color = GameBoardDebugRenderer.color(for:)
    ) {
        let instructions = GameBoardLogic.debugDrawInstructions(
            tile: tile,
            topology: topology,
            connectionLookup: connectionLookup,
            coordinate: coordinate,
            tileSize: tileSize,
            origin: origin
        )
        render(
            instructions: instructions,
            context: &context,
            showConnectionIndicators: showConnectionIndicators,
            colorMapper: colorMapper
        )
    }

    static func render(
        instructions: GameBoardLogic.DebugDrawInstructions,
        context: inout GraphicsContext,
        showConnectionIndicators: Bool = true,
        colorMapper: (GameBoardLogic.DebugColor) -> Color
    ) {
        if showConnectionIndicators {
            for dot in instructions.dots {
                var path = Path()
                path.addEllipse(in: dot.rect)
                context.fill(path, with: .color(colorMapper(dot.fill).opacity(0.9)))
                context.stroke(path, with: .color(colorMapper(dot.stroke).opacity(0.8)), lineWidth: dot.strokeWidth)
            }
        }

        for badge in instructions.badges {
            let badgePath = Path(roundedRect: badge.rect, cornerRadius: badge.cornerRadius)
            let fillOpacity: Double = badge.fill == .black ? 0.7 : 0.9
            context.fill(badgePath, with: .color(colorMapper(badge.fill).opacity(fillOpacity)))
            context.stroke(badgePath, with: .color(colorMapper(badge.stroke).opacity(0.5)), lineWidth: badge.strokeWidth)

            let text = Text(badge.label)
                .font(.system(size: badge.textSize, weight: .bold))
                .foregroundColor(colorMapper(badge.textColor))
            let resolved = context.resolve(text)
            context.draw(resolved, at: CGPoint(x: badge.rect.midX, y: badge.rect.midY), anchor: .center)
        }
    }
}
