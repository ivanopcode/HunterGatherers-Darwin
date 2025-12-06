import SwiftUI
import Relux
import HunterGatherersCore
import HunterGatherersGameLoop
import DeviceOrientationAPI

// MARK: - Container (Bridge to Relux)

extension UI.GameBoard {
    struct PlayerSetupContainer: View {
        @ObservedObject var state: GameBoardState
        let orientation: DeviceOrientation

        var body: some View {
            PlayerSetupView(
                players: state.setupPlayers,
                availableColorsProvider: state.availableColors,
                canRemovePlayer: state.canRemovePlayer,
                canAddPlayer: state.canAddPlayer,
                canStartGame: state.canStartGame,
                orientation: orientation,
                onAddPlayer: addPlayer,
                onRemovePlayer: removePlayer,
                onUpdateName: updateName,
                onUpdateColor: updateColor,
                onUpdateSymbol: updateSymbol,
                onStartGame: startGame
            )
        }

        // MARK: - Actions

        private func addPlayer() {
            Task {
                await actions { UI.GameBoard.Action.addPlayer }
            }
        }

        private func removePlayer(id: UUID) {
            Task {
                await actions { UI.GameBoard.Action.removePlayer(id: id) }
            }
        }

        private func updateName(id: UUID, name: String) {
            Task { await actions { UI.GameBoard.Action.updatePlayerName(id: id, name: name) } }
        }

        private func updateColor(id: UUID, color: PlayerColor) {
            Task { await actions { UI.GameBoard.Action.updatePlayerColor(id: id, color: color) } }
        }

        private func updateSymbol(id: UUID, symbol: String) {
            Task { await actions { UI.GameBoard.Action.updatePlayerSymbol(id: id, symbol: symbol) } }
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

// MARK: - View (Pure Presentation)

extension UI.GameBoard {
    struct PlayerSetupView: View {
        let players: [PlayerConfig]
        let availableColorsProvider: (PlayerColor) -> [PlayerColor]
        let canRemovePlayer: Bool
        let canAddPlayer: Bool
        let canStartGame: Bool
        let orientation: DeviceOrientation
        let onAddPlayer: () -> Void
        let onRemovePlayer: (UUID) -> Void
        let onUpdateName: (UUID, String) -> Void
        let onUpdateColor: (UUID, PlayerColor) -> Void
        let onUpdateSymbol: (UUID, String) -> Void
        let onStartGame: () -> Void

        var body: some View {
            NavigationStack {
                ScrollView {
                    VStack(spacing: 20) {
                        PlayerListSection(
                            players: players,
                            availableColorsProvider: availableColorsProvider,
                            canRemovePlayer: canRemovePlayer,
                            canAddPlayer: canAddPlayer,
                            onAddPlayer: onAddPlayer,
                            onRemovePlayer: onRemovePlayer,
                            onUpdateName: onUpdateName,
                            onUpdateColor: onUpdateColor,
                            onUpdateSymbol: onUpdateSymbol
                        )
                    }
                    .padding()
                }
                .navigationTitle("Game Setup")
                .navigationBarTitleDisplayMode(.large)
                .toolbar {
                    ToolbarItem(placement: .bottomBar) {
                        StartGameButton(
                            canStartGame: canStartGame,
                            playerCount: players.count,
                            onStart: onStartGame
                        )
                    }
                }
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
        let onAddPlayer: () -> Void
        let onRemovePlayer: (UUID) -> Void
        let onUpdateName: (UUID, String) -> Void
        let onUpdateColor: (UUID, PlayerColor) -> Void
        let onUpdateSymbol: (UUID, String) -> Void

        var body: some View {
            VStack(spacing: 12) {
                ForEach(players) { config in
                    PlayerConfigRow(
                        config: config,
                        availableColors: availableColorsProvider(config.color),
                        canRemove: canRemovePlayer,
                        onRemove: { onRemovePlayer(config.id) },
                        onUpdateName: { onUpdateName(config.id, $0) },
                        onUpdateColor: { onUpdateColor(config.id, $0) },
                        onUpdateSymbol: { onUpdateSymbol(config.id, $0) }
                    )
                    .transition(.asymmetric(
                        insertion: .scale(scale: 0.8).combined(with: .opacity),
                        removal: .scale(scale: 0.8).combined(with: .opacity)
                    ))
                }

                if canAddPlayer {
                    AddPlayerButton(onAdd: onAddPlayer)
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                }
            }
        }
    }

    struct AddPlayerButton: View {
        let onAdd: () -> Void

        var body: some View {
            Button(action: onAdd) {
                HStack {
                    Image(systemName: "plus.circle.fill")
                        .font(.title2)
                    Text("Add Player")
                        .font(.headline)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.green.opacity(0.15))
                .foregroundColor(.green)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(Color.green.opacity(0.3), style: StrokeStyle(lineWidth: 1, dash: [6]))
                )
            }
            .buttonStyle(.plain)
        }
    }
}

// MARK: - Start Game Button

extension UI.GameBoard.PlayerSetupView {
    struct StartGameButton: View {
        let canStartGame: Bool
        let playerCount: Int
        let onStart: () -> Void

        var body: some View {
            Button(action: onStart) {
                HStack(spacing: 8) {
                    Image(systemName: "play.fill")
                    Text("Start Game")
                    Text("(\(playerCount) players)")
                        .foregroundColor(.white.opacity(0.7))
                }
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)
            .tint(.blue)
            .disabled(!canStartGame)
        }
    }
}

// MARK: - Player Config Row

extension UI.GameBoard.PlayerSetupView {
    struct PlayerConfigRow: View {
        let config: UI.GameBoard.PlayerConfig
        let availableColors: [PlayerColor]
        let canRemove: Bool
        let onRemove: () -> Void
        let onUpdateName: (String) -> Void
        let onUpdateColor: (PlayerColor) -> Void
        let onUpdateSymbol: (String) -> Void

        var body: some View {
            HStack(spacing: 12) {
                ColorPicker(
                    selectedColor: config.color,
                    availableColors: availableColors,
                    onSelect: onUpdateColor
                )

                NameField(
                    name: config.name,
                    accentColor: config.color.tint,
                    onCommit: onUpdateName
                )

                SymbolPicker(
                    selectedSymbol: config.symbol,
                    tintColor: config.color.tint,
                    onSelect: onUpdateSymbol
                )

                if canRemove {
                    RemoveButton(onRemove: onRemove)
                }
            }
            .padding(14)
            .background(config.color.tint.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(config.color.tint.opacity(0.25), lineWidth: 1)
            )
        }
    }
}

// MARK: - Player Config Row Components

extension UI.GameBoard.PlayerSetupView.PlayerConfigRow {
    struct ColorPicker: View {
        let selectedColor: PlayerColor
        let availableColors: [PlayerColor]
        let onSelect: (PlayerColor) -> Void

        var body: some View {
            Menu {
                ForEach(availableColors, id: \.self) { color in
                    Button { onSelect(color) } label: {
                        Label(color.defaultName, systemImage: "circle.fill")
                            .foregroundColor(color.tint)
                    }
                }
            } label: {
                Circle()
                    .fill(selectedColor.tint)
                    .frame(width: 40, height: 40)
                    .overlay(Circle().stroke(Color.white.opacity(0.6), lineWidth: 2))
                    .shadow(color: selectedColor.tint.opacity(0.4), radius: 4, y: 2)
            }
        }
    }

    struct NameField: View {
        let name: String
        let accentColor: Color
        let onCommit: (String) -> Void

        @State private var editingName: String = ""
        @FocusState private var isFocused: Bool

        var body: some View {
            TextField("Player Name", text: $editingName)
                .font(.body.weight(.medium))
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(Color(.systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(isFocused ? accentColor : Color.secondary.opacity(0.2), lineWidth: isFocused ? 2 : 1)
                )
                .focused($isFocused)
                .onAppear { editingName = name }
                .onChange(of: name) { _, newValue in editingName = newValue }
                .onChange(of: isFocused) { _, focused in
                    if !focused && editingName != name {
                        onCommit(editingName)
                    }
                }
                .onSubmit {
                    if editingName != name {
                        onCommit(editingName)
                    }
                }
                .animation(.easeInOut(duration: 0.15), value: isFocused)
        }
    }

    struct SymbolPicker: View {
        let selectedSymbol: String
        let tintColor: Color
        let onSelect: (String) -> Void

        var body: some View {
            Menu {
                ForEach(UI.GameBoard.PlayerConfig.symbols, id: \.self) { symbol in
                    Button { onSelect(symbol) } label: {
                        Label(symbol, systemImage: symbol)
                    }
                }
            } label: {
                Image(systemName: selectedSymbol)
                    .font(.title2)
                    .foregroundColor(tintColor)
                    .frame(width: 40, height: 40)
                    .background(Color(.systemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
    }

    struct RemoveButton: View {
        let onRemove: () -> Void

        var body: some View {
            Button(action: onRemove) {
                Image(systemName: "trash.fill")
                    .font(.body)
                    .foregroundColor(.red.opacity(0.8))
                    .frame(width: 40, height: 40)
                    .background(Color.red.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .buttonStyle(.plain)
        }
    }
}
