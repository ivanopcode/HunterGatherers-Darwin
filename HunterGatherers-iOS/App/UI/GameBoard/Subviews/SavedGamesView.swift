import SwiftUI

extension UI.GameBoard.PlayerSetupView {
    struct SavedGamesView: View {
        let hasSavedHotseatGame: Bool
        let onContinueHotseat: () -> Void
        let onDiscardHotseat: () -> Void

        @State private var discardHotseatConfirmationPresented: Bool = false

        var body: some View {
            ScrollView {
                VStack(spacing: 16) {
                    if hasSavedHotseatGame {
                        HotseatSavedGameCard(
                            onContinue: onContinueHotseat,
                            onDiscard: { discardHotseatConfirmationPresented = true }
                        )
                    } else {
                        EmptyStateView()
                    }
                }
                .padding()
            }
            .navigationTitle("Saved Games")
            .platformNavigationBarTitleDisplayMode(.inline)
            .confirmationDialog(
                "Discard saved hot-seat game?",
                isPresented: $discardHotseatConfirmationPresented,
                titleVisibility: .visible
            ) {
                Button("Discard", role: .destructive) {
                    discardHotseatConfirmationPresented = false
                    onDiscardHotseat()
                }
                Button("Cancel", role: .cancel) {
                    discardHotseatConfirmationPresented = false
                }
            } message: {
                Text("This cannot be undone.")
            }
        }
    }
}

extension UI.GameBoard.PlayerSetupView.SavedGamesView {
    struct HotseatSavedGameCard: View {
        let onContinue: () -> Void
        let onDiscard: () -> Void

        var body: some View {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    Image(systemName: "person.2.fill")
                        .font(.title2)
                        .foregroundColor(.white)
                        .frame(width: 44, height: 44)
                        .background(Color.blue)
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Hot-seat")
                            .font(.headline)
                        Text("Unfinished local game")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    Spacer()
                }

                HStack(spacing: 10) {
                    Button("Continue", action: onContinue)
                        .buttonStyle(.borderedProminent)

                    Button("Discard", role: .destructive, action: onDiscard)
                        .buttonStyle(.bordered)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.appSecondarySystemBackground)
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
    }

    struct EmptyStateView: View {
        var body: some View {
            VStack(spacing: 12) {
                Image(systemName: "tray")
                    .font(.system(size: 44, weight: .semibold))
                    .foregroundColor(.secondary)

                Text("No saved games")
                    .font(.headline)

                Text("Unfinished local games will appear here.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(24)
            .background(Color.appSecondarySystemBackground)
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
    }
}
