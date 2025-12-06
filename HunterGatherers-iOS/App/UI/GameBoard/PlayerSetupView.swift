import SwiftUI
import Relux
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
                    players: state.setupPlayers,
                    availableColorsProvider: state.availableColors,
                    canRemovePlayer: state.canRemovePlayer,
                    canAddPlayer: state.canAddPlayer
                )

                FooterSection(
                    canStartGame: state.canStartGame,
                    onStart: startGame
                )
            }
            .padding()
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
        let players: [UI.GameBoard.PlayerConfig]
        let availableColorsProvider: (PlayerColor) -> [PlayerColor]
        let canRemovePlayer: Bool
        let canAddPlayer: Bool

        var body: some View {
            VStack(spacing: 12) {
                ForEach(players) { config in
                    UI.GameBoard.PlayerConfigRow(
                        config: config,
                        availableColors: availableColorsProvider(config.color),
                        canRemove: canRemovePlayer
                    )
                }

                if canAddPlayer {
                    AddPlayerButton()
                }
            }
        }
    }

    struct AddPlayerButton: View {
        var body: some View {
            Button {
                Task { await actions { UI.GameBoard.Action.addPlayer } }
            } label: {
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
        let config: PlayerConfig
        let availableColors: [PlayerColor]
        let canRemove: Bool

        var body: some View {
            HStack(spacing: 12) {
                ColorPicker(
                    playerId: config.id,
                    selectedColor: config.color,
                    availableColors: availableColors
                )

                NameField(
                    playerId: config.id,
                    name: config.name
                )

                SymbolPicker(
                    playerId: config.id,
                    selectedSymbol: config.symbol,
                    tintColor: config.color.tint
                )

                if canRemove {
                    RemoveButton(playerId: config.id)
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
        let playerId: UUID
        let selectedColor: PlayerColor
        let availableColors: [PlayerColor]

        var body: some View {
            Menu {
                ForEach(availableColors, id: \.self) { color in
                    Button {
                        Task { await actions { UI.GameBoard.Action.updatePlayerColor(id: playerId, color: color) } }
                    } label: {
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
        let playerId: UUID
        let name: String

        @State private var editingName: String = ""
        @FocusState private var isFocused: Bool

        var body: some View {
            TextField("Name", text: $editingName)
                .textFieldStyle(.roundedBorder)
                .frame(minWidth: 100)
                .focused($isFocused)
                .onAppear { editingName = name }
                .onChange(of: name) { _, newValue in editingName = newValue }
                .onChange(of: isFocused) { _, focused in
                    if !focused && editingName != name {
                        let newName = editingName
                        Task { await actions { UI.GameBoard.Action.updatePlayerName(id: playerId, name: newName) } }
                    }
                }
                .onSubmit {
                    if editingName != name {
                        let newName = editingName
                        Task { await actions { UI.GameBoard.Action.updatePlayerName(id: playerId, name: newName) } }
                    }
                }
        }
    }

    struct SymbolPicker: View {
        let playerId: UUID
        let selectedSymbol: String
        let tintColor: Color

        var body: some View {
            Menu {
                ForEach(UI.GameBoard.PlayerConfig.symbols, id: \.self) { symbol in
                    Button {
                        Task { await actions { UI.GameBoard.Action.updatePlayerSymbol(id: playerId, symbol: symbol) } }
                    } label: {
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
        let playerId: UUID

        var body: some View {
            Button {
                Task { await actions { UI.GameBoard.Action.removePlayer(id: playerId) } }
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundColor(.red.opacity(0.7))
            }
            .buttonStyle(.plain)
        }
    }
}
