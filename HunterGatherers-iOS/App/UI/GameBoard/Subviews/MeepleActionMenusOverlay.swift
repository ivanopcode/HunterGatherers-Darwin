import SwiftUI
import HunterGatherersCore
import HunterGatherersGameLoop

extension UI.GameBoard.BoardView {
    struct MeepleActionMenusOverlay: View {
        let highlights: MeepleHighlights
        let tile: BoardTile
        let showFriendlyFeatureIndicators: Bool
        let zoom: CGFloat
        let boardOffset: CGSize
        let boardSize: CGSize
        let tileSize: CGFloat
        let inventory: PlayerInventory?
        let onPlaceMeeple: (MeeplePlacementRequest) -> Void
        let onPlaceHut: (HutPlacementRequest) -> Void

        var body: some View {
            let rotationIdentity = "\(highlights.tileCoordinate.x),\(highlights.tileCoordinate.y),r\(tile.instance.rotation.rawValue)"
            let highlightsByFeature = Dictionary(grouping: highlights.anchors, by: \.featureID)
            let menuBadges = Self.primaryAnchorHighlights(from: highlights).map { highlight in
                MenuBadge(
                    featureID: highlight.featureID,
                    connectionID: highlight.connectionID,
                    anchor: highlight.anchor,
                    isOpen: highlight.isOpen,
                    rotation: tile.instance.rotation
                )
            }
            guard !menuBadges.isEmpty else { return AnyView(EmptyView()) }

            let origin = GameBoardLogic.boardOrigin(size: boardSize, offset: boardOffset)
            let center = GameBoardLogic.point(for: highlights.tileCoordinate, origin: origin, tileSize: tileSize, zoom: zoom)
            let scaledTileSize = tileSize * zoom
            let baseRect = CGRect(
                x: center.x - scaledTileSize / 2,
                y: center.y - scaledTileSize / 2,
                width: scaledTileSize,
                height: scaledTileSize
            )

            return AnyView(
                ZStack(alignment: .topLeading) {
                    ForEach(menuBadges) { badge in
                        if let actions = highlightsByFeature[badge.featureID] {
                            let point = resolvedMenuPoint(anchor: badge.anchor, rect: baseRect)
                            FeatureIDMenu(
                                featureID: badge.featureID,
                                connectionID: badge.connectionID,
                                isOpen: badge.isOpen,
                                actions: actions,
                                showFriendlyFeatureIndicators: showFriendlyFeatureIndicators,
                                zoom: zoom,
                                inventory: inventory,
                                coordinate: highlights.tileCoordinate,
                                onPlaceMeeple: onPlaceMeeple,
                                onPlaceHut: onPlaceHut
                            )
                            .position(point)
                        }
                    }
                }
                .id(rotationIdentity)
                .frame(width: boardSize.width, height: boardSize.height, alignment: .topLeading)
            )
        }

        static func primaryAnchorHighlights(from highlights: MeepleHighlights) -> [MeepleHighlights.AnchorHighlight] {
            Dictionary(grouping: highlights.anchors, by: \.featureID)
                .compactMap { _, featureHighlights in
                    featureHighlights.min { lhs, rhs in
                        isPreferredAnchor(lhs: lhs, rhs: rhs)
                    }
                }
                .sorted { lhs, rhs in
                    lhs.featureID.rawValue < rhs.featureID.rawValue
                }
        }

        private static func isPreferredAnchor(
            lhs: MeepleHighlights.AnchorHighlight,
            rhs: MeepleHighlights.AnchorHighlight
        ) -> Bool {
            if lhs.connectionID != rhs.connectionID {
                return lhs.connectionID < rhs.connectionID
            }
            return kindPriority(lhs.kind) < kindPriority(rhs.kind)
        }

        private static func kindPriority(_ kind: MeepleHighlights.AnchorHighlight.Kind) -> Int {
            switch kind {
            case .meeple:
                return 0
            case .hut:
                return 1
            }
        }

        private func resolvedMenuPoint(anchor: VisualAnchor, rect: CGRect) -> CGPoint {
            var point = GameBoardLogic.rotatedAnchorPoint(for: anchor, in: rect, rotation: tile.instance.rotation)

            let hasImportantTileSymbol: Bool = {
                if tile.definition.special != .none { return true }
                return tile.definition.connections.contains(where: { $0.assets.menhir })
            }()

            let isNearCenter = abs(anchor.x - 0.5) < 0.14 && abs(anchor.y - 0.5) < 0.14
            if hasImportantTileSymbol, isNearCenter {
                let scale = max(0.5, min(4.0, zoom))
                let offset = 18 * scale
                // Nudge away from center so badges don't cover Menhirs / special markers.
                point.x += offset
                point.y -= offset
            }

            return point
        }

        private struct MenuBadge: Identifiable {
            let featureID: FeatureID
            let connectionID: Int
            let anchor: VisualAnchor
            let isOpen: Bool
            let rotation: Rotation

            var id: String {
                "\(featureID.rawValue)-\(connectionID)-r\(rotation.rawValue)"
            }
        }

        private struct FeatureIDMenu: View {
            let featureID: FeatureID
            let connectionID: Int
            let isOpen: Bool
            let actions: [MeepleHighlights.AnchorHighlight]
            let showFriendlyFeatureIndicators: Bool
            let zoom: CGFloat
            let inventory: PlayerInventory?
            let coordinate: Coordinate
            let onPlaceMeeple: (MeeplePlacementRequest) -> Void
            let onPlaceHut: (HutPlacementRequest) -> Void

            var body: some View {
                let meepleCount = inventory?.meepleCount ?? 0
                let hutCount = inventory?.hutCount ?? 0

                let scale = max(0.5, min(4.0, zoom))
                let preferredMeepleAction = actions.first(where: { highlight in
                    guard case let .meeple(pose) = highlight.kind else { return false }
                    return pose == .standing && highlight.featureType.isRiver
                }) ?? actions.first(where: { highlight in
                    if case .meeple = highlight.kind { return true }
                    return false
                })
                let showsHutAction = actions.contains { highlight in
                    if case .hut = highlight.kind { return true }
                    return false
                }

                return Menu {
                    if let meeple = preferredMeepleAction {
                        if case let .meeple(pose) = meeple.kind {
                            Button(menuTitle(for: pose, featureType: meeple.featureType)) {
                                onPlaceMeeple(.init(
                                    featureID: featureID,
                                    pose: pose,
                                    coordinate: coordinate,
                                    connectionID: connectionID
                                ))
                            }
                            .disabled(meepleCount <= 0)
                        }
                    }

                    if actions.contains(where: { highlight in
                        if case .hut = highlight.kind { return true }
                        return false
                    }) {
                        Button("Place Hut") {
                            onPlaceHut(.init(
                                featureID: featureID,
                                coordinate: coordinate,
                                connectionID: connectionID
                            ))
                        }
                        .disabled(hutCount <= 0)
                    }
                } label: {
                    let label = badgeLabelText()
                    FeatureIDBadge(label: label, isOpen: isOpen, scale: scale)
                        .accessibilityLabel(badgeAccessibilityLabelText(for: label, showsHutAction: showsHutAction))
                }
                .buttonStyle(.plain)
            }

            private func badgeLabelText() -> String {
                guard showFriendlyFeatureIndicators else { return "F\(featureID.rawValue)" }

                if actions.contains(where: { $0.featureType.isRiver }) {
                    return "F"
                }

                if actions.contains(where: { highlight in
                    if case .hut = highlight.kind { return true }
                    return false
                }) {
                    return "H"
                }

                if let meeple = actions.first(where: { highlight in
                    if case .meeple = highlight.kind { return true }
                    return false
                }) {
                    if case let .meeple(pose) = meeple.kind {
                        switch pose {
                        case .lying:
                            return "H"
                        case .standing:
                            return meeple.featureType.isRiver ? "F" : "G"
                        }
                    }
                }

                return "F\(featureID.rawValue)"
            }

            private func badgeAccessibilityLabelText(for label: String, showsHutAction: Bool) -> String {
                guard showFriendlyFeatureIndicators else { return "Feature \(featureID.rawValue) actions" }

                switch label {
                case "F":
                    return "Fisherman actions"
                case "G":
                    return "Gatherer actions"
                case "H":
                    return showsHutAction ? "Hut actions" : "Hunter actions"
                default:
                    return "Feature \(featureID.rawValue) actions"
                }
            }

            private func menuTitle(for pose: MeeplePose, featureType: FeatureType) -> String {
                switch pose {
                case .lying:
                    return "Place Hunter"
                case .standing:
                    let title = featureType.isRiver ? "Fisherman" : "Gatherer"
                    return "Place \(title)"
                }
            }
        }

        private struct FeatureIDBadge: View {
            let label: String
            let isOpen: Bool
            let scale: CGFloat

            var body: some View {
                let fill: Color = isOpen ? .black : .green
                let fillOpacity: Double = isOpen ? 0.7 : 0.9
                let strokeOpacity: Double = 0.5
                let textColor: Color = isOpen ? .white : .black

                Text(label)
                    .font(.system(size: 8 * scale, weight: .bold))
                    .foregroundColor(textColor)
                    .padding(.horizontal, 4 * scale)
                    .padding(.vertical, 2 * scale)
                    .background(fill.opacity(fillOpacity))
                    .overlay(
                        RoundedRectangle(cornerRadius: 4 * scale)
                            .stroke(Color.white.opacity(strokeOpacity), lineWidth: 1.5 * scale)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 4 * scale))
                    .contentShape(RoundedRectangle(cornerRadius: 4 * scale))
            }
        }
    }
}
