import Foundation

/// Canonical room codes shared by the Online setup UI and the relay engine factory.
enum OnlineRoomCode {
    static let generatedLength = 6
    static let maximumLength = 12

    private static let generatedAlphabet = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
    private static let acceptedCharacters = Set("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789")

    static func normalize(_ value: String) -> String {
        String(
            value
                .uppercased()
                .filter { acceptedCharacters.contains($0) }
                .prefix(maximumLength)
        )
    }

    static func generate() -> String {
        String((0..<generatedLength).compactMap { _ in generatedAlphabet.randomElement() })
    }
}
