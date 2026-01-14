/// Describes whether the local client is authoritative for committing commands.
public enum MultiplayerRole: Sendable, Equatable {
    /// Host (authority) that validates and commits proposed commands.
    case host
    /// Non-host client that proposes commands and applies committed commands.
    case client
}
