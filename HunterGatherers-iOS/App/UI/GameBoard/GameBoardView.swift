import SwiftUI
import Relux
import HunterGatherersCore
import HunterGatherersGameLoop

extension UI.GameBoard {
    struct View: SwiftUI.View {
        @ObservedObject var state: GameBoardState
        @State private var boardOffset: CGSize = .zero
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
                            drawDebugFeatureInfo(
                                for: coordinate,
                                origin: origin,
                                canvasSize: size,
                                in: &context,
                                tileSize: tileSize * zoom
                            )
                        }
                    }
                    .background(Color.black.opacity(0.95))
                    .coordinateSpace(name: "boardSpace")
                    
                    // Gesture handling layer (transparent)
                    BoardGestureView(zoom: $zoom, offset: $boardOffset)
                    
                    if let coordinate = dragCoordinate,
                       let tile = state.currentTile,
                       let size = optionalBoardSize {
                        ghostOverlay(tile: tile,
                                     coordinate: coordinate,
                                     canvasSize: size)
                    }
                    
                    if state.isHUDVisible {
                        scoreboardPanel
                            .padding()
                            .transition(.move(edge: .top).combined(with: .opacity))
                            .zIndex(100)
                    }
                    
                    Button(action: {
                        withAnimation(.easeInOut(duration: 0.3)) {
                            state.isHUDVisible.toggle()
                        }
                    }) {
                        Image(systemName: state.isHUDVisible ? "eye.slash.fill" : "eye.fill")
                            .font(.system(size: 20))
                            .foregroundColor(.white)
                            .padding(12)
                            .background(.ultraThinMaterial)
                            .clipShape(Circle())
                            .shadow(radius: 4)
                    }
                    .padding()
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                    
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
                    
                    finalScoringBanner
                        .padding(.top)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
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
                .onChange(of: state.databaseMode) { _ in
                    Task {
                        await EntryPoint.restartGame()
                    }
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
        
        private var topologySnapshot: TopologySnapshot? { state.topology }
        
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
                    let draftRotation = draftRotation
                    performAsync {
                        GameEffect.placeTile(.init(coordinate: coordinate, rotation: draftRotation))
                    }
                }
        }
        
        private var currentTilePreview: some SwiftUI.View {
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
                        
                        Text("Drag the tile onto the board")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.8))
                    }
                    previewTile(for: tile)
                        .frame(width: previewSize, height: previewSize)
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

        private var previewSize: CGFloat {
            tileSize * zoom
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
            
            let rotation = state.tiles[highlights.tileCoordinate]?.instance.rotation ?? .degrees0
            let layoutItems = resolveButtonLayout(highlights: highlights.anchors, rect: rect, rotation: rotation)

            return ZStack {
                ForEach(layoutItems, id: \.highlight.id) { item in
                    Button(action: { handleHighlightTap(item.highlight) }) {
                        HStack(spacing: 6) {
                            Image(systemName: iconName(for: item.highlight))
                                .font(.caption)
                            Text(label(for: item.highlight))
                                .font(.caption2)
                                .lineLimit(1)
                        }
                        .foregroundColor(.black)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(backgroundColor(for: item.highlight))
                        .clipShape(Capsule())
                        .shadow(radius: 2)
                    }
                    .disabled(!isHighlightEnabled(item.highlight))
                    .position(item.position)
                }
            }
            .frame(width: canvasSize.width, height: canvasSize.height)
        }
        
        private func resolveButtonLayout(
            highlights: [MeepleHighlights.AnchorHighlight],
            rect: CGRect,
            rotation: Rotation
        ) -> [(highlight: MeepleHighlights.AnchorHighlight, position: CGPoint)] {
            
            // 1. Group by connection
            let grouped = Dictionary(grouping: highlights, by: { $0.connectionID })
            var items: [(highlight: MeepleHighlights.AnchorHighlight, position: CGPoint)] = []
            
            // 2. Initial Placement & Stacking
            let sortedKeys = grouped.keys.sorted()
            
            for connectionID in sortedKeys {
                let groupItems = grouped[connectionID]!.sorted { lhs, rhs in
                    if case .hut = lhs.kind { return false }
                    return true
                }
                
                let anchor = groupItems[0].anchor
                let basePosition = rotatedAnchorPoint(for: anchor, in: rect, rotation: rotation)
                let count = groupItems.count
                let spacing: CGFloat = 28
                
                for (index, highlight) in groupItems.enumerated() {
                    let yOffset = CGFloat(index) * spacing - (CGFloat(count - 1) * (spacing / 2))
                    let position = CGPoint(x: basePosition.x, y: basePosition.y + yOffset)
                    items.append((highlight, position))
                }
            }
            
            // 3. Collision Resolution
            // Sort by Y to process top-down
            items.sort { $0.position.y < $1.position.y }
            
            // Simple iterative solver
            // Estimated button size (includes padding/shadow margin)
            let buttonHeight: CGFloat = 34
            let buttonWidth: CGFloat = 140
            
            for i in 0..<items.count {
                for j in (i + 1)..<items.count {
                    let posA = items[i].position
                    let posB = items[j].position
                    
                    let dy = abs(posA.y - posB.y)
                    let dx = abs(posA.x - posB.x)
                    
                    // Check intersection
                    if dy < buttonHeight && dx < buttonWidth {
                        // Collision detected. Move the lower one (B) down.
                        // Amount to move: overlap amount + minimal padding
                        let overlap = buttonHeight - dy
                        items[j].position.y += (overlap + 4)
                    }
                }
                
                // Re-sort locally if needed? No, just pushing down preserves relative Y order mostly.
                // But multiple overlaps might require multiple passes or a smarter layout engine.
                // For < 10 items, simple pair check is okay but might cascade poorly.
                // Let's try purely accumulative push?
                // No, just simple check against previous processed items is safer?
                // The O(N^2) above checks everything below against current.
            }
            
            return items
        }

        private func layoutHighlights(_ anchors: [MeepleHighlights.AnchorHighlight], in rect: CGRect) -> [(highlight: MeepleHighlights.AnchorHighlight, position: CGPoint)] {
            // Group anchors by normalized anchor point to avoid overlapping badges.
            let groups = Dictionary(grouping: anchors) { anchor in
                AnchorKey(x: anchor.anchor.x, y: anchor.anchor.y)
            }

            var positioned: [(MeepleHighlights.AnchorHighlight, CGPoint)] = []
            let spacing: CGFloat = 22

            for group in groups.values {
                let sorted = group.sorted { $0.id < $1.id }
                guard let first = sorted.first else { continue }
                let base = CGPoint(
                    x: rect.minX + CGFloat(first.anchor.x) * rect.width,
                    y: rect.minY + CGFloat(first.anchor.y) * rect.height
                )
                let mid = CGFloat(sorted.count - 1) / 2
                for (idx, item) in sorted.enumerated() {
                    let dy = (CGFloat(idx) - mid) * spacing
                    let pos = CGPoint(x: base.x, y: base.y + dy)
                    positioned.append((item, pos))
                }
            }

            return positioned
        }

        private struct AnchorKey: Hashable {
            let x: Double
            let y: Double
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
            switch highlight.featureType {
                case .forest: return Color.green.opacity(0.85)
                case .grassland: return Color.yellow.opacity(0.85)
                case .riverSegment, .riverSystem: return Color.blue.opacity(0.85)
            }
        }

        private func label(for highlight: MeepleHighlights.AnchorHighlight) -> String {
            let base: String
            switch highlight.featureType {
            case .forest: base = "Forest"
            case .grassland: base = "Field"
            case .riverSegment, .riverSystem: base = "River"
            }
            switch highlight.kind {
            case .hut: return "\(base) #\(highlight.featureID.rawValue) • Hut"
            case let .meeple(pose):
                switch pose {
                case .standing:
                    let role = (highlight.featureType == .riverSegment || highlight.featureType == .riverSystem) ? "Fisherman" : "Meeple"
                    return "\(base) #\(highlight.featureID.rawValue) • \(role)"
                case .lying: return "\(base) #\(highlight.featureID.rawValue) • Hunter"
                }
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
            guard state.meepleHighlights.anchors.contains(where: { $0.id == highlight.id }) else {
                return
            }
            let coordinate = state.meepleHighlights.tileCoordinate
            switch highlight.kind {
                case let .meeple(pose):
                    performAsync {
                        GameEffect.placeMeeple(.init(featureID: highlight.featureID,
                                                     pose: pose,
                                                     coordinate: coordinate,
                                                     connectionID: highlight.connectionID))
                    }
                case .hut:
                    performAsync {
                        GameEffect.placeHut(.init(featureID: highlight.featureID,
                                                  coordinate: coordinate,
                                                  connectionID: highlight.connectionID))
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
            .frame(width: previewSize, height: previewSize)
        }
        
        private func ghostOverlay(tile: TileDefinition, coordinate: Coordinate, canvasSize: CGSize) -> some SwiftUI.View {
            Canvas { context, size in
                let origin = boardOrigin(for: size)
                let center = point(for: coordinate, in: size, origin: origin)
                let ghostSize = tileSize * zoom
                let scale = max(0.5, ghostSize / tileSize)
                let ghostTile = BoardTile(
                    instance: TileInstance(definitionID: tile.id, coordinate: coordinate, rotation: draftRotation),
                    definition: tile
                )
                
                var drawingContext = context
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
            .frame(width: canvasSize.width, height: canvasSize.height)
            .allowsHitTesting(false)
        }
        
        private func draw(
            tile: BoardTile,
            at center: CGPoint,
            in context: inout GraphicsContext,
            tileSize: CGFloat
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
                // Skeleton Mode (Legacy)
                let background = Path(rect)
                context.fill(background, with: .color(Color.gray.opacity(0.35)))
                let strokeStyle = StrokeStyle(lineWidth: 1.5 * scale, lineJoin: .round)
                context.stroke(background, with: .color(Color.white.opacity(0.2)), style: strokeStyle)
                
                let edges = tile.rotatedEdges()
                for direction in Direction.cardinals {
                    guard let terrain = edges[direction] else { continue }
                    let edgeRect = edgeRect(for: direction, baseRect: rect, thickness: tileSize * 0.15)
                    context.fill(Path(edgeRect), with: .color(color(for: terrain)))
                }
                
                let centerRect = rect.insetBy(dx: tileSize * 0.3, dy: tileSize * 0.3)
                context.fill(Path(centerRect), with: .color(Color.white.opacity(0.85)))
                
                drawSlotOverlays(for: tile, in: rect, scale: scale, context: &context)
                drawConnections(for: tile, in: rect, scale: scale, context: &context)
            }
            
            // Common Overlays (Meeples, Anchors)
            // In Asset mode, we might not need connection lines, but anchors/meeples are needed.
            // Let's draw visual anchors and occupants on top of assets too.
            if state.renderMode == .skeleton {
                drawVisualAnchors(for: tile, in: rect, scale: scale, context: &context)
            }
            drawMeepleOccupants(for: tile, in: rect, scale: scale, topology: topologySnapshot, context: &context)
        }

        private func drawSlotOverlays(for tile: BoardTile, in rect: CGRect, scale: CGFloat, context: inout GraphicsContext) {
            let featureMap = topologySnapshot?.tileFeatures[tile.instance.coordinate] ?? [:]
            guard tile.definition.connections.contains(where: { !$0.slots.isEmpty }) else { return }
            for connection in tile.definition.connections where !connection.slots.isEmpty {
                let rotatedSlots = connection.slots.map { $0.rotated(by: tile.instance.rotation) }
                let connectionColor = color(for: connection.featureType).opacity(0.55)
                var bounding: CGRect?
                for slot in rotatedSlots {
                    let slotRect = slotRectangle(for: slot, baseRect: rect)
                    context.fill(Path(slotRect), with: .color(connectionColor))
                    bounding = bounding.map { $0.union(slotRect) } ?? slotRect
                }
                if let box = bounding {
                    let bg = Path(roundedRect: box.insetBy(dx: box.width * -0.05, dy: box.height * -0.05), cornerRadius: 4)
                    context.stroke(bg, with: .color(Color.black.opacity(0.25)), lineWidth: 1 * scale)
                }
            }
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
                case .forest: return Color.green.opacity(0.7)
                case .riverSegment, .riverSystem: return Color.blue.opacity(0.7)
                case .grassland: return Color.yellow.opacity(0.65)
            }
        }

        private func slotRectangle(for slot: EdgeSlot, baseRect: CGRect) -> CGRect {
            let edgeThickness = min(baseRect.width, baseRect.height) * 0.15
            let thirdW = baseRect.width / 3
            let thirdH = baseRect.height / 3
            switch slot {
            case .nLeft:
                return CGRect(x: baseRect.minX, y: baseRect.minY, width: thirdW, height: edgeThickness)
            case .nCenter:
                return CGRect(x: baseRect.minX + thirdW, y: baseRect.minY, width: thirdW, height: edgeThickness)
            case .nRight:
                return CGRect(x: baseRect.minX + 2 * thirdW, y: baseRect.minY, width: thirdW, height: edgeThickness)
            case .sLeft:
                return CGRect(x: baseRect.minX, y: baseRect.maxY - edgeThickness, width: thirdW, height: edgeThickness)
            case .sCenter:
                return CGRect(x: baseRect.minX + thirdW, y: baseRect.maxY - edgeThickness, width: thirdW, height: edgeThickness)
            case .sRight:
                return CGRect(x: baseRect.minX + 2 * thirdW, y: baseRect.maxY - edgeThickness, width: thirdW, height: edgeThickness)
            case .eLeft:
                return CGRect(x: baseRect.maxX - edgeThickness, y: baseRect.minY + 2 * thirdH, width: edgeThickness, height: thirdH)
            case .eCenter:
                return CGRect(x: baseRect.maxX - edgeThickness, y: baseRect.minY + thirdH, width: edgeThickness, height: thirdH)
            case .eRight:
                return CGRect(x: baseRect.maxX - edgeThickness, y: baseRect.minY, width: edgeThickness, height: thirdH)
            case .wLeft:
                return CGRect(x: baseRect.minX, y: baseRect.minY + 2 * thirdH, width: edgeThickness, height: thirdH)
            case .wCenter:
                return CGRect(x: baseRect.minX, y: baseRect.minY + thirdH, width: edgeThickness, height: thirdH)
            case .wRight:
                return CGRect(x: baseRect.minX, y: baseRect.minY, width: edgeThickness, height: thirdH)
            }
        }
        
        private func boardOrigin(for size: CGSize) -> CGPoint {
            CGPoint(
                x: (size.width / 2) + boardOffset.width,
                y: (size.height / 2) + boardOffset.height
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
        
        private func drawConnections(for tile: BoardTile, in rect: CGRect, scale: CGFloat, context: inout GraphicsContext) {
            for connection in tile.definition.connections {
                let start = anchorPoint(for: connection.from, in: rect, rotation: tile.instance.rotation)
                let end = anchorPoint(for: connection.to, in: rect, rotation: tile.instance.rotation)
                
                var path = Path()
                path.move(to: start)
                path.addLine(to: end)
                
                let stroke = StrokeStyle(lineWidth: 2 * scale, lineCap: .round)
                context.stroke(path,
                               with: .color(color(for: connection.featureType).opacity(0.6)),
                               style: stroke)
            }
        }
        
        private func drawVisualAnchors(for tile: BoardTile, in rect: CGRect, scale: CGFloat, context: inout GraphicsContext) {
            guard let anchors = tile.definition.visualAnchors?.features else { return }
            for anchor in anchors {
                var point = CGPoint(
                    x: rect.minX + CGFloat(anchor.x) * rect.width,
                    y: rect.minY + CGFloat(anchor.y) * rect.height
                )
                point = rotate(point, around: rect.center, rotation: tile.instance.rotation)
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
                        let point = rotatedAnchorPoint(for: anchor, in: rect, rotation: tile.instance.rotation)
                        draw(occupant: occupant, at: point, scale: scale, in: &context)
                    }
                    continue
                }
                
                guard !legacyRendered.contains(featureID),
                      let connectionID = connections.first,
                      let connection = tile.definition.connections.first(where: { $0.id == connectionID })
                else { continue }
                
                let anchor = anchorLookup[connectionID] ?? fallbackVisualAnchor(for: connection)
                let basePoint = rotatedAnchorPoint(for: anchor, in: rect, rotation: tile.instance.rotation)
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
                    return fallbackVisualAnchor(for: connection)
                }
            }
            
            if let fallbackID = fallbackConnectionID,
               let connection = tile.definition.connections.first(where: { $0.id == fallbackID }) {
                return anchorLookup[fallbackID] ?? fallbackVisualAnchor(for: connection)
            }
            
            if let connection = tile.definition.connections.first {
                return anchorLookup[connection.id] ?? fallbackVisualAnchor(for: connection)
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
                
                let symbol = symbol(for: occupant.piece)
                let text = Text(symbol)
                    .font(.system(size: 8 * scale))
                    .foregroundStyle(Color.black)
                context.draw(text, at: CGPoint(x: rect.midX, y: rect.midY))
            }
        }
        
        private func drawDebugFeatureInfo(
            for coordinate: Coordinate,
            origin: CGPoint,
            canvasSize: CGSize,
            in context: inout GraphicsContext,
            tileSize: CGFloat
        ) {
            guard let topology = topologySnapshot,
                  let connectionMap = topology.tileFeatures[coordinate],
                  let tile = state.tiles[coordinate]
            else { return }

            let baseRect = CGRect(
                x: origin.x + CGFloat(coordinate.x) * tileSize - tileSize / 2,
                y: origin.y - CGFloat(coordinate.y) * tileSize - tileSize / 2,
                width: tileSize,
                height: tileSize
            )

            let insetRect = baseRect.insetBy(dx: tileSize * 0.08, dy: tileSize * 0.08)
            let scale = max(0.5, tileSize / self.tileSize)

            var drawnFeatures: Set<FeatureID> = []

            for (connectionID, featureID) in connectionMap {
                // 1. Draw Slot Indicators (Red/Green Dots) - Keep these for all connections
                guard let feature = topology.features[featureID] else { continue }
                let isOpen = feature.openConnectors > 0
                
                let rawSlots = featureSlots(for: connectionID, in: coordinate)
                let rotation = tile.instance.rotation
                let slots = rawSlots.map { $0.rotated(by: rotation) }
                
                                for slot in slots {
                                    let p = slotPoint(slot, in: baseRect)
                                    // Increased dot size to cover static asset debug markers
                                    let r: CGFloat = 4 * scale
                                    var dot = Path()
                                    dot.addEllipse(in: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2))
                                    let color: Color = isOpen ? .red : .green
                                    context.fill(dot, with: .color(color.opacity(0.9)))
                                    context.stroke(dot, with: .color(.black.opacity(0.8)), lineWidth: 1 * scale)
                                }
                // 2. Draw Feature ID Badge - Only once per feature per tile, centered on the feature
                guard !drawnFeatures.contains(featureID) else { continue }
                drawnFeatures.insert(featureID)

                // Find a stable visual anchor for the badge
                let anchorPos: CGPoint
                if let anchor = tile.definition.visualAnchors?.features.first(where: { $0.connectionID == connectionID }) {
                     anchorPos = rotatedAnchorPoint(for: anchor, in: baseRect, rotation: rotation)
                } else if let connection = tile.definition.connections.first(where: { $0.id == connectionID }) {
                    let fallback = fallbackVisualAnchor(for: connection)
                    anchorPos = rotatedAnchorPoint(for: fallback, in: baseRect, rotation: rotation)
                } else {
                    anchorPos = CGPoint(x: baseRect.midX, y: baseRect.midY)
                }

                let label = "F\(featureID.rawValue)"
                let text = Text(label)
                    .font(.system(size: 8 * scale, weight: .bold))
                    .foregroundColor(isOpen ? .white : .black)

                let resolved = context.resolve(text)
                let textSize = resolved.measure(in: .zero)
                let badgeRect = CGRect(
                    x: anchorPos.x - textSize.width / 2 - 4 * scale,
                    y: anchorPos.y - textSize.height / 2 - 2 * scale,
                    width: textSize.width + 8 * scale,
                    height: textSize.height + 4 * scale
                )
                let badgePath = Path(roundedRect: badgeRect, cornerRadius: 4 * scale)
                
                // Green background for closed, Dark Gray for open (less intrusive than red)
                let badgeColor = isOpen ? Color.black.opacity(0.7) : Color.green.opacity(0.9)
                
                context.fill(badgePath, with: .color(badgeColor))
                context.stroke(badgePath, with: .color(.white.opacity(0.5)), lineWidth: 1.5 * scale)
                context.draw(resolved, at: anchorPos, anchor: .center)
            }
        }

        private func featureSlots(for connectionID: Int, in coordinate: Coordinate) -> [EdgeSlot] {
            guard
                let topology = topologySnapshot,
                let featureID = topology.tileFeatures[coordinate]?[connectionID],
                topology.features[featureID] != nil,
                let tile = state.tiles[coordinate],
                let connection = tile.definition.connections.first(where: { $0.id == connectionID })
            else { return [] }

            return connection.slots.isEmpty
                ? connection.cardinalDirections.flatMap { $0.fullSlots }
                : connection.slots
        }

        private func slotPoint(_ slot: EdgeSlot, in rect: CGRect) -> CGPoint {
            let xMid = rect.midX
            let yMid = rect.midY
            switch slot {
            case .nLeft: return CGPoint(x: rect.minX + rect.width * 0.2, y: rect.minY)
            case .nCenter: return CGPoint(x: xMid, y: rect.minY)
            case .nRight: return CGPoint(x: rect.maxX - rect.width * 0.2, y: rect.minY)
            case .eLeft: return CGPoint(x: rect.maxX, y: rect.minY + rect.height * 0.2)
            case .eCenter: return CGPoint(x: rect.maxX, y: yMid)
            case .eRight: return CGPoint(x: rect.maxX, y: rect.maxY - rect.height * 0.2)
            case .sLeft: return CGPoint(x: rect.maxX - rect.width * 0.2, y: rect.maxY)
            case .sCenter: return CGPoint(x: xMid, y: rect.maxY)
            case .sRight: return CGPoint(x: rect.minX + rect.width * 0.2, y: rect.maxY)
            case .wLeft: return CGPoint(x: rect.minX, y: rect.maxY - rect.height * 0.2)
            case .wCenter: return CGPoint(x: rect.minX, y: yMid)
            case .wRight: return CGPoint(x: rect.minX, y: rect.minY + rect.height * 0.2)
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
        
        private func rotatedAnchorPoint(for anchor: VisualAnchor, in rect: CGRect, rotation: Rotation) -> CGPoint {
            var point = CGPoint(
                x: rect.minX + CGFloat(anchor.x) * rect.width,
                y: rect.minY + CGFloat(anchor.y) * rect.height
            )
            point = rotate(point, around: rect.center, rotation: rotation)
            return point
        }
        
        private func fallbackVisualAnchor(for connection: TileConnection) -> VisualAnchor {
            // 1. Try to calculate center from explicit slots
            if !connection.slots.isEmpty {
                let points = connection.slots.map { slotNormalizedPosition($0) }
                let avgX = points.map(\.x).reduce(0, +) / CGFloat(points.count)
                let avgY = points.map(\.y).reduce(0, +) / CGFloat(points.count)
                // Pull towards center slightly to avoid edge clipping
                let centeredX = 0.5 + (avgX - 0.5) * 0.7
                let centeredY = 0.5 + (avgY - 0.5) * 0.7
                return VisualAnchor(connectionID: connection.id, type: connection.featureType.rawValue, x: centeredX, y: centeredY)
            }
            
            // 2. Fallback to cardinal directions
            let directions = connection.cardinalDirections
            if !directions.isEmpty {
                let points = directions.compactMap { directionNormalizedPosition($0) }
                if !points.isEmpty {
                    let avgX = points.map(\.x).reduce(0, +) / CGFloat(points.count)
                    let avgY = points.map(\.y).reduce(0, +) / CGFloat(points.count)
                    return VisualAnchor(connectionID: connection.id, type: connection.featureType.rawValue, x: avgX, y: avgY)
                }
            }
            
            // 3. Absolute fallback
            return VisualAnchor(connectionID: connection.id, type: connection.featureType.rawValue, x: 0.5, y: 0.5)
        }
        
        private func slotNormalizedPosition(_ slot: EdgeSlot) -> CGPoint {
            switch slot {
            case .nLeft:   return CGPoint(x: 0.2, y: 0.05)
            case .nCenter: return CGPoint(x: 0.5, y: 0.05)
            case .nRight:  return CGPoint(x: 0.8, y: 0.05)
            
            case .eLeft:   return CGPoint(x: 0.95, y: 0.2)
            case .eCenter: return CGPoint(x: 0.95, y: 0.5)
            case .eRight:  return CGPoint(x: 0.95, y: 0.8)
            
            case .sRight:  return CGPoint(x: 0.2, y: 0.95)
            case .sCenter: return CGPoint(x: 0.5, y: 0.95)
            case .sLeft:   return CGPoint(x: 0.8, y: 0.95)
            
            case .wRight:  return CGPoint(x: 0.05, y: 0.2)
            case .wCenter: return CGPoint(x: 0.05, y: 0.5)
            case .wLeft:   return CGPoint(x: 0.05, y: 0.8)
            }
        }
        
        private func directionNormalizedPosition(_ direction: Direction) -> CGPoint? {
            switch direction {
            case .north: return CGPoint(x: 0.5, y: 0.1)
            case .east:  return CGPoint(x: 0.9, y: 0.5)
            case .south: return CGPoint(x: 0.5, y: 0.9)
            case .west:  return CGPoint(x: 0.1, y: 0.5)
            case .center: return CGPoint(x: 0.5, y: 0.5)
            }
        }
        
        private func symbol(for piece: Piece) -> String {
            switch piece {
                case .hut: return "▲"
                case let .tribeMember(pose):
                    switch pose {
                        case .standing: return "S"
                        case .lying: return "H"
                    }
            }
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
        
        private var scoreboardPanel: some SwiftUI.View {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Phase: \(state.phase.label)")
                        .font(.caption)
                        .foregroundStyle(Color.white.opacity(0.8))
                    Text("Current tile: \(state.currentTile?.id ?? "–")")
                        .font(.caption2)
                        .foregroundColor(.white.opacity(0.7))
                }
                
                ForEach(Array(state.players.enumerated()), id: \.offset) { entry in
                    scoreboardRow(for: entry.element, index: entry.offset)
                }
                
                Divider().background(Color.white.opacity(0.2))

                deckStacks
                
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
                
                if let bonus = state.bonusStatus {
                    bonusBanner(for: bonus)
                }

                if let scoreEvent = state.lastScoreEvent {
                    lastScoreEventView(scoreEvent)
                }
            }
            .padding(12)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        
        private var deckStacks: some SwiftUI.View {
            let isBonus = state.deckState.isBonusTurn
            let activePlayerColor = state.players.indices.contains(state.activePlayerIndex)
                ? state.players[state.activePlayerIndex].id.tint
                : .clear

            return HStack(spacing: 20) {
                HStack(spacing: 6) {
                    if !isBonus {
                        turnIndicatorDot(color: activePlayerColor)
                    }
                    DeckStackView(
                        type: .regular,
                        count: state.deckState.regularDeckCount,
                        isActive: !isBonus
                    )
                }
                
                HStack(spacing: 6) {
                    if isBonus {
                        turnIndicatorDot(color: activePlayerColor)
                    }
                    DeckStackView(
                        type: .menhir,
                        count: state.deckState.menhirDeckCount,
                        isActive: isBonus
                    )
                }
            }
        }
        
        private func turnIndicatorDot(color: Color) -> some SwiftUI.View {
            Circle()
                .fill(color)
                .frame(width: 10, height: 10)
                .shadow(color: .black.opacity(0.5), radius: 1, x: 0, y: 1)
                .overlay(Circle().stroke(Color.white.opacity(0.8), lineWidth: 1))
        }
        
        private func bonusBanner(for status: BonusStatus) -> some SwiftUI.View {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .foregroundColor(.yellow)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Bonus Turn")
                        .font(.caption.bold())
                        .foregroundColor(.white)
                    Text("\(status.player.displayName): \(status.reason)")
                        .font(.caption2)
                        .foregroundColor(.white.opacity(0.85))
                }
                Spacer()
            }
            .padding(10)
            .background(
                LinearGradient(
                    colors: [Color.purple.opacity(0.55), Color.blue.opacity(0.45)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        
        private func lastScoreEventView(_ event: ScoreEvent) -> some SwiftUI.View {
            let winners = event.winners.map { $0.displayName }.joined(separator: ", ")
            return HStack {
                Image(systemName: "flag.checkered")
                VStack(alignment: .leading) {
                    Text("Scored \(event.totalPoints) on \(event.featureType.displayName)")
                    Text(winners.isEmpty ? "No winners" : winners)
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.8))
                }
                Spacer()
            }
            .font(.caption)
            .padding(8)
            .background(Color.black.opacity(0.3))
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        
        private var maxScoreValue: Double {
            max(1, Double(state.players.map { $0.score }.max() ?? 1))
        }
        
        private func scoreboardRow(for player: Player, index: Int) -> some SwiftUI.View {
            let isActive = index == state.activePlayerIndex
            let delta = state.scoreDeltas[player.id]
            let maxScore = maxScoreValue
            
            return VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Circle()
                        .fill(player.id.tint)
                        .frame(width: 10, height: 10)
                    Text(player.id.displayName)
                        .foregroundColor(.white)
                        .fontWeight(isActive ? .bold : .regular)
                    Spacer()
                    Text("\(player.score)")
                        .foregroundColor(.white)
                        .fontWeight(.semibold)
                    if let delta, delta != 0 {
                        Text(delta > 0 ? "+\(delta)" : "\(delta)")
                            .font(.caption)
                            .foregroundColor(delta > 0 ? .green : .red)
                            .transition(.move(edge: .top).combined(with: .opacity))
                    }
                }
                ProgressView(value: Double(player.score), total: Double(maxScore))
                    .progressViewStyle(.linear)
                    .tint(player.id.tint)
            }
            .padding(8)
            .background(isActive ? Color.white.opacity(0.15) : Color.black.opacity(0.2))
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        
        private var finalScoringBanner: some SwiftUI.View {
            Group {
                if state.phase == .finalScoring {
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

private extension FeatureType {
    var displayName: String {
        switch self {
            case .forest: return "Forest"
            case .grassland: return "Grassland"
            case .riverSegment: return "River Segment"
            case .riverSystem: return "River System"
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
