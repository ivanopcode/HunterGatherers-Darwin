import Foundation
import CoreGraphics
import SwiftUI
import HunterGatherersCore
import HunterGatherersGameLoop

/// Pure helper functions for GameBoard rendering and geometry.
enum GameBoardLogic {
    static let baseTileSize: CGFloat = 96
    enum TileControlsEdgePriority: String, CaseIterable, Sendable {
        case southRightLeftNorth
        case southLeftRightNorth

        var displayLabel: String {
            switch self {
            case .southRightLeftNorth:
                return "Bottom, Right, Left, Top"
            case .southLeftRightNorth:
                return "Bottom, Left, Right, Top"
            }
        }

        var directions: [Direction] {
            switch self {
            case .southRightLeftNorth:
                return [.south, .east, .west, .north]
            case .southLeftRightNorth:
                return [.south, .west, .east, .north]
            }
        }
    }
    enum Palette {
        case forest
        case grass
        case river
        case lake
    }

    struct DeckDisplay: Equatable {
        let isBonus: Bool
        let activePlayerColor: PlayerColor?
        let inHandRegular: Int
        let inHandMenhir: Int
        let remainingRegular: Int
        let totalRegular: Int
        let remainingMenhir: Int
        let totalMenhir: Int
    }

    struct ScoreRow: Equatable {
        let color: PlayerColor
        let displayName: String
        let score: Int
        let delta: Int?
        let isActive: Bool
        let progress: Double
    }

    struct BonusBanner: Equatable {
        let title: String
        let detail: String
        let tint: PlayerColor
    }

    struct ScoreEventBanner: Equatable {
        let icon: String
        let headline: String
        let subline: String
    }

    struct DebugSlotDot: Equatable {
        let point: CGPoint
        let isOpen: Bool
        let radius: CGFloat
    }

    struct DebugBadge: Equatable {
        let rect: CGRect
        let label: String
        let isOpen: Bool
    }

    struct DebugFeatureVM: Equatable {
        let featureID: FeatureID
        let dots: [DebugSlotDot]
        let badge: DebugBadge
    }

    struct VisibleCoordinateBounds: Equatable {
        let minX: Int
        let maxX: Int
        let minY: Int
        let maxY: Int

        func contains(_ coordinate: Coordinate) -> Bool {
            coordinate.x >= minX &&
            coordinate.x <= maxX &&
            coordinate.y >= minY &&
            coordinate.y <= maxY
        }
    }

    enum DebugColor {
        case red
        case green
        case black
        case white
    }

    struct DebugDotInstruction: Equatable {
        let rect: CGRect
        let fill: DebugColor
        let stroke: DebugColor
        let strokeWidth: CGFloat
    }

    struct DebugBadgeInstruction: Equatable {
        let rect: CGRect
        let fill: DebugColor
        let stroke: DebugColor
        let strokeWidth: CGFloat
        let cornerRadius: CGFloat
        let label: String
        let textColor: DebugColor
        let textSize: CGFloat
    }

    struct DebugDrawInstructions: Equatable {
        let dots: [DebugDotInstruction]
        let badges: [DebugBadgeInstruction]
    }

    private static func playerName(_ color: PlayerColor) -> String {
        color.rawValue.capitalized
    }

    static func moveSummary(_ description: MoveDescription, displayNameOverrides: [PlayerColor: String]) -> String {
        let name = displayNameOverrides[description.player] ?? playerName(description.player)
        let coordinate = "(\(description.coordinate.x), \(description.coordinate.y))"

        var clauses: [String] = [
            "\(name) placed \(tilePhrase(description.tile)) at \(coordinate)"
        ]

        if let meeple = meepleActionPhrase(description.meepleAction) {
            clauses.append(meeple)
        }

        if description.scoreDelta > 0 {
            let pointsLabel = description.scoreDelta == 1 ? "point" : "points"
            clauses.append("scored \(description.scoreDelta) \(pointsLabel)")
        }

        return clauses.joined(separator: " and ")
    }

    private static func tilePhrase(_ tile: MoveDescription.TileDescriptor) -> String {
        switch tile {
        case .forest:
            return "a forest tile"
        case .grassland:
            return "a grassland tile"
        case .river:
            return "a river tile"
        case .menhir:
            return "a Menhir tile"
        case .logboat:
            return "a logboat tile"
        case .huntingTrap:
            return "a hunting trap tile"
        case .shaman:
            return "a shaman tile"
        case .wildfire:
            return "a wildfire tile"
        case .pitTrap:
            return "a pit trap tile"
        case .raft:
            return "a raft tile"
        case .mushrooms:
            return "a mushroom tile"
        case .unknown:
            return "a tile"
        }
    }

    private static func meepleActionPhrase(_ action: MoveDescription.MeepleAction) -> String? {
        switch action {
        case .none:
            return nil
        case .pass:
            return "passed on follower placement"
        case .placedMeeple:
            return "placed a follower"
        case .placedHut:
            return "placed a hut"
        }
    }

    private static func featureName(_ feature: FeatureType) -> String {
        switch feature {
        case .forest: return "Forest"
        case .grassland: return "Grassland"
        case .riverSegment: return "River Segment"
        case .riverSystem: return "River System"
        case .lake: return "Lake"
        }
    }
    static func boardOrigin(size: CGSize, offset: CGSize) -> CGPoint {
        CGPoint(
            x: (size.width / 2) + offset.width,
            y: (size.height / 2) + offset.height
        )
    }

    static func point(for coordinate: Coordinate, origin: CGPoint, tileSize: CGFloat, zoom: CGFloat) -> CGPoint {
        CGPoint(
            x: origin.x + CGFloat(coordinate.x) * tileSize * zoom,
            y: origin.y - CGFloat(coordinate.y) * tileSize * zoom
        )
    }

    /// Returns the rotation currently presented to the user for a committed tile.
    ///
    /// Priority:
    /// 1) Temporary illegal preview (if present),
    /// 2) local staged preview rotation for this tile,
    /// 3) authoritative committed rotation from the board snapshot.
    static func displayedCommittedRotation(
        committed: Rotation,
        staged: Rotation?,
        temporaryIllegal: Rotation?
    ) -> Rotation {
        temporaryIllegal ?? staged ?? committed
    }

    /// Returns `true` when the local committed-tile preview rotation is ahead of authoritative board state.
    ///
    /// This is used to suppress anchor menus briefly while multiplayer authoritative state catches up.
    /// Temporary illegal previews are local-only and must not trigger this lock.
    static func isCommittedRotationAwaitingAuthoritativeSync(
        isMeeplePhase: Bool,
        committed: Rotation?,
        staged: Rotation?,
        temporaryIllegal: Rotation?
    ) -> Bool {
        guard isMeeplePhase else { return false }
        guard temporaryIllegal == nil else { return false }
        guard let committed, let staged else { return false }
        return staged != committed
    }

    /// Chooses an edge for per-tile controls around the active tile.
    ///
    /// Picks the first unoccupied edge according to the provided priority.
    /// Falls back to `.south` if all edges have adjacent tiles.
    static func tileControlsEdge(
        for coordinate: Coordinate,
        board: BoardSnapshot,
        priority: TileControlsEdgePriority = .southRightLeftNorth
    ) -> Direction {
        let neighbors = board.neighbors(of: coordinate)
        for direction in priority.directions {
            if neighbors[direction] == nil { return direction }
        }
        return .south
    }

    static func edgeControlPoint(
        for edge: Direction,
        tileRect: CGRect,
        controlSize: CGSize,
        gap: CGFloat
    ) -> CGPoint {
        switch edge {
        case .north:
            let offset = (controlSize.height / 2) + gap
            return CGPoint(x: tileRect.midX, y: tileRect.minY - offset)
        case .east:
            let offset = (controlSize.width / 2) + gap
            return CGPoint(x: tileRect.maxX + offset, y: tileRect.midY)
        case .west:
            let offset = (controlSize.width / 2) + gap
            return CGPoint(x: tileRect.minX - offset, y: tileRect.midY)
        case .south, .center:
            let offset = (controlSize.height / 2) + gap
            return CGPoint(x: tileRect.midX, y: tileRect.maxY + offset)
        }
    }

    /// Clamps controls to the visible region while preserving their selected side of the tile.
    ///
    /// - South/North controls clamp only on X.
    /// - East/West controls clamp only on Y.
    static func clampedControlPointPreservingEdge(
        _ point: CGPoint,
        edge: Direction,
        controlSize: CGSize,
        boardSize: CGSize,
        reservedBottomFraction: CGFloat,
        padding: CGFloat
    ) -> CGPoint {
        guard boardSize != .zero else { return point }

        let halfWidth = controlSize.width / 2
        let halfHeight = controlSize.height / 2

        let minX = padding + halfWidth
        let maxX = boardSize.width - padding - halfWidth

        let minY = padding + halfHeight
        let maxY = (boardSize.height * (1 - reservedBottomFraction)) - padding - halfHeight

        switch edge {
        case .north, .south, .center:
            let clampedX: CGFloat
            if maxX < minX {
                clampedX = boardSize.width / 2
            } else {
                clampedX = min(max(point.x, minX), maxX)
            }
            return CGPoint(x: clampedX, y: point.y)
        case .east, .west:
            let clampedY: CGFloat
            if maxY < minY {
                clampedY = boardSize.height / 2
            } else {
                clampedY = min(max(point.y, minY), maxY)
            }
            return CGPoint(x: point.x, y: clampedY)
        }
    }

    /// Clamps a control point so the control stays within the visible board area.
    ///
    /// `reservedBottomFraction` is used to keep controls above the peek bottom sheet. This intentionally
    /// assumes the sheet is at peek (we do not attempt to react to user-driven detent changes).
    static func clampedControlPoint(
        _ point: CGPoint,
        controlSize: CGSize,
        boardSize: CGSize,
        reservedBottomFraction: CGFloat,
        padding: CGFloat
    ) -> CGPoint {
        guard boardSize != .zero else { return point }

        let halfWidth = controlSize.width / 2
        let halfHeight = controlSize.height / 2

        let minX = padding + halfWidth
        let maxX = boardSize.width - padding - halfWidth

        let minY = padding + halfHeight
        let maxY = (boardSize.height * (1 - reservedBottomFraction)) - padding - halfHeight

        let clampedX: CGFloat
        if maxX < minX {
            clampedX = boardSize.width / 2
        } else {
            clampedX = min(max(point.x, minX), maxX)
        }

        let clampedY: CGFloat
        if maxY < minY {
            clampedY = boardSize.height / 2
        } else {
            clampedY = min(max(point.y, minY), maxY)
        }

        return CGPoint(x: clampedX, y: clampedY)
    }

    static func visibleCoordinateBounds(
        canvasSize: CGSize,
        boardOffset: CGSize,
        tileSize: CGFloat,
        zoom: CGFloat,
        paddingTiles: Int = 2
    ) -> VisibleCoordinateBounds {
        let origin = boardOrigin(size: canvasSize, offset: boardOffset)
        return visibleCoordinateBounds(canvasSize: canvasSize,
                                       origin: origin,
                                       tileSize: tileSize,
                                       zoom: zoom,
                                       paddingTiles: paddingTiles)
    }

    private static func visibleCoordinateBounds(
        canvasSize: CGSize,
        origin: CGPoint,
        tileSize: CGFloat,
        zoom: CGFloat,
        paddingTiles: Int
    ) -> VisibleCoordinateBounds {
        let step = tileSize * zoom
        guard step > 0.0001 else {
            return VisibleCoordinateBounds(minX: Int.min, maxX: Int.max, minY: Int.min, maxY: Int.max)
        }

        let half = step / 2

        let minX = Int(ceil(((-half) - origin.x) / step)) - paddingTiles
        let maxX = Int(floor(((canvasSize.width + half) - origin.x) / step)) + paddingTiles
        let minY = Int(ceil((origin.y - (canvasSize.height + half)) / step)) - paddingTiles
        let maxY = Int(floor((origin.y + half) / step)) + paddingTiles

        return VisibleCoordinateBounds(minX: minX, maxX: maxX, minY: minY, maxY: maxY)
    }

    static func edgeRect(direction: Direction, baseRect: CGRect, thickness: CGFloat) -> CGRect {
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

    static func slotRectangle(slot: EdgeSlot, baseRect: CGRect) -> CGRect {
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
        // Slots are ordered clockwise around the tile (see EdgeSlot): on the south edge
        // "left" is the screen-right third, on the east edge "left" is the top third —
        // matching slotPoint/slotNormalizedPosition and the Docs/6 slot table.
        case .sLeft:
            return CGRect(x: baseRect.minX + 2 * thirdW, y: baseRect.maxY - edgeThickness, width: thirdW, height: edgeThickness)
        case .sCenter:
            return CGRect(x: baseRect.minX + thirdW, y: baseRect.maxY - edgeThickness, width: thirdW, height: edgeThickness)
        case .sRight:
            return CGRect(x: baseRect.minX, y: baseRect.maxY - edgeThickness, width: thirdW, height: edgeThickness)
        case .eLeft:
            return CGRect(x: baseRect.maxX - edgeThickness, y: baseRect.minY, width: edgeThickness, height: thirdH)
        case .eCenter:
            return CGRect(x: baseRect.maxX - edgeThickness, y: baseRect.minY + thirdH, width: edgeThickness, height: thirdH)
        case .eRight:
            return CGRect(x: baseRect.maxX - edgeThickness, y: baseRect.minY + 2 * thirdH, width: edgeThickness, height: thirdH)
        case .wLeft:
            return CGRect(x: baseRect.minX, y: baseRect.minY + 2 * thirdH, width: edgeThickness, height: thirdH)
        case .wCenter:
            return CGRect(x: baseRect.minX, y: baseRect.minY + thirdH, width: edgeThickness, height: thirdH)
        case .wRight:
            return CGRect(x: baseRect.minX, y: baseRect.minY, width: edgeThickness, height: thirdH)
        }
    }

    static func slotPoint(_ slot: EdgeSlot, in rect: CGRect) -> CGPoint {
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

    static func anchorPoint(for endpoint: ConnectionEndpoint, in rect: CGRect, rotation: Rotation) -> CGPoint {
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

    static func rotate(_ point: CGPoint, around pivot: CGPoint, rotation: Rotation) -> CGPoint {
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

    static func rotatedAnchorPoint(for anchor: VisualAnchor, in rect: CGRect, rotation: Rotation) -> CGPoint {
        let point = CGPoint(
            x: rect.minX + CGFloat(anchor.x) * rect.width,
            y: rect.minY + CGFloat(anchor.y) * rect.height
        )
        return rotate(point, around: rect.center, rotation: rotation)
    }

    static func slotNormalizedPosition(_ slot: EdgeSlot) -> CGPoint {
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

    static func directionNormalizedPosition(_ direction: Direction) -> CGPoint? {
        switch direction {
        case .north: return CGPoint(x: 0.5, y: 0.1)
        case .east:  return CGPoint(x: 0.9, y: 0.5)
        case .south: return CGPoint(x: 0.5, y: 0.9)
        case .west:  return CGPoint(x: 0.1, y: 0.5)
        case .center: return CGPoint(x: 0.5, y: 0.5)
        }
    }

    static func fallbackVisualAnchor(for connection: TileConnection) -> VisualAnchor {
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

    static func coordinate(
        for boardPoint: CGPoint,
        boardSize: CGSize,
        boardOffset: CGSize,
        tileSize: CGFloat,
        zoom: CGFloat
    ) -> Coordinate? {
        guard boardSize != .zero else { return nil }
        let origin = boardOrigin(size: boardSize, offset: boardOffset)
        let dx = (boardPoint.x - origin.x) / (tileSize * zoom)
        let dy = (origin.y - boardPoint.y) / (tileSize * zoom)
        return Coordinate(x: Int(round(dx)), y: Int(round(dy)))
    }

    static func boardSpacePoint(globalPoint: CGPoint, boardFrame: CGRect) -> CGPoint? {
        guard boardFrame != .zero else { return nil }
        return CGPoint(
            x: globalPoint.x - boardFrame.minX,
            y: globalPoint.y - boardFrame.minY
        )
    }

    static func terrainPalette(_ terrain: TerrainType) -> Palette {
        switch terrain {
        case .forest: return .forest
        case .grass: return .grass
        case .river: return .river
        }
    }

    static func featurePalette(_ feature: FeatureType) -> Palette {
        switch feature {
        case .forest: return .forest
        case .riverSegment, .riverSystem: return .river
        case .grassland: return .grass
        case .lake: return .lake
        }
    }

    static func symbol(for piece: Piece) -> String {
        switch piece {
        case .hut: return "▲"
        case let .tribeMember(pose):
            switch pose {
            case .standing: return "S"
            case .lying: return "H"
            }
        }
    }

    static func rotate(_ endpoint: ConnectionEndpoint, by rotation: Rotation) -> ConnectionEndpoint {
        guard let direction = endpoint.direction else { return endpoint }
        let rotatedDirection = direction.rotated(by: rotation)
        return ConnectionEndpoint(rawValue: rotatedDirection.rawValue) ?? endpoint
    }

    static func deckDisplay(
        deckState: DeckState,
        currentTile: TileDefinition?,
        activePlayerColor: PlayerColor?
    ) -> DeckDisplay {
        let inHandRegular = currentTile?.deck == .regular ? 1 : 0
        let inHandMenhir = currentTile?.deck == .menhir ? 1 : 0
        return DeckDisplay(
            isBonus: deckState.isBonusTurn,
            activePlayerColor: activePlayerColor,
            inHandRegular: inHandRegular,
            inHandMenhir: inHandMenhir,
            remainingRegular: deckState.regularDeckCount,
            totalRegular: deckState.regularTotalCount,
            remainingMenhir: deckState.menhirDeckCount,
            totalMenhir: deckState.menhirTotalCount
        )
    }

    static func scoreRows(
        players: [Player],
        activeIndex: Int,
        scoreDeltas: [PlayerColor: Int],
        displayNameOverrides: [PlayerColor: String] = [:]
    ) -> [ScoreRow] {
        let maxScore = max(1, players.map(\.score).max() ?? 1)
        return players.enumerated().map { index, player in
            let delta = scoreDeltas[player.id]
            let name = displayNameOverrides[player.id] ?? playerName(player.id)
            return ScoreRow(
                color: player.id,
                displayName: name,
                score: player.score,
                delta: delta,
                isActive: index == activeIndex,
                progress: min(1.0, Double(player.score) / Double(maxScore))
            )
        }
    }

    static func bonusBanner(status: BonusStatus) -> BonusBanner {
        BonusBanner(
            title: "Bonus Turn",
            detail: "\(playerName(status.player)): \(status.reason)",
            tint: status.player
        )
    }

    static func scoreEventBanner(_ event: ScoreEvent) -> ScoreEventBanner {
        let winners = event.winners.map { playerName($0) }.joined(separator: ", ")
        let subline = winners.isEmpty ? "No winners" : winners
        return ScoreEventBanner(
            icon: "flag.checkered",
            headline: "Scored \(event.totalPoints) on \(featureName(event.featureType))",
            subline: subline
        )
    }

    static func shouldShowFinalScoring(_ phase: GamePhase) -> Bool {
        phase == .finalScoring
    }

    static func debugDrawInstructions(
        tile: BoardTile,
        topology: TopologySnapshot,
        connectionLookup: [Int: TileConnection],
        coordinate: Coordinate,
        tileSize: CGFloat,
        origin: CGPoint
    ) -> DebugDrawInstructions {
        let features = debugFeatures(tile: tile, topology: topology, connectionLookup: connectionLookup, coordinate: coordinate, tileSize: tileSize, origin: origin)
        let scale = tileSize / baseTileSize

        let dots = features.flatMap { vm in
            vm.dots.map { dot in
                DebugDotInstruction(
                    rect: CGRect(x: dot.point.x - dot.radius, y: dot.point.y - dot.radius, width: dot.radius * 2, height: dot.radius * 2),
                    fill: dot.isOpen ? .red : .green,
                    stroke: .black,
                    strokeWidth: 1 * scale
                )
            }
        }

        let badges = features.compactMap { vm -> DebugBadgeInstruction? in
            guard !vm.badge.label.isEmpty else { return nil }
            return DebugBadgeInstruction(
                rect: vm.badge.rect,
                fill: vm.badge.isOpen ? .black : .green,
                stroke: .white,
                strokeWidth: 1.5 * scale,
                cornerRadius: 4 * scale,
                label: vm.badge.label,
                textColor: vm.badge.isOpen ? .white : .black,
                textSize: 8 * scale
            )
        }

        return DebugDrawInstructions(dots: dots, badges: badges)
    }

    static func featureSlots(
        for connectionID: Int,
        coordinate: Coordinate,
        topology: TopologySnapshot,
        tileDefinition: TileDefinition,
        connection: TileConnection? = nil
    ) -> [EdgeSlot] {
        guard
            let featureID = topology.tileFeatures[coordinate]?[connectionID],
            topology.features[featureID] != nil
        else { return [] }

        let connection = connection ?? tileDefinition.connections.first { $0.id == connectionID }
        guard let connection else { return [] }

        return connection.slots.isEmpty
            ? connection.cardinalDirections.flatMap { $0.fullSlots }
            : connection.slots
    }

    static func debugFeatures(
        tile: BoardTile,
        topology: TopologySnapshot,
        connectionLookup: [Int: TileConnection],
        coordinate: Coordinate,
        tileSize: CGFloat,
        origin: CGPoint
    ) -> [DebugFeatureVM] {
        guard let connectionMap = topology.tileFeatures[coordinate] else { return [] }

        let baseRect = CGRect(
            x: origin.x + CGFloat(coordinate.x) * tileSize - tileSize / 2,
            y: origin.y - CGFloat(coordinate.y) * tileSize - tileSize / 2,
            width: tileSize,
            height: tileSize
        )

        var drawnFeatures: Set<FeatureID> = []
        var result: [DebugFeatureVM] = []

        // Stable order: the first-seen connection anchors the feature badge, and Dictionary
        // iteration order changes across topology rebuilds (badge would jump between anchors).
        for (connectionID, featureID) in connectionMap.sorted(by: { $0.key < $1.key }) {
            guard let feature = topology.features[featureID],
                  let tileDefConnection = connectionLookup[connectionID]
            else { continue }

            let isOpen = feature.openConnectors > 0
            let rotation = tile.instance.rotation
            let rawSlots = featureSlots(
                for: connectionID,
                coordinate: coordinate,
                topology: topology,
                tileDefinition: tile.definition,
                connection: tileDefConnection
            )
            let slots = rawSlots.map { $0.rotated(by: rotation) }
            let dotRadius = 4 * (tileSize / baseTileSize)
            let dots = slots.map { slot -> DebugSlotDot in
                let p = slotPoint(slot, in: baseRect)
                return DebugSlotDot(point: p, isOpen: isOpen, radius: dotRadius)
            }

            if drawnFeatures.contains(featureID) {
                result.append(DebugFeatureVM(featureID: featureID, dots: dots, badge: DebugBadge(rect: .zero, label: "", isOpen: isOpen)))
                continue
            }
            drawnFeatures.insert(featureID)

            let anchor = fallbackVisualAnchor(for: tileDefConnection)
            let badgePoint = rotatedAnchorPoint(for: anchor, in: baseRect, rotation: rotation)
            // deterministic badge sizing: charWidth * count + padding, scaled
            let charWidth: CGFloat = 6
            let charHeight: CGFloat = 8
            let paddingX: CGFloat = 4
            let paddingY: CGFloat = 2
            let scale = tileSize / baseTileSize
            let textWidth = charWidth * CGFloat("F\(featureID.rawValue)".count)
            let textHeight = charHeight
            let badgeRect = CGRect(
                x: badgePoint.x - textWidth / 2 - paddingX * scale,
                y: badgePoint.y - textHeight / 2 - paddingY * scale,
                width: textWidth + 2 * paddingX * scale,
                height: textHeight + 2 * paddingY * scale
            )
            let badge = DebugBadge(rect: badgeRect, label: "F\(featureID.rawValue)", isOpen: isOpen)
            result.append(DebugFeatureVM(featureID: featureID, dots: dots, badge: badge))
        }

        return result
    }
}

extension ConnectionEndpoint {
    func rotated(by rotation: Rotation) -> ConnectionEndpoint {
        GameBoardLogic.rotate(self, by: rotation)
    }
}
