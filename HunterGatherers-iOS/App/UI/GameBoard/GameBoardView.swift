import SwiftUI
import HunterGatherersCore

extension UI.GameBoard {
    struct View: SwiftUI.View {
        @ObservedObject var state: GameBoardState
        @State private var accumulatedOffset: CGSize = .zero
        @State private var dragOffset: CGSize = .zero
        @State private var zoom: CGFloat = 1.0
        @State private var baseZoom: CGFloat = 1.0

        private let tileSize: CGFloat = 96

        var body: some SwiftUI.View {
            GeometryReader { _ in
                Canvas { context, size in
                    let effectiveTileSize = tileSize * zoom
                    let origin = CGPoint(
                        x: (size.width / 2) + accumulatedOffset.width + dragOffset.width,
                        y: (size.height / 2) + accumulatedOffset.height + dragOffset.height
                    )

                    for (coordinate, tile) in orderedTiles {
                        let position = CGPoint(
                            x: origin.x + CGFloat(coordinate.x) * effectiveTileSize,
                            y: origin.y - CGFloat(coordinate.y) * effectiveTileSize
                        )
                        draw(tile: tile,
                             at: position,
                             in: &context,
                             tileSize: effectiveTileSize)
                    }
                }
                .background(Color.black.opacity(0.95))
                .gesture(panGesture)
                .simultaneousGesture(zoomGesture)
            }
            .overlay(alignment: .topLeading) {
                infoPanel
                    .padding()
            }
            .overlay(alignment: .bottomLeading) {
                deckPanel
                    .padding()
            }
        }

        private var orderedTiles: [(Coordinate, BoardTile)] {
            state.tiles
                .sorted { lhs, rhs in
                    if lhs.key.y == rhs.key.y {
                        return lhs.key.x < rhs.key.x
                    }
                    return lhs.key.y > rhs.key.y
                }
        }

        private var panGesture: some Gesture {
            DragGesture()
                .onChanged { value in
                    dragOffset = value.translation
                }
                .onEnded { value in
                    accumulatedOffset.width += value.translation.width
                    accumulatedOffset.height += value.translation.height
                    dragOffset = .zero
                }
        }

        private var zoomGesture: some Gesture {
            MagnificationGesture()
                .onChanged { scale in
                    zoom = min(max(0.5, baseZoom * scale), 2.5)
                }
                .onEnded { _ in
                    baseZoom = zoom
                }
        }

        private func draw(
            tile: BoardTile,
            at center: CGPoint,
            in context: inout GraphicsContext,
            tileSize: CGFloat
        ) {
            let rect = CGRect(x: center.x - tileSize / 2, y: center.y - tileSize / 2, width: tileSize, height: tileSize)
            let background = Path(rect)
            context.fill(background, with: .color(Color.gray.opacity(0.35)))
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineJoin: .round)
            context.stroke(background, with: .color(Color.white.opacity(0.2)), style: strokeStyle)

            let edges = tile.rotatedEdges()
            for direction in Direction.cardinals {
                guard let terrain = edges[direction] else { continue }
                let edgeRect = edgeRect(for: direction, baseRect: rect, thickness: tileSize * 0.15)
                context.fill(Path(edgeRect), with: .color(color(for: terrain)))
            }

            let centerRect = rect.insetBy(dx: tileSize * 0.3, dy: tileSize * 0.3)
            context.fill(Path(centerRect), with: .color(Color.white.opacity(0.85)))
        }

        private func edgeRect(for direction: Direction, baseRect: CGRect, thickness: CGFloat) -> CGRect {
            switch direction {
            case .north:
                return CGRect(x: baseRect.minX, y: baseRect.minY, width: baseRect.width, height: thickness)
            case .south:
                return CGRect(x: baseRect.minX, y: baseRect.maxY - thickness, width: baseRect.width, height: thickness)
            case .east:
                return CGRect(x: baseRect.maxX - thickness, y: baseRect.minY, width: thickness, height: baseRect.height)
            case .west:
                return CGRect(x: baseRect.minX, y: baseRect.minY, width: thickness, height: baseRect.height)
            case .center:
                return baseRect
            }
        }

        private func color(for terrain: TerrainType) -> SwiftUI.Color {
            switch terrain {
            case .forest: return Color.green.opacity(0.7)
            case .grass: return Color.yellow.opacity(0.6)
            case .river: return Color.blue.opacity(0.7)
            }
        }

        private var infoPanel: some SwiftUI.View {
            VStack(alignment: .leading, spacing: 8) {
                Text("Phase: \(state.phase.label)")
                    .font(.headline)
                    .foregroundStyle(Color.white)
                Text("Current tile: \(state.currentTile?.id ?? "–")")
                    .foregroundStyle(Color.white.opacity(0.8))
                Divider().background(Color.white.opacity(0.2))
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(Array(state.players.enumerated()), id: \.offset) { entry in
                        HStack(spacing: 8) {
                            Circle()
                                .fill(entry.element.id.tint)
                                .frame(width: 10, height: 10)
                            Text("\(entry.element.id.displayName): \(entry.element.score)")
                                .foregroundColor(entry.offset == state.activePlayerIndex ? .white : .gray)
                        }
                    }
                }
            }
            .padding(12)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }

        private var deckPanel: some SwiftUI.View {
            HStack(spacing: 16) {
                VStack(alignment: .leading) {
                    Text("Regular deck")
                        .font(.caption)
                        .foregroundColor(.gray)
                    Text("\(state.deckState.regularDeckCount)")
                        .font(.headline)
                        .foregroundColor(.white)
                }
                VStack(alignment: .leading) {
                    Text("Menhir deck")
                        .font(.caption)
                        .foregroundColor(.gray)
                    Text("\(state.deckState.menhirDeckCount)")
                        .font(.headline)
                        .foregroundColor(.white)
                }
            }
            .padding(10)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
    }
}

private extension PlayerColor {
    var tint: SwiftUI.Color {
        switch self {
        case .yellow: return .yellow
        case .red: return .red
        case .green: return .green
        case .blue: return .blue
        case .violet: return .purple
        }
    }

    var displayName: String {
        rawValue.capitalized
    }
}

private extension GamePhase {
    var label: String {
        switch self {
        case .setup: return "Setup"
        case .draft: return "Draft"
        case .placement: return "Placement"
        case .immediateAction: return "Immediate Action"
        case .meepleAction: return "Meeple"
        case .scoring: return "Scoring"
        case .endTurn: return "End Turn"
        case .finalScoring: return "Final Scoring"
        }
    }
}
