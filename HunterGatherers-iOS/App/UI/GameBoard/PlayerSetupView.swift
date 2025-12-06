import SwiftUI
import HunterGatherersCore
import HunterGatherersGameLoop
import DeviceOrientationAPI

extension UI.GameBoard {
    struct PlayerSetupView: View {
        @ObservedObject var state: GameBoardState
        let orientation: DeviceOrientation

        var body: some View {
            VStack(spacing: 16) {
                HeaderSection(orientation: orientation)

                PlayerListSection(
                    players: $state.setupPlayers,
                    availableColorsProvider: state.availableColors,
                    canRemovePlayer: state.canRemovePlayer,
                    canAddPlayer: state.canAddPlayer,
                    onAdd: addPlayer,
                    onRemove: removePlayer
                )

                FooterSection(
                    canStartGame: state.canStartGame,
                    onStart: startGame
                )
            }
            .padding()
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

// MARK: - Header Section

extension UI.GameBoard.PlayerSetupView {
    struct HeaderSection: View {
        let orientation: DeviceOrientation

        var body: some View {
            VStack(spacing: 4) {
                Text("Game Setup")
                    .font(.title2.bold())
                    .foregroundColor(.primary)

                Text("Configure players (2-5)")
                    .font(.caption)
                    .foregroundColor(.secondary)

                // Debug: Show orientation
                Text("Orientation: \(orientation.rawValue)")
                    .font(.caption2)
                    .foregroundColor(.orange)
            }
        }
    }
}

// MARK: - Player List Section

extension UI.GameBoard.PlayerSetupView {
    struct PlayerListSection: View {
        @Binding var players: [UI.GameBoard.PlayerConfig]
        let availableColorsProvider: (PlayerColor) -> [PlayerColor]
        let canRemovePlayer: Bool
        let canAddPlayer: Bool
        let onAdd: () -> Void
        let onRemove: (UUID) -> Void

        var body: some View {
            VStack(spacing: 12) {
                ForEach($players) { $config in
                    UI.GameBoard.PlayerConfigRow(
                        config: $config,
                        availableColors: availableColorsProvider(config.color),
                        canRemove: canRemovePlayer,
                        onRemove: { onRemove(config.id) }
                    )
                }

                if canAddPlayer {
                    AddPlayerButton(onAdd: onAdd)
                }
            }
        }
    }

    struct AddPlayerButton: View {
        let onAdd: () -> Void

        var body: some View {
            Button(action: onAdd) {
                Label("Add Player", systemImage: "plus.circle.fill")
                    .font(.subheadline)
            }
            .buttonStyle(.bordered)
            .tint(.green)
        }
    }
}

// MARK: - Footer Section

extension UI.GameBoard.PlayerSetupView {
    struct FooterSection: View {
        let canStartGame: Bool
        let onStart: () -> Void

        var body: some View {
            VStack(spacing: 12) {
                Divider()

                Button(action: onStart) {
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
                .disabled(!canStartGame)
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
                ColorPicker(
                    selectedColor: $config.color,
                    availableColors: availableColors
                )

                NameField(name: $config.name)

                SymbolPicker(
                    selectedSymbol: $config.symbol,
                    tintColor: config.color.tint
                )

                if canRemove {
                    RemoveButton(onRemove: onRemove)
                }
            }
            .padding(12)
            .background(config.color.tint.opacity(0.15))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
}

// MARK: - Player Config Row Components

extension UI.GameBoard.PlayerConfigRow {
    struct ColorPicker: View {
        @Binding var selectedColor: PlayerColor
        let availableColors: [PlayerColor]

        var body: some View {
            Menu {
                ForEach(availableColors, id: \.self) { color in
                    Button(action: { selectedColor = color }) {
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
                    .fill(selectedColor.tint)
                    .frame(width: 32, height: 32)
                    .overlay(Circle().stroke(Color.white.opacity(0.5), lineWidth: 2))
                    .shadow(radius: 2)
            }
        }
    }

    struct NameField: View {
        @Binding var name: String

        var body: some View {
            TextField("Name", text: $name)
                .textFieldStyle(.roundedBorder)
                .frame(minWidth: 100)
        }
    }

    struct SymbolPicker: View {
        @Binding var selectedSymbol: String
        let tintColor: Color

        var body: some View {
            Menu {
                ForEach(UI.GameBoard.PlayerConfig.symbols, id: \.self) { symbol in
                    Button(action: { selectedSymbol = symbol }) {
                        Label(symbol, systemImage: symbol)
                    }
                }
            } label: {
                Image(systemName: selectedSymbol)
                    .font(.title3)
                    .foregroundColor(tintColor)
                    .frame(width: 32, height: 32)
            }
        }
    }

    struct RemoveButton: View {
        let onRemove: () -> Void

        var body: some View {
            Button(action: onRemove) {
                Image(systemName: "xmark.circle.fill")
                    .foregroundColor(.red.opacity(0.7))
            }
            .buttonStyle(.plain)
        }
    }
}
