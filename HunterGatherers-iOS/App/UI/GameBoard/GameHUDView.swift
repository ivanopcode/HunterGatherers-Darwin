import SwiftUI
import HunterGatherersCore
import HunterGatherersGameLoop

extension UI.GameBoard {
    struct MultiplayerPauseOverlayInfo: Equatable {
        let title: String
        let detail: String
        let isHostDisconnected: Bool
    }

    struct MultiplayerHUDInfo: Equatable {
        let hostPlayerColor: PlayerColor?
        let hostDisplayName: String?
        let isLocalHost: Bool
        let localPlayerColor: PlayerColor?
        let playerDisplayNames: [PlayerColor: String]
        let pauseOverlay: MultiplayerPauseOverlayInfo?
    }

    struct GameHUDView: View {
        @ObservedObject var state: GameBoardState
        let isInputEnabled: Bool
        let shouldShowMeepleActions: Bool
        let multiplayerHUD: MultiplayerHUDInfo?
        let onEndMatch: () -> Void
        let onLeaveSession: () -> Void
        let onForceResync: () -> Void
        let onPassMeepleAction: () -> Void
        let onReturnMeeple: (ShamanTarget) -> Void
        let onUndo: () -> Void
        let onFoldSheet: () -> Void

        var body: some View {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if let overlay = multiplayerHUD?.pauseOverlay {
                        MultiplayerPauseBanner(overlay: overlay, onEndMatch: onEndMatch)
                    }

                    if shouldShowUndo {
                        undoSection
                    }

                    if shouldShowMeepleActions, state.phase == .meepleAction, let options = state.meepleOptions {
                        meepleActionSection(options: options)
                    }

                    scoreboardSection

                    Divider()

                    deckSection

                    if multiplayerHUD != nil {
                        Divider()
                        multiplayerControlsSection
                    }

                    if let bonus = state.bonusStatus {
                        bonusBanner(for: bonus)
                    }

                    if let scoreEvent = state.lastScoreEvent {
                        lastScoreEventView(scoreEvent)
                    }

                    if GameBoardLogic.shouldShowFinalScoring(state.phase) {
                        finalScoringIndicator
                    }
                }
                .padding()
            }
        }

        private struct MultiplayerPauseBanner: View {
            let overlay: MultiplayerPauseOverlayInfo
            let onEndMatch: () -> Void

            var body: some View {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        Image(systemName: overlay.isHostDisconnected ? "crown.fill" : "person.crop.circle.badge.xmark")
                            .foregroundColor(.yellow)
                        Text(overlay.title)
                            .font(.headline)
                            .foregroundStyle(.primary)
                        Spacer()
                    }

                    Text(overlay.detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    HStack(spacing: 12) {
                        Button("Wait") {}
                            .buttonStyle(.bordered)
                            .tint(.gray)

                        Button("End Match", action: onEndMatch)
                            .buttonStyle(.borderedProminent)
                            .tint(.red)
                    }
                }
                .padding(12)
                .background(
                    LinearGradient(
                        colors: [Color.orange.opacity(0.35), Color.red.opacity(0.25)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }

        @ViewBuilder
        private var multiplayerControlsSection: some View {
            if let multiplayerHUD {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Multiplayer")
                        .font(.headline)
                        .foregroundStyle(.primary)

                    if multiplayerHUD.isLocalHost {
                        Button(role: .destructive, action: onEndMatch) {
                            Label("End Match (Everyone)", systemImage: "xmark.circle.fill")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.red)
                    }

                    Button(role: .destructive, action: onLeaveSession) {
                        Label(
                            multiplayerHUD.isLocalHost ? "End SharePlay (Everyone)" : "Leave SharePlay",
                            systemImage: "rectangle.portrait.and.arrow.right"
                        )
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)

                    // Manual recovery escape hatch for SharePlay delivery/participant-event glitches.
                    Button(action: onForceResync) {
                        Label("Force Resync", systemImage: "arrow.triangle.2.circlepath")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)

                    Text(
                        multiplayerHUD.isLocalHost
                            ? "Ends the SharePlay session for everyone."
                            : "Leaving pauses the match for other players until you reconnect or the host ends the match."
                    )
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Text("Force Resync restarts your local match state from the host's authoritative log.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }

        // MARK: - Meeple Action Section

        private func meepleActionSection(options: MeeplePlacementOptions) -> some View {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Place Follower")
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Spacer()
                    inventoryBadges(options: options)
                }

                actionButtons(options: options)
            }
            .padding(12)
            .background(
                LinearGradient(
                    colors: [Color.blue.opacity(0.4), Color.purple.opacity(0.3)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }

        private func inventoryBadges(options: MeeplePlacementOptions) -> some View {
            HStack(spacing: 12) {
                Label("\(options.inventory.meepleCount)", systemImage: "person.fill")
                    .font(.caption)
                    .foregroundStyle(options.inventory.meepleCount > 0 ? Color.primary : Color.secondary)
                Label("\(options.inventory.hutCount)", systemImage: "house.fill")
                    .font(.caption)
                    .foregroundStyle(options.inventory.hutCount > 0 ? Color.primary : Color.secondary)
            }
        }

        private func actionButtons(options: MeeplePlacementOptions) -> some View {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 12) {
                    Button(action: passAction) {
                        Label("Pass", systemImage: "arrow.right.circle")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .tint(.orange)
                    .disabled(!isInputEnabled)

                    if !options.shamanTargets.isEmpty {
                        Button(action: toggleShamanSelection) {
                            Label(
                                state.isShamanSelectionActive ? "Cancel" : "Shaman",
                                systemImage: state.isShamanSelectionActive ? "xmark.circle" : "person.crop.circle.badge.xmark"
                            )
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .tint(state.isShamanSelectionActive ? .gray : .purple)
                        .disabled(!isInputEnabled)
                    }
                }

                if state.isShamanSelectionActive {
                    Text("Tap a highlighted meeple on the board to return it.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }

        // MARK: - Meeple Action Helpers

        private func passAction() {
            guard isInputEnabled else { return }
            foldSheet()
            onPassMeepleAction()
        }

        private func returnMeeple(_ target: ShamanTarget) {
            guard isInputEnabled else { return }
            foldSheet()
            onReturnMeeple(target)
        }

        private func toggleShamanSelection() {
            guard isInputEnabled else { return }
            withAnimation(.easeInOut(duration: 0.2)) {
                state.isShamanSelectionActive.toggle()
            }
            if state.isShamanSelectionActive {
                foldSheet()
            }
        }

        private func undoAction() {
            guard isInputEnabled else { return }
            foldSheet()
            onUndo()
        }

        private func foldSheet() {
            onFoldSheet()
        }

        private var shouldShowUndo: Bool {
            multiplayerHUD == nil && (state.phase == .placement || state.phase == .meepleAction)
        }

        private var undoSection: some View {
            Button(action: undoAction) {
                Label("Undo", systemImage: "arrow.uturn.backward")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .tint(.gray)
            .disabled(!isInputEnabled)
        }

        // MARK: - Scoreboard Section

        private var scoreboardSection: some View {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Scores")
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Spacer()

                    if let multiplayerHUD, let hostName = multiplayerHUD.hostDisplayName {
                        Label(multiplayerHUD.isLocalHost ? "Host: You" : "Host: \(hostName)", systemImage: "crown.fill")
                            .font(.caption)
                            .foregroundColor(.yellow)
                    }
                }

                ForEach(Array(state.players.enumerated()), id: \.offset) { entry in
                    scoreboardRow(for: entry.element, index: entry.offset)
                }
            }
        }

        private func scoreboardRow(for player: Player, index: Int) -> some View {
            let vm = GameBoardLogic.scoreRows(
                players: state.players,
                activeIndex: state.activePlayerIndex,
                scoreDeltas: state.scoreDeltas,
                displayNameOverrides: multiplayerHUD?.playerDisplayNames ?? [:]
            )[index]

            let isHost = (multiplayerHUD?.hostPlayerColor == vm.color)
            let isLocalPlayer = (multiplayerHUD?.localPlayerColor == vm.color)

            return VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Circle()
                        .fill(vm.color.tint)
                        .frame(width: 10, height: 10)
                    HStack(spacing: 6) {
                        Text(vm.displayName)
                            .foregroundStyle(.primary)
                            .fontWeight(vm.isActive ? .bold : .regular)

                        if isHost {
                            Image(systemName: "crown.fill")
                                .font(.caption)
                                .foregroundColor(.yellow)
                        }

                        if isLocalPlayer {
                            Text("You")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.primary)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.primary.opacity(0.12))
                                .clipShape(Capsule())
                        }
                    }
                    Spacer()
                    Text("\(vm.score)")
                        .foregroundStyle(.primary)
                        .fontWeight(.semibold)
                    if let delta = vm.delta, delta != 0 {
                        Text(delta > 0 ? "+\(delta)" : "\(delta)")
                            .font(.caption)
                            .foregroundColor(delta > 0 ? .green : .red)
                            .transition(.move(edge: .top).combined(with: .opacity))
                    }
                    inventoryInlineBadges(for: player.inventory)
                }
                ProgressView(value: vm.progress, total: 1.0)
                    .progressViewStyle(.linear)
                    .tint(vm.color.tint)
            }
            .padding(8)
            .background(Color.primary.opacity(vm.isActive ? 0.12 : 0.06))
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }

        private func inventoryInlineBadges(for inventory: PlayerInventory) -> some View {
            HStack(spacing: 10) {
                HStack(spacing: 3) {
                    Image(systemName: "person.fill")
                    Text("\(inventory.meepleCount)")
                }
                .foregroundStyle(inventory.meepleCount > 0 ? Color.secondary : Color.secondary.opacity(0.45))

                HStack(spacing: 3) {
                    Image(systemName: "house.fill")
                    Text("\(inventory.hutCount)")
                }
                .foregroundStyle(inventory.hutCount > 0 ? Color.secondary : Color.secondary.opacity(0.45))
            }
            .font(.caption2)
        }

        // MARK: - Deck Section

        private var deckSection: some View {
            let activePlayerColor = state.players.indices.contains(state.activePlayerIndex)
                ? state.players[state.activePlayerIndex].id
                : nil
            let display = GameBoardLogic.deckDisplay(
                deckState: state.deckState,
                currentTile: state.currentTile,
                activePlayerColor: activePlayerColor
            )
            let activeTint = display.activePlayerColor?.tint ?? .clear

            return VStack(alignment: .leading, spacing: 8) {
                Text("Decks")
                    .font(.headline)
                    .foregroundStyle(.primary)

                HStack(spacing: 20) {
                    HStack(spacing: 6) {
                        if !display.isBonus {
                            turnIndicatorDot(color: activeTint)
                        }
                        DeckStackView(
                            type: .regular,
                            remaining: display.remainingRegular,
                            total: display.totalRegular,
                            inHand: display.inHandRegular,
                            isActive: !display.isBonus
                        )
                    }

                    HStack(spacing: 6) {
                        if display.isBonus {
                            turnIndicatorDot(color: activeTint)
                        }
                        DeckStackView(
                            type: .menhir,
                            remaining: display.remainingMenhir,
                            total: display.totalMenhir,
                            inHand: display.inHandMenhir,
                            isActive: display.isBonus
                        )
                    }
                }
            }
        }

        private func turnIndicatorDot(color: Color) -> some View {
            Circle()
                .fill(color)
                .frame(width: 10, height: 10)
                .shadow(color: .black.opacity(0.5), radius: 1, x: 0, y: 1)
                .overlay(Circle().stroke(Color.primary.opacity(0.45), lineWidth: 1))
        }

        // MARK: - Bonus Banner

        private func bonusBanner(for status: BonusStatus) -> some View {
            let banner = GameBoardLogic.bonusBanner(status: status)
            return HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .foregroundColor(.yellow)
                VStack(alignment: .leading, spacing: 2) {
                    Text(banner.title)
                        .font(.caption.bold())
                        .foregroundStyle(.primary)
                    Text(banner.detail)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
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

        // MARK: - Last Score Event

        private func lastScoreEventView(_ event: ScoreEvent) -> some View {
            let vm = GameBoardLogic.scoreEventBanner(event)
            return HStack {
                Image(systemName: vm.icon)
                VStack(alignment: .leading) {
                    Text(vm.headline)
                    Text(vm.subline)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .font(.caption)
            .padding(8)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }

        // MARK: - Final Scoring Indicator

        private var finalScoringIndicator: some View {
            HStack {
                Image(systemName: "flag.checkered")
                Text("Final Scoring")
                    .font(.headline)
            }
            .foregroundStyle(.primary)
            .padding()
            .frame(maxWidth: .infinity)
            .background(Color.orange.opacity(0.8))
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
    }
}
