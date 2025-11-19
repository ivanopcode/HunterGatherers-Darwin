import SwiftUI
import Relux
import HunterGatherersCore
import HunterGatherersGameLoop

extension UI.GameBoard {
    struct View: SwiftUI.View {
        @ObservedObject var state: GameBoardState
        @State private var boardOffset: CGSize = .zero
        @State private var boardDragOffset: CGSize = .zero
        @State private var baseZoom: CGFloat = 1.0
        @State private var zoom: CGFloat = 1.0
        @State private var boardSize: CGSize = .zero
        @State private var boardFrame: CGRect = .zero
        @State private var dragCoordinate: Coordinate?
        @State private var placementIsValid: Bool = false

        private let tileSize: CGFloat = 96
        private let validator = PlacementValidator()

        var body: some SwiftUI.View {
            GeometryReader { proxy in
                ZStack(alignment: .topLeading) {
                    Canvas { context, size in
                        let origin = boardOrigin(for: size)
                        for (coordinate, tile) in orderedTiles {
                            let center = point(for: coordinate, in: size, origin: origin)
                            draw(tile: tile, at: center, in: &context, tileSize: tileSize * zoom)
                        }
                    }
                    .background(Color.black.opacity(0.95))
                    .gesture(panGesture)
                    .simultaneousGesture(zoomGesture)
                    .coordinateSpace(name: "boardSpace")

                    if let coordinate = dragCoordinate,
                       let tile = state.currentTile,
                       let size = optionalBoardSize {
                        ghostOverlay(tile: tile,
                                     coordinate: coordinate,
                                     canvasSize: size)
                    }

                    infoPanel
                        .padding()

                    deckPanel
                        .padding()
                        .offset(y: 120)

                    currentTilePreview
                        .padding()
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)

                    placementMessageBanner
                        .padding()
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)

                    if let highlights = activeMeepleHighlights,
                       let size = optionalBoardSize,
                       state.phase == .meepleAction {
                        meepleHighlightsOverlay(highlights: highlights, canvasSize: size)
                    }

                    meepleActionPanel
                        .padding()
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                }
                .onAppear {
                    boardSize = proxy.size
                    boardFrame = proxy.frame(in: .global)
                }
                .onChange(of: proxy.size) { newSize in
                    boardSize = newSize
                    boardFrame = proxy.frame(in: .global)
                }
                .onChange(of: proxy.frame(in: .global)) { newFrame in
                    boardFrame = newFrame
                }
                .onChange(of: state.currentTile?.id) { _ in
                    resetDrag()
                }
            }
        }

        private var draftRotation: Rotation { state.draftRotation }

        private var optionalBoardSize: CGSize? {
            boardSize == .zero ? nil : boardSize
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

        private var activeMeepleHighlights: MeepleHighlights? {
            let highlights = state.meepleHighlights
            return highlights.anchors.isEmpty ? nil : highlights
        }

        private var panGesture: some Gesture {
            DragGesture()
                .onChanged { value in
                    boardDragOffset = value.translation
                }
                .onEnded { value in
                    boardOffset.width += value.translation.width
                    boardOffset.height += value.translation.height
                    boardDragOffset = .zero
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

        private var tileDragGesture: some Gesture {
            DragGesture(coordinateSpace: .global)
                .onChanged { value in
                    guard state.currentTile != nil,
                          boardSize != .zero,
                          let point = convertToBoardSpace(value.location)
                    else { return }
                    updateGhost(for: point)
                }
                .onEnded { value in
                    defer { resetDrag() }
                    guard let point = convertToBoardSpace(value.location) else { return }
                    updateGhost(for: point)
                    guard let coordinate = dragCoordinate else { return }
                    performAsync {
                        GameEffect.placeTile(.init(coordinate: coordinate, rotation: draftRotation))
                    }
                }
        }

        private var currentTilePreview: some SwiftUI.View {
            VStack(alignment: .trailing, spacing: 12) {
                if let tile = state.currentTile {
                    Text("Drag the tile onto the board")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.8))
                    previewTile(for: tile)
                        .frame(width: 80, height: 80)
                        .gesture(tileDragGesture)
                    HStack {
                        Button(action: rotateCounterClockwise) {
                            Label("Rotate", systemImage: "rotate.left")
                        }
                        Button(action: rotateClockwise) {
                            Label("Rotate", systemImage: "rotate.right")
                        }
                    }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.bordered)
                } else {
                    Text("Waiting for next tile...")
                        .foregroundColor(.white.opacity(0.6))
                        .padding(8)
                        .background(.ultraThinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }
        }

        private var placementMessageBanner: some SwiftUI.View {
            Group {
                if let message = state.placementMessage {
                    Text(message)
                        .font(.footnote)
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Color.red.opacity(0.85))
                        .clipShape(Capsule())
                        .shadow(radius: 4, y: 2)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                        .animation(.easeInOut(duration: 0.2), value: state.placementMessage)
                }
            }
            .allowsHitTesting(false)
        }

        private var meepleActionPanel: some SwiftUI.View {
            Group {
                if state.phase == .meepleAction, let options = state.meepleOptions {
                    VStack(alignment: .trailing, spacing: 8) {
                        HStack(spacing: 12) {
                            Label("Meeples: \(options.inventory.meepleCount)", systemImage: "person.fill")
                                .font(.footnote)
                            Label("Huts: \(options.inventory.hutCount)", systemImage: "house.fill")
                                .font(.footnote)
                        }
                        HStack(spacing: 8) {
                            Button("Pass") {
                                performAsync {
                                    GameEffect.passMeepleAction
                                }
                            }
                            .buttonStyle(.borderedProminent)

                            if !options.shamanTargets.isEmpty {
                                Menu {
                                    ForEach(options.shamanTargets) { target in
                                        Button("Return \(target.player.displayName) meeple") {
                                            performAsync {
                                                GameEffect.returnMeeple(target)
                                            }
                                        }
                                    }
                                } label: {
                                    Label("Shaman", systemImage: "person.crop.circle.badge.xmark")
                                }
                                .buttonStyle(.bordered)
                            }
                        }
                    }
                    .padding(12)
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
        }

        private func meepleHighlightsOverlay(highlights: MeepleHighlights, canvasSize: CGSize) -> some SwiftUI.View {
            let origin = boardOrigin(for: canvasSize)
            let center = point(for: highlights.tileCoordinate, in: canvasSize, origin: origin)
            let size = tileSize * zoom
            let rect = CGRect(
                x: center.x - (size / 2),
                y: center.y - (size / 2),
                width: size,
                height: size
            )

            return ZStack {
                ForEach(highlights.anchors) { highlight in
                    let position = CGPoint(
                        x: rect.minX + CGFloat(highlight.anchor.x) * rect.width,
                        y: rect.minY + CGFloat(highlight.anchor.y) * rect.height
                    )
                    Button(action: { handleHighlightTap(highlight) }) {
                        Image(systemName: iconName(for: highlight))
                            .font(.caption)
                            .padding(8)
                            .background(backgroundColor(for: highlight))
                            .clipShape(Circle())
                            .shadow(radius: 2)
                    }
                    .disabled(!isHighlightEnabled(highlight))
                    .position(position)
                }
            }
            .frame(width: canvasSize.width, height: canvasSize.height)
        }

        private func iconName(for highlight: MeepleHighlights.AnchorHighlight) -> String {
            switch highlight.kind {
            case .hut: return "house.fill"
            case let .meeple(pose):
                switch pose {
                case .standing: return "person.fill"
                case .lying: return "figure.walk"
                }
            }
        }

        private func backgroundColor(for highlight: MeepleHighlights.AnchorHighlight) -> Color {
            switch highlight.kind {
            case .hut: return .orange
            case .meeple: return .white
            }
        }

        private func isHighlightEnabled(_ highlight: MeepleHighlights.AnchorHighlight) -> Bool {
            guard let options = state.meepleOptions else { return false }
            switch highlight.kind {
            case .hut: return options.inventory.hutCount > 0
            case .meeple: return options.inventory.meepleCount > 0
            }
        }

        private func handleHighlightTap(_ highlight: MeepleHighlights.AnchorHighlight) {
            switch highlight.kind {
            case let .meeple(pose):
                performAsync {
                    GameEffect.placeMeeple(.init(featureID: highlight.featureID, pose: pose))
                }
            case .hut:
                performAsync {
                    GameEffect.placeHut(.init(featureID: highlight.featureID))
                }
            }
        }

        private func previewTile(for definition: TileDefinition) -> some SwiftUI.View {
            GeometryReader { geo in
                Canvas { context, _ in
                    let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
                    let boardTile = BoardTile(
                        instance: TileInstance(definitionID: definition.id, coordinate: .init(x: 0, y: 0), rotation: draftRotation),
                        definition: definition
                    )
                    var mutableContext = context
                    draw(tile: boardTile, at: center, in: &mutableContext, tileSize: min(geo.size.width, geo.size.height))
                }
            }
            .frame(width: 80, height: 80)
        }

        private func ghostOverlay(tile: TileDefinition, coordinate: Coordinate, canvasSize: CGSize) -> some SwiftUI.View {
            Canvas { context, size in
                let origin = boardOrigin(for: size)
                let center = point(for: coordinate, in: size, origin: origin)
                let ghostTile = BoardTile(
                    instance: TileInstance(definitionID: tile.id, coordinate: coordinate, rotation: draftRotation),
                    definition: tile
                )

                var drawingContext = context
                draw(tile: ghostTile, at: center, in: &drawingContext, tileSize: tileSize * zoom)

                let ghostSize = tileSize * zoom
                let rect = CGRect(
                    x: center.x - (ghostSize / 2),
                    y: center.y - (ghostSize / 2),
                    width: ghostSize,
                    height: ghostSize
                )
                let overlayColor: Color = placementIsValid ? .white.opacity(0.2) : .red.opacity(0.35)
                drawingContext.fill(Path(rect), with: .color(overlayColor))
                let borderColor: Color = placementIsValid ? .green : .red
                drawingContext.stroke(Path(rect), with: .color(borderColor), lineWidth: 3)
            }
            .frame(width: canvasSize.width, height: canvasSize.height)
            .allowsHitTesting(false)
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

            // Skeleton overlay legend (see Docs/architecture/...Rendering Specification §7.5):
            //  - colored borders = edge terrain, white diagonals + #ID = connection graph
            //  - white dots = visual anchor coordinates
            drawConnections(for: tile, in: rect, context: &context)
            drawVisualAnchors(for: tile, in: rect, context: &context)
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

        private func color(for feature: FeatureType) -> SwiftUI.Color {
            switch feature {
            case .forest: return .green
            case .riverSegment: return .blue
            case .riverSystem: return .cyan
            case .grassland: return .yellow
            }
        }

        private func boardOrigin(for size: CGSize) -> CGPoint {
            CGPoint(
                x: (size.width / 2) + boardOffset.width + boardDragOffset.width,
                y: (size.height / 2) + boardOffset.height + boardDragOffset.height
            )
        }

        private func point(for coordinate: Coordinate, in size: CGSize, origin: CGPoint) -> CGPoint {
            CGPoint(
                x: origin.x + CGFloat(coordinate.x) * tileSize * zoom,
                y: origin.y - CGFloat(coordinate.y) * tileSize * zoom
            )
        }

        private func updateGhost(for location: CGPoint) {
            guard boardSize != .zero,
                  let definition = state.currentTile else {
                resetDrag()
                return
            }
            let origin = boardOrigin(for: boardSize)
            let dx = (location.x - origin.x) / (tileSize * zoom)
            let dy = (origin.y - location.y) / (tileSize * zoom)
            let coordinate = Coordinate(x: Int(round(dx)), y: Int(round(dy)))
            dragCoordinate = coordinate

            let validation = validator.validate(
                definition: definition,
                at: coordinate,
                rotation: draftRotation,
                on: state.boardSnapshot
            )
            placementIsValid = validation.isValid
        }

        private func resetDrag() {
            dragCoordinate = nil
            placementIsValid = false
        }

        private func convertToBoardSpace(_ globalPoint: CGPoint) -> CGPoint? {
            guard boardFrame != .zero else { return nil }
            return CGPoint(
                x: globalPoint.x - boardFrame.minX,
                y: globalPoint.y - boardFrame.minY
            )
        }

        private func drawConnections(for tile: BoardTile, in rect: CGRect, context: inout GraphicsContext) {
            for connection in tile.definition.connections {
                let start = anchorPoint(for: connection.from, in: rect, rotation: tile.instance.rotation)
                let end = anchorPoint(for: connection.to, in: rect, rotation: tile.instance.rotation)

                var path = Path()
                path.move(to: start)
                path.addLine(to: end)

                let stroke = StrokeStyle(lineWidth: 2, lineCap: .round)
                context.stroke(path,
                               with: .color(color(for: connection.featureType).opacity(0.6)),
                               style: stroke)

                let midpoint = CGPoint(x: (start.x + end.x) / 2, y: (start.y + end.y) / 2)
                let label = Text("#\(connection.id)")
                    .font(.caption2)
                    .foregroundStyle(Color.white)
                context.draw(label, at: midpoint)
            }
        }

        private func drawVisualAnchors(for tile: BoardTile, in rect: CGRect, context: inout GraphicsContext) {
            guard let anchors = tile.definition.visualAnchors?.features else { return }
            for anchor in anchors {
                var point = CGPoint(
                    x: rect.minX + CGFloat(anchor.x) * rect.width,
                    y: rect.minY + CGFloat(anchor.y) * rect.height
                )
                point = rotate(point, around: rect.center, rotation: tile.instance.rotation)
                var overlay = Path()
                overlay.addEllipse(in: CGRect(x: point.x - 3, y: point.y - 3, width: 6, height: 6))
                context.fill(overlay, with: .color(.white))
            }
        }

        private func anchorPoint(for endpoint: ConnectionEndpoint, in rect: CGRect, rotation: Rotation) -> CGPoint {
            let rotated = endpoint.rotated(by: rotation)
            switch rotated {
            case .north:
                return CGPoint(x: rect.midX, y: rect.minY)
            case .south:
                return CGPoint(x: rect.midX, y: rect.maxY)
            case .east:
                return CGPoint(x: rect.maxX, y: rect.midY)
            case .west:
                return CGPoint(x: rect.minX, y: rect.midY)
            case .center:
                return rect.center
            }
        }

        private func rotate(_ point: CGPoint, around pivot: CGPoint, rotation: Rotation) -> CGPoint {
            let translated = CGPoint(x: point.x - pivot.x, y: point.y - pivot.y)
            let angle: CGFloat
            switch rotation {
            case .degrees0: angle = 0
            case .degrees90: angle = .pi / 2
            case .degrees180: angle = .pi
            case .degrees270: angle = 3 * .pi / 2
            }
            let rotated = CGPoint(
                x: translated.x * cos(angle) - translated.y * sin(angle),
                y: translated.x * sin(angle) + translated.y * cos(angle)
            )
            return CGPoint(x: rotated.x + pivot.x, y: rotated.y + pivot.y)
        }

        private func rotateClockwise() {
            let next = draftRotation.rotatedClockwise
            performAsync {
                GameEffect.setDraftRotation(next)
            }
        }

        private func rotateCounterClockwise() {
            let next = draftRotation.rotatedCounterClockwise
            performAsync {
                GameEffect.setDraftRotation(next)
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

private extension Rotation {
    var rotatedClockwise: Rotation {
        switch self {
        case .degrees0: return .degrees90
        case .degrees90: return .degrees180
        case .degrees180: return .degrees270
        case .degrees270: return .degrees0
        }
    }

    var rotatedCounterClockwise: Rotation {
        switch self {
        case .degrees0: return .degrees270
        case .degrees90: return .degrees0
        case .degrees180: return .degrees90
        case .degrees270: return .degrees180
        }
    }
}

private extension ConnectionEndpoint {
    func rotated(by rotation: Rotation) -> ConnectionEndpoint {
        guard let direction = self.direction else { return self }
        let rotatedDirection = direction.rotated(by: rotation)
        return ConnectionEndpoint(rawValue: rotatedDirection.rawValue) ?? self
    }
}

private extension CGRect {
    var center: CGPoint { CGPoint(x: midX, y: midY) }
}
