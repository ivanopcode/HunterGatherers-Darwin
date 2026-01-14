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

            BoardView(
                state: state,
                isInputEnabled: isInputEnabled,
                onPlaceTile: placeTile,
                onSetDraftRotation: setDraftRotation
            )
                .ignoresSafeArea()
                .sheet(isPresented: $isSheetPresented) {
                    GameSheetView(
                        state: state,
                        orientation: orientationRelay.value.orientation,
                        isInputEnabled: isInputEnabled,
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
                .onChange(of: state.phase) { _, newPhase in
                    if newPhase == .meepleAction {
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

        private var isGameInputEnabled: Bool {
            guard isMultiplayerMatchActive else { return true }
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
    }
}
