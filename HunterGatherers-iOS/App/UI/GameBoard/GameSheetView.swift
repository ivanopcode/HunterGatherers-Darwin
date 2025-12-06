import SwiftUI
import HunterGatherersCore
import HunterGatherersGameLoop
import DeviceOrientationAPI

extension UI.GameBoard {
    struct GameSheetView: View {
        @ObservedObject var state: GameBoardState
        let orientationSnapshot: OrientationSnapshot

        var body: some View {
            VStack(spacing: 0) {
                sheetHandle
                    .padding(.top, 8)
                    .padding(.bottom, 4)

                if state.isSetupPhase {
                    PlayerSetupView(state: state, orientationSnapshot: orientationSnapshot)
                } else {
                    GameHUDView(state: state)
                }
            }
            .background(.ultraThinMaterial)
        }

        private var sheetHandle: some View {
            Capsule()
                .fill(Color.secondary.opacity(0.5))
                .frame(width: 36, height: 5)
        }
    }
}

// MARK: - Player Setup View

extension UI.GameBoard {
    struct PlayerSetupView: View {
        @ObservedObject var state: GameBoardState
        let orientationSnapshot: OrientationSnapshot

        var body: some View {
            VStack(spacing: 16) {
                headerSection

                playerList

                footerSection
            }
            .padding()
        }

        private var headerSection: some View {
            VStack(spacing: 4) {
                Text("Game Setup")
                    .font(.title2.bold())
                    .foregroundColor(.primary)

                Text("Configure players (2-5)")
                    .font(.caption)
                    .foregroundColor(.secondary)

                // Debug: Show orientation
                Text("Orientation: \(orientationSnapshot.orientation.rawValue)")
                    .font(.caption2)
                    .foregroundColor(.orange)
            }
        }

        private var playerList: some View {
            VStack(spacing: 12) {
                ForEach($state.setupPlayers) { $config in
                    PlayerConfigRow(
                        config: $config,
                        availableColors: state.availableColors(excluding: config.color),
                        canRemove: state.canRemovePlayer,
                        onRemove: { removePlayer(id: config.id) }
                    )
                }

                if state.canAddPlayer {
                    addPlayerButton
                }
            }
        }

        private var addPlayerButton: some View {
            Button(action: addPlayer) {
                Label("Add Player", systemImage: "plus.circle.fill")
                    .font(.subheadline)
            }
            .buttonStyle(.bordered)
            .tint(.green)
        }

        private var footerSection: some View {
            VStack(spacing: 12) {
                Divider()

                Button(action: startGame) {
                    HStack {
                        Image(systemName: "play.fill")
                        Text("Start Game")
                    }
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent)
                .tint(.blue)
                .disabled(!state.canStartGame)
            }
        }

        private func addPlayer() {
            let usedColors = state.usedColors
            guard let nextColor = PlayerColor.availableForSetup.first(where: { !usedColors.contains($0) }) else { return }
            state.setupPlayers.append(PlayerConfig(color: nextColor))
        }

        private func removePlayer(id: UUID) {
            guard state.canRemovePlayer,
                  let index = state.setupPlayers.firstIndex(where: { $0.id == id })
            else { return }
            state.setupPlayers.remove(at: index)
        }

        private func startGame() {
            guard state.canStartGame else { return }
            let configs = state.setupPlayers
            withAnimation(.easeInOut(duration: 0.3)) {
                state.sheetDetent = .fraction(SheetDetent.peekFraction)
            }
            Task {
                await EntryPoint.startGame(with: configs)
            }
        }
    }
}

// MARK: - Player Config Row

extension UI.GameBoard {
    struct PlayerConfigRow: View {
        @Binding var config: PlayerConfig
        let availableColors: [PlayerColor]
        let canRemove: Bool
        let onRemove: () -> Void

        var body: some View {
            HStack(spacing: 12) {
                colorPicker

                nameField

                symbolPicker

                if canRemove {
                    removeButton
                }
            }
            .padding(12)
            .background(config.color.tint.opacity(0.15))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }

        private var colorPicker: some View {
            Menu {
                ForEach(availableColors, id: \.self) { color in
                    Button(action: { config.color = color }) {
                        HStack {
                            Circle()
                                .fill(color.tint)
                                .frame(width: 16, height: 16)
                            Text(color.defaultName)
                        }
                    }
                }
            } label: {
                Circle()
                    .fill(config.color.tint)
                    .frame(width: 32, height: 32)
                    .overlay(Circle().stroke(Color.white.opacity(0.5), lineWidth: 2))
                    .shadow(radius: 2)
            }
        }

        private var nameField: some View {
            TextField("Name", text: $config.name)
                .textFieldStyle(.roundedBorder)
                .frame(minWidth: 100)
        }

        private var symbolPicker: some View {
            Menu {
                ForEach(PlayerConfig.symbols, id: \.self) { symbol in
                    Button(action: { config.symbol = symbol }) {
                        Label(symbol, systemImage: symbol)
                    }
                }
            } label: {
                Image(systemName: config.symbol)
                    .font(.title3)
                    .foregroundColor(config.color.tint)
                    .frame(width: 32, height: 32)
            }
        }

        private var removeButton: some View {
            Button(action: onRemove) {
                Image(systemName: "xmark.circle.fill")
                    .foregroundColor(.red.opacity(0.7))
            }
            .buttonStyle(.plain)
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
