import SwiftUI
import HunterGatherersCore
import HunterGatherersGameLoop

extension UI.GameBoard.BoardView {
    struct MeepleActionMenusOverlay: View {
        let highlights: MeepleHighlights
        let tile: BoardTile
        let topology: TopologySnapshot?
        let showFriendlyFeatureIndicators: Bool
        let zoom: CGFloat
        let boardOffset: CGSize
        let boardSize: CGSize
        let tileSize: CGFloat
        let inventory: PlayerInventory?
        let onPlaceMeeple: (MeeplePlacementRequest) -> Void
        let onPlaceHut: (HutPlacementRequest) -> Void

        var body: some View {
            guard let topology else { return AnyView(EmptyView()) }

            let featureIDs = Set(highlights.anchors.map(\.featureID))
            guard let connectionMap = topology.tileFeatures[highlights.tileCoordinate],
                  !featureIDs.isEmpty
            else { return AnyView(EmptyView()) }

            let origin = GameBoardLogic.boardOrigin(size: boardSize, offset: boardOffset)
            let center = GameBoardLogic.point(for: highlights.tileCoordinate, origin: origin, tileSize: tileSize, zoom: zoom)
            let scaledTileSize = tileSize * zoom
            let baseRect = CGRect(
                x: center.x - scaledTileSize / 2,
                y: center.y - scaledTileSize / 2,
                width: scaledTileSize,
                height: scaledTileSize
            )

            let visualAnchorsByConnectionID: [Int: VisualAnchor] = {
                guard let anchors = tile.definition.visualAnchors?.features else { return [:] }
                return Dictionary(uniqueKeysWithValues: anchors.map { ($0.connectionID, $0) })
            }()

            let highlightsByFeature = Dictionary(grouping: highlights.anchors, by: \.featureID)

            var seenFeatures: Set<FeatureID> = []
            var menuBadges: [MenuBadge] = []
            for (connectionID, featureID) in connectionMap {
                guard featureIDs.contains(featureID), !seenFeatures.contains(featureID) else { continue }
                seenFeatures.insert(featureID)
                menuBadges.append(MenuBadge(featureID: featureID, connectionID: connectionID))
            }

            return AnyView(
                ZStack(alignment: .topLeading) {
                    ForEach(menuBadges) { badge in
                        if let connection = tile.definition.connections.first(where: { $0.id == badge.connectionID }),
                           let actions = highlightsByFeature[badge.featureID] {
                            let anchor = visualAnchorsByConnectionID[badge.connectionID] ?? GameBoardLogic.fallbackVisualAnchor(for: connection)
                            let point = resolvedMenuPoint(anchor: anchor, rect: baseRect)
                            FeatureIDMenu(
                                featureID: badge.featureID,
                                connectionID: badge.connectionID,
                                actions: actions,
                                topology: topology,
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
                .frame(width: boardSize.width, height: boardSize.height, alignment: .topLeading)
            )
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

            var id: Int { featureID.rawValue }
        }

        private struct FeatureIDMenu: View {
            let featureID: FeatureID
            let connectionID: Int
            let actions: [MeepleHighlights.AnchorHighlight]
            let topology: TopologySnapshot
            let showFriendlyFeatureIndicators: Bool
            let zoom: CGFloat
            let inventory: PlayerInventory?
            let coordinate: Coordinate
            let onPlaceMeeple: (MeeplePlacementRequest) -> Void
            let onPlaceHut: (HutPlacementRequest) -> Void

            var body: some View {
                let isOpen = (topology.features[featureID]?.openConnectors ?? 1) > 0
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
