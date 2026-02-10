/// The current wire protocol version for the multiplayer package.
///
/// Increment this value when making a breaking change to the serialized multiplayer protocol
/// (e.g. `MultiplayerEnvelope`, `MultiplayerPayload`, `SessionManifest`, or `GameCommand`).
///
/// The current implementation expects an exact match and ignores envelopes with other versions.
public enum MultiplayerProtocolVersion {
    /// The protocol version understood by this build of the app.
    public static let current: Int = 6
}
