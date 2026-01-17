import SwiftUI
import Relux
import HunterGatherersCore
import HunterGatherersGameLoop
import DeviceOrientationAPI
import SwiftUIRelux

extension UI.GameBoard {
    struct Container: Relux.UI.Container {
        @EnvironmentObject private var state: GameBoardState
        @EnvironmentObject private var orientationRelay: OrientationRelay
        @EnvironmentObject private var multiplayerState: MultiplayerState
        @State private var isSheetPresented: Bool = true

        var body: some SwiftUI.View {
            let isInputEnabled = isGameInputEnabled
            let shouldShowMeepleActions = isInputEnabled
            let multiplayerHUD = multiplayerHUDInfo
            let viewerPlayerColor: PlayerColor? = {
                if isMultiplayerMatchActive { return multiplayerState.localPlayerColor }
                guard state.players.indices.contains(state.activePlayerIndex) else { return nil }
                return state.players[state.activePlayerIndex].id
            }()

            BoardView(
                state: state,
                isInputEnabled: isInputEnabled,
                viewerPlayerColor: viewerPlayerColor,
                onPlaceTile: placeTile,
                onSetDraftRotation: setDraftRotation
            )
                .ignoresSafeArea()
	                .sheet(isPresented: $isSheetPresented) {
                    GameSheetView(
                        state: state,
                        orientation: orientationRelay.value.orientation,
                        isInputEnabled: isInputEnabled,
                        shouldShowMeepleActions: shouldShowMeepleActions,
                        multiplayerHUD: multiplayerHUD,
                        onEndMatch: endMatch,
                        onLeaveSession: leaveSession,
                        onPlaceMeeple: placeMeeple,
                        onPlaceHut: placeHut,
                        onPassMeepleAction: passMeepleAction,
                        onReturnMeeple: returnMeeple
                    )
                        .presentationDetents(state.availableDetents, selection: $state.sheetDetent)
                        .presentationDragIndicator(.hidden)
	                        .presentationBackgroundInteraction(.enabled)
	                        .interactiveDismissDisabled(true)
	                }
	                .onChange(of: state.phase) { oldPhase, newPhase in
	                    if oldPhase == .setup && newPhase != .setup {
	                        withAnimation(.easeInOut(duration: 0.3)) {
	                            state.sheetDetent = .fraction(SheetDetent.peekFraction)
	                        }
	                    }
	                    if newPhase == .meepleAction {
                            guard isGameInputEnabled else { return }
	                        let optionCount = state.meepleHighlights.anchors.count
	                        let detent = PresentationDetent.fraction(SheetDetent.meepleActionFraction(optionCount: optionCount))
	                        withAnimation(.easeInOut(duration: 0.3)) {
	                            state.sheetDetent = detent
	                            state.focusCoordinate = state.meepleHighlights.tileCoordinate
	                        }
	                    }
	                }
	        }

        private var isMultiplayerMatchActive: Bool {
            multiplayerState.snapshot.manifest != nil
        }

        private var multiplayerHUDInfo: MultiplayerHUDInfo? {
            guard let manifest = multiplayerState.snapshot.manifest else { return nil }

            let names = Dictionary(uniqueKeysWithValues: manifest.players.map { assignment in
                (assignment.playerColor, assignment.displayName ?? assignment.playerColor.defaultName)
            })

            let hostClientID = multiplayerState.snapshot.hostClientID
            let hostColor: PlayerColor? = {
                guard let hostClientID else { return nil }
                return manifest.players.first(where: { $0.clientID == hostClientID })?.playerColor
            }()

            let hostName: String? = {
                guard let hostClientID else { return nil }
                guard let assignment = manifest.players.first(where: { $0.clientID == hostClientID }) else { return nil }
                return assignment.displayName ?? assignment.playerColor.defaultName
            }()

            let isLocalHost: Bool = {
                multiplayerState.snapshot.hostClientID == multiplayerState.snapshot.localClientID
            }()

            let pauseOverlay: MultiplayerPauseOverlayInfo? = {
                let snapshot = multiplayerState.snapshot

                if case .connected = snapshot.connection {
                    if case let .paused(reason) = snapshot.matchState {
                        switch reason {
                        case .hostDisconnected:
                            let hostName = manifest.players.first(where: { $0.clientID == manifest.hostClientID })?.displayName
                                ?? "Host"
                            return MultiplayerPauseOverlayInfo(
                                title: "Host disconnected",
                                detail: "Match paused — waiting for \(hostName) to reconnect.",
                                isHostDisconnected: true
                            )
                        case let .playerDisconnected(color):
                            let name = manifest.players.first(where: { $0.playerColor == color })?.displayName
                                ?? color.rawValue.capitalized
                            return MultiplayerPauseOverlayInfo(
                                title: "Player disconnected",
                                detail: "Match paused — waiting for \(name) to reconnect.",
                                isHostDisconnected: false
                            )
                        case .resyncing:
                            return MultiplayerPauseOverlayInfo(
                                title: "Syncing…",
                                detail: "Restoring match state…",
                                isHostDisconnected: false
                            )
                        }
                    }
                    return nil
                }

                // Local device is not connected (reconnect-in-progress UX).
                return MultiplayerPauseOverlayInfo(
                    title: "Connection lost",
                    detail: "Reconnecting…",
                    isHostDisconnected: false
                )
            }()

            return MultiplayerHUDInfo(
                hostPlayerColor: hostColor,
                hostDisplayName: hostName,
                isLocalHost: isLocalHost,
                localPlayerColor: multiplayerState.localPlayerColor,
                playerDisplayNames: names,
                pauseOverlay: pauseOverlay
            )
        }

        private var isGameInputEnabled: Bool {
            guard isMultiplayerMatchActive else { return true }
            guard multiplayerState.snapshot.matchState == .inMatchRunning else { return false }
            guard let localColor = multiplayerState.localPlayerColor else { return false }
            guard state.players.indices.contains(state.activePlayerIndex) else { return false }
            return state.players[state.activePlayerIndex].id == localColor
        }

        private func placeTile(_ request: TilePlacementRequest) {
            guard isGameInputEnabled else { return }
            Task { @MainActor in
                if isMultiplayerMatchActive {
                    await actions { MultiplayerEffect.submit(.placeTile(coordinate: request.coordinate, rotation: request.rotation)) }
                } else {
                    await actions { GameEffect.placeTile(request) }
                }
            }
        }

        private func setDraftRotation(_ rotation: Rotation) {
            guard isGameInputEnabled else { return }
            Task { @MainActor in
                await actions { GameEffect.setDraftRotation(rotation) }
            }
        }

        private func placeMeeple(_ request: MeeplePlacementRequest) {
            guard isGameInputEnabled else { return }
            Task { @MainActor in
                if isMultiplayerMatchActive {
                    await actions {
                        MultiplayerEffect.submit(.placeMeeple(
                            featureID: request.featureID,
                            pose: request.pose,
                            coordinate: request.coordinate,
                            connectionID: request.connectionID
                        ))
                    }
                } else {
                    await actions { GameEffect.placeMeeple(request) }
                }
            }
        }

        private func placeHut(_ request: HutPlacementRequest) {
            guard isGameInputEnabled else { return }
            Task { @MainActor in
                if isMultiplayerMatchActive {
                    await actions {
                        MultiplayerEffect.submit(.placeHut(
                            featureID: request.featureID,
                            coordinate: request.coordinate,
                            connectionID: request.connectionID
                        ))
                    }
                } else {
                    await actions { GameEffect.placeHut(request) }
                }
            }
        }

        private func passMeepleAction() {
            guard isGameInputEnabled else { return }
            Task { @MainActor in
                if isMultiplayerMatchActive {
                    await actions { MultiplayerEffect.submit(.passMeepleAction) }
                } else {
                    await actions { GameEffect.passMeepleAction }
                }
            }
        }

        private func returnMeeple(_ target: ShamanTarget) {
            guard isGameInputEnabled else { return }
            Task { @MainActor in
                if isMultiplayerMatchActive {
                    await actions {
                        MultiplayerEffect.submit(.returnMeeple(
                            featureID: target.featureID,
                            occupantIndex: target.occupantIndex,
                            player: target.player,
                            piece: target.piece
                        ))
                    }
                } else {
                    await actions { GameEffect.returnMeeple(target) }
                }
            }
        }

        private func endMatch() {
            Task { @MainActor in
                await actions { MultiplayerEffect.endMatch }
            }
        }

        private func leaveSession() {
            Task { @MainActor in
                await actions { MultiplayerEffect.leaveSession }
            }
        }
    }
}
