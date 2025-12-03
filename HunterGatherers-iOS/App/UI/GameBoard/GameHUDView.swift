import SwiftUI
import HunterGatherersCore
import HunterGatherersGameLoop

extension UI.GameBoard {
    struct GameHUDView: View {
        @ObservedObject var state: GameBoardState

        var body: some View {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    scoreboardSection

                    Divider().background(Color.white.opacity(0.2))

                    deckSection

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

        // MARK: - Scoreboard Section

        private var scoreboardSection: some View {
            VStack(alignment: .leading, spacing: 8) {
                Text("Scores")
                    .font(.headline)
                    .foregroundColor(.white)

                ForEach(Array(state.players.enumerated()), id: \.offset) { entry in
                    scoreboardRow(for: entry.element, index: entry.offset)
                }
            }
        }

        private func scoreboardRow(for player: Player, index: Int) -> some View {
            let vm = GameBoardLogic.scoreRows(
                players: state.players,
                activeIndex: state.activePlayerIndex,
                scoreDeltas: state.scoreDeltas
            )[index]
            return VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Circle()
                        .fill(vm.color.tint)
                        .frame(width: 10, height: 10)
                    Text(vm.displayName)
                        .foregroundColor(.white)
                        .fontWeight(vm.isActive ? .bold : .regular)
                    Spacer()
                    Text("\(vm.score)")
                        .foregroundColor(.white)
                        .fontWeight(.semibold)
                    if let delta = vm.delta, delta != 0 {
                        Text(delta > 0 ? "+\(delta)" : "\(delta)")
                            .font(.caption)
                            .foregroundColor(delta > 0 ? .green : .red)
                            .transition(.move(edge: .top).combined(with: .opacity))
                    }
                }
                ProgressView(value: vm.progress, total: 1.0)
                    .progressViewStyle(.linear)
                    .tint(vm.color.tint)
            }
            .padding(8)
            .background(vm.isActive ? Color.white.opacity(0.15) : Color.black.opacity(0.2))
            .clipShape(RoundedRectangle(cornerRadius: 10))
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
                    .foregroundColor(.white)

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
                .overlay(Circle().stroke(Color.white.opacity(0.8), lineWidth: 1))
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
                        .foregroundColor(.white)
                    Text(banner.detail)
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

        // MARK: - Last Score Event

        private func lastScoreEventView(_ event: ScoreEvent) -> some View {
            let vm = GameBoardLogic.scoreEventBanner(event)
            return HStack {
                Image(systemName: vm.icon)
                VStack(alignment: .leading) {
                    Text(vm.headline)
                    Text(vm.subline)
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

        // MARK: - Final Scoring Indicator

        private var finalScoringIndicator: some View {
            HStack {
                Image(systemName: "flag.checkered")
                Text("Final Scoring")
                    .font(.headline)
            }
            .foregroundColor(.white)
            .padding()
            .frame(maxWidth: .infinity)
            .background(Color.orange.opacity(0.8))
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
    }
}

// MARK: - Color Extension

private extension PlayerColor {
    var tint: Color {
        switch self {
        case .yellow: return .yellow
        case .red: return .red
        case .green: return .green
        case .blue: return .blue
        case .violet: return .purple
        }
    }
}
