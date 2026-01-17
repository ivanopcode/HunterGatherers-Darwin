import SwiftUI
import HunterGatherersCore
import HunterGatherersGameLoop
import ActionLog

extension UI.GameBoard {
    struct BoardView: View {
        @ObservedObject var state: GameBoardState
        let isInputEnabled: Bool
        let viewerPlayerColor: PlayerColor?
        let onPlaceTile: (TilePlacementRequest) -> Void
        let onSetDraftRotation: (Rotation) -> Void
        @State private var boardOffset: CGSize = .zero
        @State private var zoom: CGFloat = 1.0
        @State private var boardSize: CGSize = .zero
        @State private var boardFrame: CGRect = .zero
        @State private var dragCoordinate: Coordinate?
        @State private var pendingPlacement: (tile: TileDefinition, coordinate: Coordinate, rotation: Rotation)?
        @State private var placementIsValid: Bool = false
        @State private var isDebugMenuVisible: Bool = false
        @State private var isLogVisible: Bool = false
        @State private var singleModeCycleStart: Date = .now
        @State private var didAcknowledgeDuringDrag: Bool = false
        @GestureState private var isDraggingTile: Bool = false
        
        private let tileSize: CGFloat = GameBoardLogic.baseTileSize
        private let validator = PlacementValidator()
        private let singleModeCycleInterval: TimeInterval = 1.2
        
        var body: some View {
            GeometryReader { proxy in
                ZStack(alignment: .topLeading) {
                    Color.black.opacity(0.95)

                    

                    Canvas { context, size in
                        let origin = GameBoardLogic.boardOrigin(size: size, offset: boardOffset)
                        context.drawLayer { layer in
                            for renderable in state.tiles {
                                let coordinate = renderable.coordinate
                                let tile = renderable.tile
                                let center = GameBoardLogic.point(for: coordinate, origin: origin, tileSize: tileSize, zoom: zoom)
                                draw(tile: tile, at: center, in: &layer, tileSize: tileSize * zoom, topology: state.topology)
                                
                                let shouldDrawDebug: Bool
                                switch state.featureOverlayMode {
                                case .hidden: shouldDrawDebug = false
                                case .alwaysVisible: shouldDrawDebug = true
                                case .activeTileOnly:
                                    shouldDrawDebug = (state.phase == .meepleAction) &&
                                    (coordinate == state.meepleHighlights.tileCoordinate)
                                }
                                
                                if shouldDrawDebug, let topologySnapshot {
                                    GameBoardDebugRenderer.renderDebugFeatureInfo(
                                        tile: tile,
                                        topology: topologySnapshot,
                                        connectionLookup: renderable.connectionLookup,
                                        coordinate: coordinate,
                                        tileSize: tileSize * zoom,
                                        origin: origin,
                                        context: &layer,
                                        showConnectionIndicators: state.showConnectionIndicators
                                    )
                                }
                            }
                        }
                    }
                    .coordinateSpace(name: "boardSpace")
                    
                    lastMovesHighlightsOverlay
                    
                    // Gesture handling layer (transparent)
                    BoardGestureView(zoom: $zoom, offset: $boardOffset)
                    
                    if let pending = pendingPlacement, let size = optionalBoardSize {
                        optimisticOverlay(
                            tile: pending.tile,
                            coordinate: pending.coordinate,
                            rotation: pending.rotation,
                            canvasSize: size
                        )
                    }
                    
                    if let coordinate = dragCoordinate,
                       let tile = state.currentTile,
                       let size = optionalBoardSize {
                        ghostOverlay(tile: tile,
                                     coordinate: coordinate,
                                     canvasSize: size)
                    }
                    
                    if isDebugMenuVisible {
                        debugPanel
                            .frame(maxWidth: 340, alignment: .leading)
                            .padding(.leading)
                            .padding(.top, 110)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                            .transition(.move(edge: .leading).combined(with: .opacity))
                            .zIndex(101)
                    }

                    if isLogVisible {
                        ActionLogView(logs: state.logs)
                            .frame(maxWidth: 320, maxHeight: 400)
                            .padding(.leading)
                            .padding(.top, 230)
                            .transition(.move(edge: .leading).combined(with: .opacity))
                            .zIndex(102)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    }

                    HStack(spacing: 12) {
                        Button(action: {
                            withAnimation(.easeInOut(duration: 0.25)) {
                                state.cycleLastMoveHighlightMode()
                                singleModeCycleStart = .now
                            }
                        }) {
                            Image(systemName: state.lastMoveHighlightMode.systemImageName)
                                .font(.system(size: 20))
                                .foregroundColor(state.lastMoveHighlightMode == .off ? .white : .yellow)
                                .padding(12)
                                .background(.ultraThinMaterial)
                                .clipShape(Circle())
                                .shadow(radius: 4)
                        }
                        .accessibilityLabel(state.lastMoveHighlightMode.accessibilityLabel)

                        Button(action: {
                            withAnimation(.easeInOut(duration: 0.3)) {
                                isDebugMenuVisible.toggle()
                            }
                        }) {
                            Image(systemName: "gearshape.fill")
                                .font(.system(size: 20))
                                .foregroundColor(isDebugMenuVisible ? .yellow : .white)
                                .padding(12)
                                .background(.ultraThinMaterial)
                                .clipShape(Circle())
                                .shadow(radius: 4)
                        }

                        Button(action: {
                            withAnimation(.easeInOut(duration: 0.3)) {
                                isLogVisible.toggle()
                            }
                        }) {
                            Image(systemName: isLogVisible ? "list.bullet.rectangle.portrait.fill" : "list.bullet.rectangle.portrait")
                                .font(.system(size: 20))
                                .foregroundColor(isLogVisible ? .yellow : .white)
                                .padding(12)
                                .background(.ultraThinMaterial)
                                .clipShape(Circle())
                                .shadow(radius: 4)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.top, 50)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

                    currentTilePreview
                        .padding(.trailing)
                        .padding(.bottom, 120)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)

                    placementMessageBanner
                        .padding(.bottom, 120)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                    
                    finalScoringBanner
                        .padding(.top)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                }
                .onAppear {
                    boardSize = proxy.size
                    boardFrame = proxy.frame(in: .global)
                }
                .onChange(of: proxy.size) { _, newSize in
                    boardSize = newSize
                    boardFrame = proxy.frame(in: .global)
                }
                .onChange(of: proxy.frame(in: .global)) { _, newFrame in
                    boardFrame = newFrame
                }
                .onChange(of: state.currentTile?.id) { _, _ in
                    resetDrag()
                }
                .onChange(of: state.lastMovesHighlights.latestMoveGroupID) { _, _ in
                    singleModeCycleStart = .now
                }
                .onChange(of: state.lastMoveHighlightMode) { _, _ in
                    singleModeCycleStart = .now
                }
                .onChange(of: state.hideMyLastMoveHighlights) { _, _ in
                    singleModeCycleStart = .now
                }
                .onChange(of: state.acknowledgedMoveGroupIDByViewer) { _, _ in
                    singleModeCycleStart = .now
                }
                .onChange(of: viewerPlayerColor) { _, _ in
                    singleModeCycleStart = .now
                    didAcknowledgeDuringDrag = false
                }
                .onChange(of: state.tiles) { _, newTiles in
                    if let pending = pendingPlacement,
                       newTiles.contains(where: { $0.coordinate == pending.coordinate }) {
                        pendingPlacement = nil
                    }
                }
                .onChange(of: state.placementMessage) { _, message in
                    if message != nil {
                        pendingPlacement = nil
                    }
                }
                .onChange(of: state.databaseMode) { _, _ in
                    Task {
                        await EntryPoint.restartGame()
                    }
                }
                .onChange(of: state.focusCoordinate) { _, coordinate in
                    guard let coordinate else { return }
                    ensureTileVisible(at: coordinate)
                    state.focusCoordinate = nil
                }
            }
        }

        private func ensureTileVisible(at coordinate: Coordinate) {
            guard boardSize != .zero else { return }
            let tileSize: CGFloat = 100
            let optionCount = state.meepleHighlights.anchors.count
            let sheetFraction = SheetDetent.meepleActionFraction(optionCount: optionCount)
            let padding: CGFloat = 16

            // Board center is at screen center, offset by boardOffset
            let boardCenterY = boardSize.height / 2

            // Tile Y position relative to board center (in screen points)
            let tileRelativeY = -CGFloat(coordinate.y) * tileSize * zoom // Y is inverted

            // Tile center in screen coordinates
            let tileCenterY = boardCenterY + tileRelativeY + boardOffset.height
            let tileBottomY = tileCenterY + (tileSize * zoom / 2)

            // Sheet top edge position
            let sheetTopY = boardSize.height * (1 - sheetFraction)

            // Check if tile bottom is hidden by sheet
            let overlap = tileBottomY - sheetTopY + padding
            guard overlap > 0 else { return } // Tile is visible, no adjustment needed

            // Move board up by exactly the overlap amount
            let newOffset = CGSize(
                width: boardOffset.width,
                height: boardOffset.height - overlap
            )
            withAnimation(.easeInOut(duration: 0.35)) {
                boardOffset = newOffset
            }
        }
        
        private var draftRotation: Rotation { state.draftRotation }

        private var optionalBoardSize: CGSize? {
            boardSize == .zero ? nil : boardSize
        }

        private var activeMeepleHighlights: MeepleHighlights? {
            let highlights = state.meepleHighlights
            return highlights.anchors.isEmpty ? nil : highlights
        }
        
        private var topologySnapshot: TopologySnapshot? { state.topology }

        private func acknowledgeLastMoves() {
            withAnimation(.easeInOut(duration: 0.25)) {
                state.acknowledgeLastMoves(for: viewerPlayerColor)
            }
        }

        private func visibleMoveHighlightGroupsByPlayer(for viewer: PlayerColor?) -> [PlayerColor: [LastMoveTileHighlight]] {
            let acknowledged = state.acknowledgedMoveGroupID(for: viewer)
            let committedTileCoordinates = Set(state.tiles.map(\.coordinate))
            let activePlayerColor = state.players.indices.contains(state.activePlayerIndex) ? state.players[state.activePlayerIndex].id : nil
            var result: [PlayerColor: [LastMoveTileHighlight]] = [:]
            for (player, highlights) in state.lastMovesHighlights.byPlayer {
                let committedHighlights = highlights.filter { committedTileCoordinates.contains($0.coordinate) }
                guard let first = committedHighlights.first else { continue }
                guard first.moveGroupID > acknowledged else { continue }
                if let viewer, player == viewer, viewer == activePlayerColor { continue }
                if state.hideMyLastMoveHighlights, let viewer, player == viewer { continue }
                result[player] = committedHighlights
            }
            return result
        }

        private func lastMoveHighlightPlayerOrder() -> [PlayerColor] {
            let colors = state.players.map(\.id)
            guard !colors.isEmpty else { return [] }

            let activeIndex = state.players.indices.contains(state.activePlayerIndex) ? state.activePlayerIndex : 0
            let startIndex = (activeIndex - 1 + colors.count) % colors.count
            return Array(colors[startIndex...]) + Array(colors[..<startIndex])
        }

        @ViewBuilder
        private var lastMovesHighlightsOverlay: some View {
            let groupsByPlayer = visibleMoveHighlightGroupsByPlayer(for: viewerPlayerColor)
            if groupsByPlayer.isEmpty {
                EmptyView()
            } else {
                switch state.lastMoveHighlightMode {
                case .off:
                    EmptyView()
                case .all, .single:
                    TimelineView(.periodic(from: .now, by: 1 / 20)) { timeline in
                        Canvas { context, size in
                            let zoomValue = zoom
                            let cycleStart = singleModeCycleStart
                            let origin = GameBoardLogic.boardOrigin(size: size, offset: boardOffset)
                            let scaledTileSize = tileSize * zoomValue
                            let scale = max(0.5, scaledTileSize / tileSize)
                            let time = timeline.date.timeIntervalSinceReferenceDate

                            let orderedPlayers = lastMoveHighlightPlayerOrder()
                            let fallbackOrder = groupsByPlayer.keys.sorted(by: { $0.rawValue < $1.rawValue })
                            let fullOrder = orderedPlayers.isEmpty ? fallbackOrder : orderedPlayers

                            var playersToDraw: [PlayerColor] = []
                            var alphaByPlayer: [PlayerColor: Double] = [:]

                            switch state.lastMoveHighlightMode {
                            case .all:
                                playersToDraw = fullOrder.filter { groupsByPlayer[$0] != nil }
                                for player in playersToDraw {
                                    alphaByPlayer[player] = 1.0
                                }
                            case .single:
                                let eligible = fullOrder.filter { groupsByPlayer[$0] != nil }
                                guard !eligible.isEmpty else { return }

                                let elapsed = timeline.date.timeIntervalSince(cycleStart)
                                let t = elapsed / singleModeCycleInterval
                                let step = Int(t)
                                let idx = step % eligible.count
                                let progress = t - Double(step)

                                let fadeFraction = 0.18
                                let fadeIn = min(1.0, progress / fadeFraction)
                                let fadeOut = min(1.0, (1.0 - progress) / fadeFraction)
                                let alpha = min(fadeIn, fadeOut)

                                let player = eligible[idx]
                                playersToDraw = [player]
                                alphaByPlayer[player] = alpha
                            case .off:
                                return
                            }

                            guard !playersToDraw.isEmpty else { return }

                            func drawHighlight(_ highlight: LastMoveTileHighlight, color: Color, alpha: Double) {
                                guard alpha > 0.001 else { return }

                                let center = GameBoardLogic.point(for: highlight.coordinate, origin: origin, tileSize: tileSize, zoom: zoomValue)
                                let rect = CGRect(
                                    x: center.x - scaledTileSize / 2,
                                    y: center.y - scaledTileSize / 2,
                                    width: scaledTileSize,
                                    height: scaledTileSize
                                )

                                let inset = 10 * scale
                                let cornerRadius = 18 * scale
                                let baseRect = rect.insetBy(dx: inset, dy: inset)
                                let basePath = Path(roundedRect: baseRect, cornerRadius: cornerRadius)

                                context.drawLayer { layer in
                                    var glow = layer
                                    glow.blendMode = .plusLighter
                                    glow.addFilter(.shadow(color: color.opacity(0.75 * alpha), radius: 26 * scale))
                                    glow.addFilter(.shadow(color: color.opacity(0.35 * alpha), radius: 60 * scale))
                                    glow.fill(basePath, with: .color(color.opacity(0.16 * alpha)))
                                }

                                guard highlight.kind == .menhir else { return }

                                let pulse = 0.65 + 0.35 * (0.5 + 0.5 * sin(time * 2 * .pi / 1.4))
                                let auraRect = rect.insetBy(dx: -6 * scale, dy: -6 * scale)
                                let auraPath = Path(roundedRect: auraRect, cornerRadius: cornerRadius + 10 * scale)

                                context.drawLayer { layer in
                                    var aura = layer
                                    aura.blendMode = .plusLighter
                                    aura.addFilter(.shadow(color: color.opacity(0.85 * alpha * pulse), radius: 44 * scale))
                                    aura.addFilter(.shadow(color: color.opacity(0.22 * alpha * pulse), radius: 90 * scale))
                                    aura.fill(auraPath, with: .color(color.opacity(0.10 * alpha * pulse)))
                                }

                                let sparkleCount = 10
                                let ringRadius = (scaledTileSize / 2) + (14 * scale)
                                let rotation = time * 0.9

                                context.drawLayer { layer in
                                    var sparkles = layer
                                    sparkles.blendMode = .plusLighter
                                    sparkles.addFilter(.shadow(color: color.opacity(0.95 * alpha), radius: 12 * scale))

                                    for i in 0..<sparkleCount {
                                        let phase = Double(i) / Double(sparkleCount)
                                        let angle = (2 * .pi * phase) + rotation
                                        let wobble = 2.5 * sin(time * 2.1 + phase * 2 * .pi) * scale

                                        let x = center.x + cos(angle) * (ringRadius + wobble)
                                        let y = center.y + sin(angle) * (ringRadius + wobble)

                                        let dotPulse = 0.35 + 0.65 * (0.5 + 0.5 * sin(time * 2.4 + phase * 2 * .pi))
                                        let dotRadius = (2.2 + 1.4 * dotPulse) * scale
                                        let dotAlpha = min(1.0, dotPulse * 0.85 * alpha)

                                        let dotRect = CGRect(
                                            x: x - dotRadius,
                                            y: y - dotRadius,
                                            width: dotRadius * 2,
                                            height: dotRadius * 2
                                        )
                                        let dotPath = Path(ellipseIn: dotRect)
                                        sparkles.fill(dotPath, with: .color(color.opacity(dotAlpha)))
                                    }
                                }
                            }

                            for player in playersToDraw {
                                guard let highlights = groupsByPlayer[player] else { continue }
                                let color = player.tint
                                let alpha = alphaByPlayer[player] ?? 1.0

                                for highlight in highlights {
                                    drawHighlight(highlight, color: color, alpha: alpha)
                                }
                            }
                        }
                    }
                    .id(state.lastMoveHighlightMode)
                    .transition(.opacity)
                    .allowsHitTesting(false)
                }
            }
        }
        
        private var tileDragGesture: some Gesture {
            DragGesture(coordinateSpace: .global)
                .updating($isDraggingTile) { _, state, _ in
                    guard isInputEnabled else { return }
                    state = true
                }
                .onChanged { value in
                    guard isInputEnabled else { return }
                    if !didAcknowledgeDuringDrag {
                        acknowledgeLastMoves()
                        didAcknowledgeDuringDrag = true
                    }
                    guard state.currentTile != nil,
                          boardSize != .zero,
                          let point = convertToBoardSpace(value.location)
                    else { return }
                    updateGhost(for: point)
                }
                .onEnded { value in
                    defer {
                        resetDrag()
                        didAcknowledgeDuringDrag = false
                    }
                    guard isInputEnabled else { return }
                    guard let point = convertToBoardSpace(value.location) else { return }
                    updateGhost(for: point)
                    guard let coordinate = dragCoordinate, 
                          placementIsValid,
                          let tile = state.currentTile 
                    else { return }
                    
                    let rotation = draftRotation
                    // Optimistic placement: Keep the tile visible until the engine confirms it
                    pendingPlacement = (tile: tile, coordinate: coordinate, rotation: rotation)
                    
                    onPlaceTile(.init(coordinate: coordinate, rotation: rotation))
                }
        }
        
        private var currentTilePreview: some View {
            VStack(alignment: .trailing, spacing: 12) {
                if let tile = state.currentTile {
                    HStack {
                        // Turn Indicator
                        if state.players.indices.contains(state.activePlayerIndex) {
                            Circle()
                                .fill(state.players[state.activePlayerIndex].id.tint)
                                .frame(width: 10, height: 10)
                                .shadow(radius: 2)
                        }
                        
                        Text(isInputEnabled ? "Drag the tile onto the board" : "Waiting for the active player…")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.8))
                    }
                    previewTile(for: tile)
                        .frame(width: previewSize, height: previewSize)
                        .opacity(isDraggingTile || pendingPlacement != nil ? 0 : 1)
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
                    .disabled(!isInputEnabled)
                } else {
                    Text("Waiting for next tile...")
                        .foregroundColor(.white.opacity(0.6))
                        .padding(8)
                        .background(.ultraThinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }
            .contentShape(Rectangle())
            .simultaneousGesture(TapGesture().onEnded {
                acknowledgeLastMoves()
            })
        }
        
        private func color(for debugColor: GameBoardLogic.DebugColor) -> SwiftUI.Color {
            switch debugColor {
                case .red: return .red
                case .green: return .green
                case .black: return .black
                case .white: return .white
            }
        }
        
        private var previewSize: CGFloat {
            tileSize * zoom
        }
        
        private var placementMessageBanner: some View {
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

        private func previewTile(for definition: TileDefinition) -> some View {
            GeometryReader { geo in
                Canvas { context, _ in
                    let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
                    let boardTile = BoardTile(
                        instance: TileInstance(definitionID: definition.id, coordinate: .init(x: 0, y: 0), rotation: draftRotation),
                        definition: definition
                    )
                    context.drawLayer { layer in
                        var mutableLayer = layer
                        draw(tile: boardTile, at: center, in: &mutableLayer, tileSize: min(geo.size.width, geo.size.height))
                    }
                }
            }
            .frame(width: previewSize, height: previewSize)
        }
        
        private func ghostOverlay(tile: TileDefinition, coordinate: Coordinate, canvasSize: CGSize) -> some View {
            Canvas { context, size in
                let origin = GameBoardLogic.boardOrigin(size: size, offset: boardOffset)
                let center = GameBoardLogic.point(for: coordinate, origin: origin, tileSize: tileSize, zoom: zoom)
                let ghostSize = tileSize * zoom
                let scale = max(0.5, ghostSize / tileSize)
                let ghostTile = BoardTile(
                    instance: TileInstance(definitionID: tile.id, coordinate: coordinate, rotation: draftRotation),
                    definition: tile
                )
                context.drawLayer { layer in
                    var drawingContext = layer
                    draw(tile: ghostTile, at: center, in: &drawingContext, tileSize: ghostSize)
                    
                    let rect = CGRect(
                        x: center.x - (ghostSize / 2),
                        y: center.y - (ghostSize / 2),
                        width: ghostSize,
                        height: ghostSize
                    )
                    let overlayColor: Color = placementIsValid ? .white.opacity(0.2) : .red.opacity(0.35)
                    drawingContext.fill(Path(rect), with: .color(overlayColor))
                    let borderColor: Color = placementIsValid ? .green : .red
                    drawingContext.stroke(Path(rect), with: .color(borderColor), lineWidth: 3 * scale)
                }
            }
            .frame(width: canvasSize.width, height: canvasSize.height)
            .allowsHitTesting(false)
        }
        
        private func optimisticOverlay(tile: TileDefinition, coordinate: Coordinate, rotation: Rotation, canvasSize: CGSize) -> some View {
            Canvas { context, size in
                let origin = GameBoardLogic.boardOrigin(size: size, offset: boardOffset)
                let center = GameBoardLogic.point(for: coordinate, origin: origin, tileSize: tileSize, zoom: zoom)
                let ghostSize = tileSize * zoom
                let ghostTile = BoardTile(
                    instance: TileInstance(definitionID: tile.id, coordinate: coordinate, rotation: rotation),
                    definition: tile
                )
                context.drawLayer { layer in
                    var drawingContext = layer
                    draw(tile: ghostTile, at: center, in: &drawingContext, tileSize: ghostSize)
                }
            }
            .frame(width: canvasSize.width, height: canvasSize.height)
            .allowsHitTesting(false)
        }
        
        private func draw(
            tile: BoardTile,
            at center: CGPoint,
            in context: inout GraphicsContext,
            tileSize: CGFloat,
            topology: TopologySnapshot? = nil
        ) {
            let scale = max(0.5, tileSize / self.tileSize)
            let rect = CGRect(x: center.x - tileSize / 2, y: center.y - tileSize / 2, width: tileSize, height: tileSize)
            
            if state.renderMode == .assets {
                // Asset Mode
                var layerContext = context
                layerContext.translateBy(x: center.x, y: center.y)
                let angle = Angle.degrees(Double(tile.instance.rotation.angle))
                layerContext.rotate(by: angle)
                layerContext.translateBy(x: -center.x, y: -center.y)
                
                // Draw the image
                // Assets are namespaced in Xcode (folder: TILES_DEBUG_SVG1)
                let imageName = "TILES_DEBUG_SVG1/\(tile.definition.id)"
                if let resolved = context.resolveSymbol(id: imageName) {
                    layerContext.draw(resolved, in: rect)
                } else {
                    // Try loading directly (standard Image)
                    let image = Image(imageName)
                    layerContext.draw(image, in: rect)
                }
                
                // Draw minimal overlay for debugging (coordinates/IDs) if needed?
                // For now, let's keep visual anchors and occupants as they are essential for gameplay.
                // We might want to hide the complex skeleton lines.
                
            } else {
                GameBoardSkeletonRenderer.render(
                    tile: tile,
                    rect: rect,
                    scale: scale,
                    context: &context,
                    colorForPalette: GameBoardSkeletonRenderer.color(for:)
                )
            }
            
            // Common Overlays (Meeples, Anchors)
            // In Asset mode, we might not need connection lines, but anchors/meeples are needed.
            // Let's draw visual anchors and occupants on top of assets too.
            if state.renderMode == .skeleton {
                drawVisualAnchors(for: tile, in: rect, scale: scale, context: &context)
            }
            drawMeepleOccupants(for: tile, in: rect, scale: scale, topology: topology, context: &context)
        }
        
        private func updateGhost(for location: CGPoint) {
            guard let definition = state.currentTile,
                  let coordinate = GameBoardLogic.coordinate(
                    for: location,
                    boardSize: boardSize,
                    boardOffset: boardOffset,
                    tileSize: tileSize,
                    zoom: zoom
                  ) else {
                resetDrag()
                return
            }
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
            GameBoardLogic.boardSpacePoint(globalPoint: globalPoint, boardFrame: boardFrame)
        }
        
        private func drawVisualAnchors(for tile: BoardTile, in rect: CGRect, scale: CGFloat, context: inout GraphicsContext) {
            guard let anchors = tile.definition.visualAnchors?.features else { return }
            for anchor in anchors {
                var point = CGPoint(
                    x: rect.minX + CGFloat(anchor.x) * rect.width,
                    y: rect.minY + CGFloat(anchor.y) * rect.height
                )
                point = GameBoardLogic.rotate(point, around: rect.center, rotation: tile.instance.rotation)
                var overlay = Path()
                let dot: CGFloat = 3 * scale
                overlay.addEllipse(in: CGRect(x: point.x - dot, y: point.y - dot, width: dot * 2, height: dot * 2))
                context.fill(overlay, with: .color(.white))
            }
        }
        
        private func drawMeepleOccupants(for tile: BoardTile, in rect: CGRect, scale: CGFloat, topology: TopologySnapshot?, context: inout GraphicsContext) {
            guard let topology,
                  let connectionMap = topology.tileFeatures[tile.instance.coordinate]
            else { return }
            
            let anchorLookup = Dictionary(uniqueKeysWithValues: tile.definition.visualAnchors?.features.map { ($0.connectionID, $0) } ?? [])
            var featureConnections: [FeatureID: [Int]] = [:]
            for (connectionID, featureID) in connectionMap {
                featureConnections[featureID, default: []].append(connectionID)
            }
            
            var legacyRendered: Set<FeatureID> = []
            
            for (featureID, connections) in featureConnections {
                guard let feature = topology.features[featureID], !feature.occupants.isEmpty else { continue }
                
                let occupantsOnTile = feature.occupants.filter { occupant in
                    occupant.placement?.coordinate == tile.instance.coordinate
                }
                
                if !occupantsOnTile.isEmpty {
                    for occupant in occupantsOnTile {
                        let anchor = anchorForOccupant(occupant,
                                                       fallbackConnectionID: connections.first,
                                                       tile: tile,
                                                       anchorLookup: anchorLookup)
                        let point = GameBoardLogic.rotatedAnchorPoint(for: anchor, in: rect, rotation: tile.instance.rotation)
                        draw(occupant: occupant, at: point, scale: scale, in: &context)
                    }
                    continue
                }
                
                guard !legacyRendered.contains(featureID),
                      let connectionID = connections.first,
                      let connection = tile.definition.connections.first(where: { $0.id == connectionID })
                else { continue }
                
                let anchor = anchorLookup[connectionID] ?? GameBoardLogic.fallbackVisualAnchor(for: connection)
                let basePoint = GameBoardLogic.rotatedAnchorPoint(for: anchor, in: rect, rotation: tile.instance.rotation)
                draw(occupants: feature.occupants, at: basePoint, scale: scale, in: &context)
                legacyRendered.insert(featureID)
            }
        }
        
        private func anchorForOccupant(
            _ occupant: PieceOccupant,
            fallbackConnectionID: Int?,
            tile: BoardTile,
            anchorLookup: [Int: VisualAnchor]
        ) -> VisualAnchor {
            if let placement = occupant.placement,
               let connectionID = placement.connectionID {
                if let anchor = anchorLookup[connectionID] {
                    return anchor
                }
                if let connection = tile.definition.connections.first(where: { $0.id == connectionID }) {
                    return GameBoardLogic.fallbackVisualAnchor(for: connection)
                }
            }
            
            if let fallbackID = fallbackConnectionID,
               let connection = tile.definition.connections.first(where: { $0.id == fallbackID }) {
                return anchorLookup[fallbackID] ?? GameBoardLogic.fallbackVisualAnchor(for: connection)
            }
            
            if let connection = tile.definition.connections.first {
                return anchorLookup[connection.id] ?? GameBoardLogic.fallbackVisualAnchor(for: connection)
            }
            
            return VisualAnchor(connectionID: -1, type: FeatureType.grassland.rawValue, x: 0.5, y: 0.5)
        }
        
        private func draw(occupant: PieceOccupant, at point: CGPoint, scale: CGFloat, in context: inout GraphicsContext) {
            draw(occupants: [occupant], at: point, scale: scale, spread: false, in: &context)
        }
        
        private func draw(occupants: [PieceOccupant], at point: CGPoint, scale: CGFloat, spread: Bool = true, in context: inout GraphicsContext) {
            let total = max(1, occupants.count)
            let baseline = spread ? CGFloat(total - 1) / 2.0 : 0
            for (index, occupant) in occupants.enumerated() {
                let offsetX = spread ? (CGFloat(index) - baseline) * 14 * scale : 0
                let position = CGPoint(x: point.x + offsetX, y: point.y)
                let size: CGFloat = 16 * scale
                let rect = CGRect(x: position.x - size / 2, y: position.y - size / 2, width: size, height: size)
                
                var circle = Path()
                circle.addEllipse(in: rect)
                context.fill(circle, with: .color(occupant.player.tint))
                context.stroke(circle, with: .color(.black.opacity(0.5)), lineWidth: 1 * scale)
                
                let symbol = GameBoardLogic.symbol(for: occupant.piece)
                let text = Text(symbol)
                    .font(.system(size: 8 * scale))
                    .foregroundStyle(Color.black)
                context.draw(text, at: CGPoint(x: rect.midX, y: rect.midY))
            }
        }
        
        private func featureSlots(for connectionID: Int, in coordinate: Coordinate, connectionLookup: [Int: TileConnection]) -> [EdgeSlot] {
            guard let topology = topologySnapshot,
                  let tile = state.tile(for: coordinate),
                  let connection = connectionLookup[connectionID] else { return [] }
            return GameBoardLogic.featureSlots(
                for: connectionID,
                coordinate: coordinate,
                topology: topology,
                tileDefinition: tile.definition,
                connection: connection
            )
        }
        
        private func rotateClockwise() {
            acknowledgeLastMoves()
            let next = draftRotation.rotatedClockwise
            onSetDraftRotation(next)
        }
        
        private func rotateCounterClockwise() {
            acknowledgeLastMoves()
            let next = draftRotation.rotatedCounterClockwise
            onSetDraftRotation(next)
        }
        
        private var debugPanel: some View {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Phase: \(state.phase.label)")
                        .font(.caption)
                        .foregroundStyle(Color.white.opacity(0.85))
                    Text("Current tile: \(state.currentTile?.id ?? "–")")
                        .font(.caption2)
                        .foregroundColor(.white.opacity(0.75))
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
                
                Picker("Mode", selection: $state.renderMode) {
                    ForEach(RenderMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                
                Picker("DB", selection: $state.databaseMode) {
                    ForEach(TileDatabaseMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                
                Picker("Overlay", selection: $state.featureOverlayMode) {
                    ForEach(UI.GameBoard.GameBoardState.FeatureOverlayMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()

                Toggle("Hide my highlights", isOn: $state.hideMyLastMoveHighlights)
                    .font(.caption)
                    .foregroundStyle(.white)
                    .tint(.blue)

                Toggle("Connection Indicators", isOn: $state.showConnectionIndicators)
                    .font(.caption)
                    .foregroundStyle(.white)
                    .tint(.blue)
            }
            .padding(12)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }

        private var finalScoringBanner: some View {
            Group {
                if GameBoardLogic.shouldShowFinalScoring(state.phase) {
                    Text("Final scoring in progress")
                        .font(.callout.bold())
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 8)
                        .background(Color.orange.opacity(0.9))
                        .clipShape(Capsule())
                        .shadow(radius: 8)
                }
            }
        }
    }
}

extension PlayerColor {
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

private extension FeatureType {
    var displayName: String {
        switch self {
            case .forest: return "Forest"
            case .grassland: return "Grassland"
            case .riverSegment: return "River Segment"
            case .riverSystem: return "River System"
            case .lake: return "Lake"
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

extension CGRect {
    var center: CGPoint { CGPoint(x: midX, y: midY) }
}
