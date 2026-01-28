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

        var body: some SwiftUI.View {
            let isInputEnabled = isGameInputEnabled
            let shouldShowMeepleActions = isInputEnabled
            let multiplayerHUD = multiplayerHUDInfo
            let viewerPlayerColor: PlayerColor? = {
                if isMultiplayerMatchActive { return multiplayerState.localPlayerColor }
                guard state.players.indices.contains(state.activePlayerIndex) else { return nil }
                return state.players[state.activePlayerIndex].id
            }()

            ZStack {
                BoardView(
                    state: state,
                    isInputEnabled: isInputEnabled,
                    viewerPlayerColor: viewerPlayerColor,
                    onPlaceTile: placeTile,
                    onSetDraftRotation: setDraftRotation
                )
                    .ignoresSafeArea()

                SheetPresenter(
                    state: state,
                    orientation: orientationRelay.value.orientation,
                    isInputEnabled: isInputEnabled,
                    shouldShowMeepleActions: shouldShowMeepleActions,
                    multiplayerHUD: multiplayerHUD,
                    onEndMatch: endMatch,
                    onLeaveSession: leaveSession,
                    onForceResync: forceResync,
                    onPlaceMeeple: placeMeeple,
                    onPlaceHut: placeHut,
                    onPassMeepleAction: passMeepleAction,
                    onReturnMeeple: returnMeeple
                )
            }
            .onChange(of: state.phase) { _, newPhase in
                if newPhase == .meepleAction {
                    // Active local turn only:
                    // - Request the board camera to focus the active tile (handled by `BoardView`).
                    guard isGameInputEnabled else { return }
                    withAnimation(.easeInOut(duration: 0.3)) {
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
                        case let .playerNetworkUnstable(color):
                            let name = manifest.players.first(where: { $0.playerColor == color })?.displayName
                                ?? color.rawValue.capitalized
                            return MultiplayerPauseOverlayInfo(
                                title: "Stabilizing connection…",
                                detail: "Match paused — waiting for \(name)'s connection to stabilize.",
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
            // Multiplayer hard rule: never “play in the void”.
            // Disable local input unless transport is connected, match is running, and it is the local player's turn.
            guard isMultiplayerMatchActive else { return true }
            guard case .connected = multiplayerState.snapshot.connection else { return false }
            guard multiplayerState.snapshot.matchState == .inMatchRunning else { return false }
            guard let localColor = multiplayerState.localPlayerColor else { return false }
            guard state.players.indices.contains(state.activePlayerIndex) else { return false }
            return state.players[state.activePlayerIndex].id == localColor
        }

        private func placeTile(_ request: TilePlacementRequest) {
            guard isGameInputEnabled else { return }
            Task { @MainActor in
                if isMultiplayerMatchActive {
                    guard let tile = state.currentTile else { return }
                    let commandID = UUID()
                    // Optimistic UI: immediately show the placed tile locally (overlay only), but keep the
                    // underlying game loop authoritative. The optimistic state is cleared only when we observe
                    // `commandCommitted(commandID)` / `rejectCommand(commandID)` (or on pause/resync).
                    await actions {
                        UI.GameBoard.Action.setOptimisticPlacement(.init(
                            commandID: commandID,
                            tile: tile,
                            coordinate: request.coordinate,
                            rotation: request.rotation
                        ))
                        MultiplayerEffect.submit(commandID: commandID, command: .placeTile(coordinate: request.coordinate, rotation: request.rotation))
                    }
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
                    let commandID = UUID()
                    await actions {
                        MultiplayerEffect.submit(commandID: commandID, command: .placeMeeple(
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
                    let commandID = UUID()
                    await actions {
                        MultiplayerEffect.submit(commandID: commandID, command: .placeHut(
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
                    let commandID = UUID()
                    await actions { MultiplayerEffect.submit(commandID: commandID, command: .passMeepleAction) }
                } else {
                    await actions { GameEffect.passMeepleAction }
                }
            }
        }

        private func returnMeeple(_ target: ShamanTarget) {
            guard isGameInputEnabled else { return }
            Task { @MainActor in
                if isMultiplayerMatchActive {
                    let commandID = UUID()
                    await actions {
                        MultiplayerEffect.submit(commandID: commandID, command: .returnMeeple(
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

        private func forceResync() {
            Task { @MainActor in
                await actions { MultiplayerEffect.forceResync }
            }
        }
    }
}

extension UI.GameBoard.Container {
    /// Owns the sheet detent as local UI state.
    ///
    /// Keeping detent selection out of `GameBoardState` avoids triggering full-board Canvas redraws while the
    /// user drags between detents (a late-game performance + memory hazard).
    struct SheetPresenter: View {
        @ObservedObject var state: UI.GameBoard.GameBoardState
        let orientation: DeviceOrientation
        let isInputEnabled: Bool
        let shouldShowMeepleActions: Bool
        let multiplayerHUD: UI.GameBoard.MultiplayerHUDInfo?
        let onEndMatch: () -> Void
        let onLeaveSession: () -> Void
        let onForceResync: () -> Void
        let onPlaceMeeple: (MeeplePlacementRequest) -> Void
        let onPlaceHut: (HutPlacementRequest) -> Void
        let onPassMeepleAction: () -> Void
        let onReturnMeeple: (ShamanTarget) -> Void

        @State private var isSheetPresented: Bool = true
        @State private var sheetDetent: PresentationDetent = .large

        var body: some View {
            Color.clear
                .allowsHitTesting(false)
                .sheet(isPresented: $isSheetPresented) {
                    UI.GameBoard.GameSheetView(
                        state: state,
                        orientation: orientation,
                        isInputEnabled: isInputEnabled,
                        shouldShowMeepleActions: shouldShowMeepleActions,
                        multiplayerHUD: multiplayerHUD,
                        onEndMatch: onEndMatch,
                        onLeaveSession: onLeaveSession,
                        onForceResync: onForceResync,
                        onPlaceMeeple: onPlaceMeeple,
                        onPlaceHut: onPlaceHut,
                        onPassMeepleAction: onPassMeepleAction,
                        onReturnMeeple: onReturnMeeple,
                        onFoldSheet: foldSheet,
                        onRequestSheetDetent: setSheetDetent
                    )
                        .presentationDetents(state.availableDetents, selection: $sheetDetent)
                        .presentationDragIndicator(.hidden)
                        .presentationBackgroundInteraction(.enabled)
                        .interactiveDismissDisabled(true)
                }
                .onAppear {
                    initializeDetentIfNeeded()
                    normalizeDetent(in: state.availableDetents)
                }
                .onChange(of: state.availableDetents) { _, newDetents in
                    normalizeDetent(in: newDetents)
                }
                .onChange(of: state.phase) { oldPhase, newPhase in
                    if newPhase == .setup {
                        setSheetDetent(.large)
                        return
                    }

                    if oldPhase == .setup && newPhase != .setup {
                        setSheetDetent(.fraction(UI.GameBoard.SheetDetent.peekFraction))
                    }

                    if newPhase == .meepleAction {
                        guard isInputEnabled else { return }
                        let optionCount = state.meepleHighlights.anchors.count
                        let detent = PresentationDetent.fraction(UI.GameBoard.SheetDetent.meepleActionFraction(optionCount: optionCount))
                        setSheetDetent(detent)
                    }
                }
        }

        private func initializeDetentIfNeeded() {
            if state.phase == .setup {
                sheetDetent = .large
                return
            }

            if state.phase == .meepleAction, isInputEnabled {
                let optionCount = state.meepleHighlights.anchors.count
                sheetDetent = PresentationDetent.fraction(UI.GameBoard.SheetDetent.meepleActionFraction(optionCount: optionCount))
                return
            }

            sheetDetent = .fraction(UI.GameBoard.SheetDetent.peekFraction)
        }

        private func foldSheet() {
            setSheetDetent(.fraction(UI.GameBoard.SheetDetent.peekFraction))
        }

        private func setSheetDetent(_ detent: PresentationDetent) {
            withAnimation(.easeInOut(duration: 0.3)) {
                sheetDetent = detent
            }
        }

        private func normalizeDetent(in detents: Set<PresentationDetent>) {
            guard !detents.contains(sheetDetent) else { return }
            if detents.contains(.large) {
                sheetDetent = .large
            } else if detents.contains(.medium) {
                sheetDetent = .medium
            } else if let first = detents.first {
                sheetDetent = first
            }
        }
    }
}
